import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/main_goal.dart';
import '../../../services/storage_service.dart';

class GoalBanner extends StatelessWidget {
  final MainGoal goal;

  const GoalBanner({super.key, required this.goal});

  Future<void> _openEditor(BuildContext context) async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        side: BorderSide(color: AppColors.border),
      ),
      builder: (_) => _GoalEditorSheet(initialGoal: goal),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysLeft = goal.daysLeft;
    String? countdownLabel;
    Color badgeColor = AppColors.accent;

    if (daysLeft != null) {
      if (daysLeft > 1) {
        countdownLabel = '$daysLeft DAYS LEFT';
      } else if (daysLeft == 1) {
        countdownLabel = '1 DAY LEFT';
      } else if (daysLeft == 0) {
        countdownLabel = 'TARGET DAY';
      } else {
        countdownLabel = '${daysLeft.abs()}D PAST TARGET';
        badgeColor = AppColors.missed;
      }
    }

    return InkWell(
      onTap: () => _openEditor(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.accent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'MAIN MISSION',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const Spacer(),
                if (countdownLabel != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: badgeColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      countdownLabel,
                      style: TextStyle(
                        color: badgeColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                  )
                else
                  const Icon(
                    Icons.edit_outlined,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              goal.title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
                height: 1.25,
              ),
            ),
            if (goal.targetDate != null) ...[
              const SizedBox(height: 6),
              Text(
                'Target: ${DateFormat('dd MMM yyyy').format(goal.targetDate!)}',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GoalEditorSheet extends StatefulWidget {
  final MainGoal initialGoal;

  const _GoalEditorSheet({required this.initialGoal});

  @override
  State<_GoalEditorSheet> createState() => _GoalEditorSheetState();
}

class _GoalEditorSheetState extends State<_GoalEditorSheet> {
  late final TextEditingController _titleController;
  DateTime? _targetDate;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.initialGoal.title);
    _targetDate = widget.initialGoal.targetDate;
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate ?? now.add(const Duration(days: 90)),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
      builder: (context, child) {
        return Theme(
          data: AppTheme.darkTheme.copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: AppColors.background,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _targetDate = picked);
    }
  }

  Future<void> _save() async {
    final text = _titleController.text.trim();
    if (text.isEmpty) return;

    await StorageService.instance.saveMainGoal(
      MainGoal(title: text, targetDate: _targetDate),
    );
    HapticFeedback.mediumImpact();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'EDIT MAIN MISSION',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            autofocus: true,
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
            decoration: const InputDecoration(
              hintText: 'e.g., Clear CDS 2 2027 & Join IMA',
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(
                    _targetDate == null
                        ? 'Set Target Date (Optional)'
                        : DateFormat('dd MMM yyyy').format(_targetDate!),
                  ),
                ),
              ),
              if (_targetDate != null) ...[
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => setState(() => _targetDate = null),
                  icon: const Icon(Icons.close_rounded, color: AppColors.missed),
                  tooltip: 'Clear target date',
                ),
              ],
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              child: const Text('SAVE MISSION'),
            ),
          ),
        ],
      ),
    );
  }
}
