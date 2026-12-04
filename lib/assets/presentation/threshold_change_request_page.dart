import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/infrastructure/api_exception.dart';
import '../../shared/presentation/error_text.dart';
import '../application/threshold_change_store.dart';
import '../domain/model/threshold_change_request.dart';
import 'my_threshold_changes_page.dart';
import 'threshold_change_widgets.dart';

/// One of the technician's threshold change proposals, read from the backend by its id. It is
/// opened from a notification, so it works even after the service request ended (the unit itself
/// may no longer be readable). A pending proposal can be canceled from here.
class ThresholdChangeRequestPage extends StatefulWidget {
  const ThresholdChangeRequestPage({super.key, required this.requestId});

  final int requestId;

  @override
  State<ThresholdChangeRequestPage> createState() => _ThresholdChangeRequestPageState();
}

class _ThresholdChangeRequestPageState extends State<ThresholdChangeRequestPage> {
  final _store = ThresholdChangeStore.instance;
  ThresholdChangeRequest? _request;
  Object? _error;
  String? _message;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final request = await _store.load(widget.requestId);
      if (mounted) setState(() => _request = request);
    } catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel(ThresholdChangeRequest request) async {
    if (!await confirmCancelThresholdChange(context) || !mounted) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final canceled = await _store.cancel(request);
      if (mounted) {
        setState(() {
          _request = canceled;
          _message = tr('tcCanceledMsg');
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.isConflict) {
        // Resolved meanwhile: show how it stands now.
        await _load();
        final current = _request;
        if (mounted && current != null) {
          setState(() => _message =
              tr('tcResolvedAs').replaceFirst('{status}', thresholdChangeStatusLabel(current.status)));
        }
      } else {
        setState(() => _message = e.isNetwork ? tr('needsConnection') : thresholdChangeErrorText(e));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppState.instance,
      builder: (context, _) {
        final request = _request;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('tcDetailTitle')),
            actions: [
              IconButton(
                tooltip: tr('tcMyProposals'),
                icon: const Icon(Icons.history),
                onPressed: () => Navigator.of(context)
                    .pushReplacement(MaterialPageRoute(builder: (_) => const MyThresholdChangesPage())),
              ),
            ],
          ),
          body: request == null
              ? Center(
                  child: _loading
                      ? const CircularProgressIndicator()
                      : Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            if (_isNetwork(_error)) ...[
                              const Icon(Icons.wifi_off_rounded, color: AppColors.offline, size: 40),
                              const SizedBox(height: 12),
                            ],
                            Text(
                              _isNetwork(_error) ? tr('tcNeedsConnection') : thresholdChangeErrorText(_error ?? ''),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton(onPressed: _load, child: Text(tr('retry'))),
                          ]),
                        ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                    children: [
                      if (_message != null) ...[
                        ThresholdChangeNotice(message: _message!),
                        const SizedBox(height: 14),
                      ],
                      ThresholdChangeCard(request: request, busy: _busy, onCancel: () => _cancel(request)),
                    ],
                  ),
                ),
        );
      },
    );
  }

  static bool _isNetwork(Object? error) =>
      AppState.instance.isOffline || (error is ApiException && error.isNetwork);
}
