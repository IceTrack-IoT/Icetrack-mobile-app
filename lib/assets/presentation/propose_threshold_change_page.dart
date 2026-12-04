import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../shared/infrastructure/api_exception.dart';
import '../../shared/presentation/error_text.dart';
import '../application/threshold_change_store.dart';
import '../domain/model/threshold_change_request.dart';
import 'my_threshold_changes_page.dart';
import 'threshold_change_widgets.dart';

/// Form to propose a new temperature range for a unit the technician is servicing. The owner
/// decides on the web; the range in force does not change meanwhile. When the technician already
/// has a pending proposal for the unit, it is shown with the option to cancel it instead of the form.
/// It needs a connection: the proposal is never stored to be sent later.
class ProposeThresholdChangePage extends StatefulWidget {
  const ProposeThresholdChangePage({
    super.key,
    required this.equipmentId,
    required this.equipmentName,
    required this.currentMinCelsius,
    required this.currentMaxCelsius,
  });

  final int equipmentId;
  final String equipmentName;
  final double currentMinCelsius;
  final double currentMaxCelsius;

  @override
  State<ProposeThresholdChangePage> createState() => _ProposeThresholdChangePageState();
}

class _ProposeThresholdChangePageState extends State<ProposeThresholdChangePage> {
  final _store = ThresholdChangeStore.instance;
  late final TextEditingController _min = TextEditingController(text: _inputOf(widget.currentMinCelsius));
  late final TextEditingController _max = TextEditingController(text: _inputOf(widget.currentMaxCelsius));
  final _reason = TextEditingController();

  bool _checking = true;
  bool _busy = false;
  bool _submitted = false;
  Object? _loadError;
  ThresholdChangeRequest? _pending;

  /// Another technician's proposal is under review: the backend refused this one with a 409.
  bool _pendingByOther = false;
  String? _message;

