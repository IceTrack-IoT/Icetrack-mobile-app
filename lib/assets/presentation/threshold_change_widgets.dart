import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/date_format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../domain/model/threshold_change_request.dart';

String thresholdChangeStatusLabel(ThresholdChangeStatus status) => switch (status) {
      ThresholdChangeStatus.pending => tr('tcStatusPending'),
      ThresholdChangeStatus.approved => tr('tcStatusApproved'),
      ThresholdChangeStatus.rejected => tr('tcStatusRejected'),
      ThresholdChangeStatus.canceled => tr('tcStatusCanceled'),
      ThresholdChangeStatus.superseded => tr('tcStatusSuperseded'),
      ThresholdChangeStatus.unknown => tr('tcStatusUnknown'),
    };

Color thresholdChangeStatusColor(ThresholdChangeStatus status) => switch (status) {
      ThresholdChangeStatus.pending => AppColors.warning,
      ThresholdChangeStatus.approved => AppColors.success,
      ThresholdChangeStatus.rejected => AppColors.danger,
      ThresholdChangeStatus.superseded => AppColors.accent,
      ThresholdChangeStatus.canceled || ThresholdChangeStatus.unknown => AppColors.offline,
    };

String thresholdProposalIssueText(ThresholdProposalIssue issue) => switch (issue) {
      ThresholdProposalIssue.minRequired || ThresholdProposalIssue.maxRequired => tr('tcTemperatureRequired'),
      ThresholdProposalIssue.minOutOfRange || ThresholdProposalIssue.maxOutOfRange => tr('tcOutOfRange')
          .replaceFirst('{min}', formatTemp(ThresholdProposalRules.lowestCelsius))
          .replaceFirst('{max}', formatTemp(ThresholdProposalRules.highestCelsius)),
      ThresholdProposalIssue.minNotBelowMax => tr('tcMinNotBelowMax'),
      ThresholdProposalIssue.sameAsCurrent => tr('tcSameAsCurrent'),
      ThresholdProposalIssue.reasonTooShort ||
      ThresholdProposalIssue.reasonTooLong =>
        tr('tcReasonLength')
            .replaceFirst('{min}', '${ThresholdProposalRules.reasonMinLength}')
            .replaceFirst('{max}', '${ThresholdProposalRules.reasonMaxLength}'),
    };

String _range(double min, double max) => '${formatTemp(min)} – ${formatTemp(max)}';

/// Asks the technician to confirm the withdrawal of a pending proposal.
Future<bool> confirmCancelThresholdChange(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(tr('tcCancelTitle')),
      content: Text(tr('tcCancelBody')),
      actions: [
        TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: Text(tr('tcKeep'))),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(tr('tcCancelConfirm')),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// A threshold change proposal: status, unit, range in force when proposed, proposed range,
/// reason and, once resolved, when and why. [onCancel] shows the withdraw button while pending.
class ThresholdChangeCard extends StatelessWidget {
  const ThresholdChangeCard({super.key, required this.request, this.onCancel, this.busy = false, this.onTap});

  final ThresholdChangeRequest request;
  final VoidCallback? onCancel;
  final bool busy;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final r = request;
    final card = AppCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(r.equipmentName ?? '${tr('equipment')} #${r.equipmentId}', style: text.titleSmall),
          ),
          StatusBadge(label: thresholdChangeStatusLabel(r.status), color: thresholdChangeStatusColor(r.status)),
        ]),
        const SizedBox(height: 10),
        _Line(label: tr('tcPreviousRange'), value: _range(r.previousMinCelsius, r.previousMaxCelsius), numeric: true),
        _Line(label: tr('tcProposedRange'), value: _range(r.minCelsius, r.maxCelsius), numeric: true),
        _Line(label: tr('order'), value: 'OS-${r.serviceRequestId}', numeric: true),
        _Line(label: tr('tcRequestedAt'), value: formatDateTime(r.requestedAt), numeric: true),
        if (r.resolvedAt != null) _Line(label: tr('tcResolvedAt'), value: formatDateTime(r.resolvedAt), numeric: true),
        const SizedBox(height: 6),
        Text(tr('tcReason'), style: text.bodySmall),
        Text(r.reason, style: text.bodyMedium?.copyWith(color: AppColors.textMain)),
        if (r.rejectionReason != null) ...[
          const SizedBox(height: 8),
          Text(tr('tcRejectionReason'), style: text.bodySmall?.copyWith(color: AppColors.danger)),
          Text(r.rejectionReason!, style: text.bodyMedium?.copyWith(color: AppColors.textMain)),
        ],
        if (r.status == ThresholdChangeStatus.superseded) ...[
          const SizedBox(height: 8),
          Text(tr('tcSupersededHint'), style: text.bodySmall),
        ],
        if (r.isPending && onCancel != null) ...[
          const SizedBox(height: 12),
          Text(tr('tcPendingHint'), style: text.bodySmall),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: busy ? null : onCancel,
            icon: const Icon(Icons.undo),
            label: Text(busy ? tr('tcCanceling') : tr('tcCancelAction')),
          ),
        ],
      ]),
    );
    return onTap == null ? card : InkWell(onTap: onTap, borderRadius: BorderRadius.circular(AppTheme.radiusLg), child: card);
  }
}

/// Notice shown above a proposal or its form: a refused action or how a proposal stands now.
class ThresholdChangeNotice extends StatelessWidget {
  const ThresholdChangeNotice({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline, color: AppColors.warning),
        const SizedBox(width: 10),
        Expanded(child: Text(message, style: const TextStyle(color: AppColors.textMain))),
      ]),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value, this.numeric = false});

  final String label;
  final String value;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
        Text(value, style: numeric ? AppTheme.numeric(size: 13) : null),
      ]),
    );
  }
}
