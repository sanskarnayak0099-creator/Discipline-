import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/theme/app_theme.dart';
import '../../services/notification_service.dart';
import '../../services/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(
            color: isError ? AppColors.missed : AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _testNotification() async {
    HapticFeedback.mediumImpact();
    try {
      await NotificationService.instance.scheduleTestNotification5Sec();
      _showSnack('Test alarm scheduled — lock your screen or wait 5 seconds.');
    } catch (e) {
      _showSnack('Failed to schedule test alarm: $e', isError: true);
    }
  }

  Future<void> _rescheduleAlarms() async {
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      await NotificationService.instance.requestPermissions();
      await NotificationService.instance.rescheduleAllFromStorage();
      _showSnack('All daily habit & future calendar alarms synced.');
    } catch (e) {
      _showSnack('Could not sync alarms: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportBackup() async {
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      final jsonStr = StorageService.instance.exportBackupJson();
      final dir = await getTemporaryDirectory();
      final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final file = File('${dir.path}/discipline_backup_$stamp.json');
      await file.writeAsString(jsonStr);

      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'Discipline Offline Backup ($stamp)',
      );
      _showSnack('Backup ready to save.');
    } catch (e) {
      _showSnack('Export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _importBackup() async {
    HapticFeedback.selectionClick();
    setState(() => _busy = true);
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (result == null || result.files.single.path == null) {
        return;
      }

      final file = File(result.files.single.path!);
      final content = await file.readAsString();
      await StorageService.instance.importBackupJson(content);
      await NotificationService.instance.rescheduleAllFromStorage();

      HapticFeedback.heavyImpact();
      _showSnack('Backup restored & all alarms rescheduled.');
    } catch (e) {
      _showSnack('Invalid backup file or restore error: $e', isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SETTINGS'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          const _SectionHeader('ALARM RELIABILITY'),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.notifications_active_rounded,
            iconColor: AppColors.accent,
            title: 'Test Notification (5 sec)',
            subtitle: 'Immediately verify exact alarms work on your Android device.',
            onTap: _busy ? null : _testNotification,
          ),
          const SizedBox(height: 10),
          _ActionCard(
            icon: Icons.sync_rounded,
            iconColor: AppColors.textPrimary,
            title: 'Re-sync All Alarms & Permissions',
            subtitle: 'Re-request Android 13–15 alarm permissions and reschedule all tasks.',
            onTap: _busy ? null : _rescheduleAlarms,
          ),
          const SizedBox(height: 22),
          const _SectionHeader('OFFLINE DATA & BACKUP'),
          const SizedBox(height: 8),
          _ActionCard(
            icon: Icons.upload_file_rounded,
            iconColor: AppColors.accent,
            title: 'Export JSON Backup',
            subtitle: 'Save all habits, goal, calendar ticks, and reminders to a JSON file.',
            onTap: _busy ? null : _exportBackup,
          ),
          const SizedBox(height: 10),
          _ActionCard(
            icon: Icons.download_rounded,
            iconColor: AppColors.textPrimary,
            title: 'Import JSON Backup',
            subtitle: 'Restore your data cleanly after reinstalling or updating the APK.',
            onTap: _busy ? null : _importBackup,
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'DISCIPLINE v1.0.0',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  '100% offline • Zero internet permission • Local Hive database • Exact Android alarms.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;

  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        color: AppColors.textSecondary,
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.4,
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ActionCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