  static String _inputOf(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toString();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPending());
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _checkPending() async {
    setState(() {
      _checking = true;
      _loadError = null;
    });
    try {
      final pending = await _store.pendingFor(widget.equipmentId);
      if (mounted) setState(() => _pending = pending);
    } catch (e) {
      if (mounted) setState(() => _loadError = e);
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Set<ThresholdProposalIssue> get _issues => ThresholdProposalRules.validate(
        minCelsius: ThresholdProposalRules.parseCelsius(_min.text),
        maxCelsius: ThresholdProposalRules.parseCelsius(_max.text),
        reason: _reason.text,
        currentMinCelsius: widget.currentMinCelsius,
        currentMaxCelsius: widget.currentMaxCelsius,
      );

  String? _errorFor(List<ThresholdProposalIssue> candidates) {
    if (!_submitted) return null;
    final issues = _issues;
    for (final issue in candidates) {
      if (issues.contains(issue)) return thresholdProposalIssueText(issue);
    }
    return null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitted = true;
      _message = null;
    });
    if (_issues.isNotEmpty || _busy) return;
    if (AppState.instance.isOffline) {
      setState(() => _message = tr('needsConnection'));
      return;
    }
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final created = await _store.propose(
        equipmentId: widget.equipmentId,
        minCelsius: ThresholdProposalRules.parseCelsius(_min.text)!,
        maxCelsius: ThresholdProposalRules.parseCelsius(_max.text)!,
        reason: _reason.text,
      );
      if (!mounted) return;
      setState(() => _pending = created);
      messenger.showSnackBar(SnackBar(content: Text(tr('tcProposedMsg'))));
    } on ApiException catch (e) {
      if (e.isConflict) {
        await _resolveConflict();
      } else if (mounted) {
        setState(() => _message = e.isNetwork ? tr('needsConnection') : thresholdChangeErrorText(e));
      }
    } catch (e) {
      if (mounted) setState(() => _message = thresholdChangeErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The unit already has a pending proposal: it is shown when it is the technician's own;
  /// otherwise another technician's proposal is under review, which the list never shows.
  Future<void> _resolveConflict() async {
    ThresholdChangeRequest? own;
    try {
      own = await _store.pendingFor(widget.equipmentId);
    } catch (_) {
      own = null;
    }
    if (!mounted) return;
    setState(() {
      _pending = own;
      _pendingByOther = own == null;
      _message = own == null ? tr('tcPendingByOther') : tr('errorThresholdChangePending');
    });
  }

  Future<void> _cancel(ThresholdChangeRequest request) async {
    if (!await confirmCancelThresholdChange(context) || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _store.cancel(request);
      if (!mounted) return;
      setState(() {
        _pending = null;
        _pendingByOther = false;
        _submitted = false;
      });
      messenger.showSnackBar(SnackBar(content: Text(tr('tcCanceledMsg'))));
    } on ApiException catch (e) {
      if (e.isConflict) {
        // Resolved meanwhile: read it again and show how it stands now.
        await _reloadResolved(request);
      } else if (mounted) {
        setState(() => _message = e.isNetwork ? tr('needsConnection') : thresholdChangeErrorText(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reloadResolved(ThresholdChangeRequest request) async {
    try {
      final current = await _store.load(request.id);
      if (!mounted) return;
      setState(() {
        _pending = current.isPending ? current : null;
        _message = tr('tcResolvedAs').replaceFirst('{status}', thresholdChangeStatusLabel(current.status));
      });
    } catch (e) {
      if (mounted) setState(() => _message = thresholdChangeErrorText(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: Text(tr('tcProposeTitle')),
          actions: [
            IconButton(
              tooltip: tr('tcMyProposals'),
              icon: const Icon(Icons.history),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const MyThresholdChangesPage())),
            ),
          ],
        ),
        body: _body(context),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final text = Theme.of(context).textTheme;
    if (_checking) return const Center(child: CircularProgressIndicator());
    if (AppState.instance.isOffline || _loadError != null) {
      final networkOnly = AppState.instance.isOffline || (_loadError is ApiException && (_loadError as ApiException).isNetwork);
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, color: AppColors.offline, size: 40),
            const SizedBox(height: 12),
            Text(
              networkOnly ? tr('tcNeedsConnection') : thresholdChangeErrorText(_loadError!),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _checkPending, child: Text(tr('retry'))),
          ]),
        ),
      );
    }
    final pending = _pending;
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      children: [
        Text(widget.equipmentName, style: text.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${tr('tcCurrentRange')}: ${formatTemp(widget.currentMinCelsius)} – ${formatTemp(widget.currentMaxCelsius)}',
          style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 14),
        if (_message != null) ...[
          ThresholdChangeNotice(message: _message!),
          const SizedBox(height: 14),
        ],
        if (pending != null)
          ThresholdChangeCard(request: pending, busy: _busy, onCancel: () => _cancel(pending))
        else if (_pendingByOther)
          OutlinedButton(
            onPressed: () => setState(() {
              _pendingByOther = false;
              _message = null;
            }),
            child: Text(tr('tcTryAgainLater')),
          )
        else
          _form(context),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rangeError = _errorFor(const [ThresholdProposalIssue.minNotBelowMax, ThresholdProposalIssue.sameAsCurrent]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
        tr('tcFormHint')
            .replaceFirst('{min}', formatTemp(ThresholdProposalRules.lowestCelsius))
            .replaceFirst('{max}', formatTemp(ThresholdProposalRules.highestCelsius)),
        style: text.bodySmall,
      ),
      const SizedBox(height: 14),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: TextField(
            controller: _min,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('tcMin'),
              suffixText: '°C',
              errorText: _errorFor(const [ThresholdProposalIssue.minRequired, ThresholdProposalIssue.minOutOfRange]),
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: _max,
            enabled: !_busy,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: tr('tcMax'),
              suffixText: '°C',
              errorText: _errorFor(const [ThresholdProposalIssue.maxRequired, ThresholdProposalIssue.maxOutOfRange]),
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ]),
      if (rangeError != null) ...[
        const SizedBox(height: 6),
        Text(rangeError, style: text.bodySmall?.copyWith(color: AppColors.danger)),
      ],
      const SizedBox(height: 14),
      TextField(
        controller: _reason,
        enabled: !_busy,
        maxLines: 4,
        maxLength: ThresholdProposalRules.reasonMaxLength,
        decoration: InputDecoration(
          labelText: tr('tcReason'),
          hintText: tr('tcReasonHint'),
          alignLabelWithHint: true,
          errorText: _errorFor(const [ThresholdProposalIssue.reasonTooShort, ThresholdProposalIssue.reasonTooLong]),
          errorMaxLines: 3,
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 6),
      Text(tr('tcApprovalHint'), style: text.bodySmall),
      const SizedBox(height: 14),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: Text(_busy ? tr('tcSending') : tr('tcSubmit')),
      ),
    ]);
  }
}
