import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/presentation/error_text.dart';
import '../application/threshold_change_store.dart';
import 'threshold_change_request_page.dart';
import 'threshold_change_widgets.dart';

/// "My proposals": every threshold change the technician proposed, newest first, with its status,
/// ranges, reason and the owner's reason when rejected. It does not depend on an active order, so
/// it stays available after the service request ended. It needs a connection.
class MyThresholdChangesPage extends StatefulWidget {
  const MyThresholdChangesPage({super.key});

  @override
  State<MyThresholdChangesPage> createState() => _MyThresholdChangesPageState();
}

class _MyThresholdChangesPageState extends State<MyThresholdChangesPage> {
  final _store = ThresholdChangeStore.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _store.refresh());
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.instance, _store]),
      builder: (context, _) {
        final items = _store.mine;
        final error = _store.loadError;
        final offline = AppState.instance.isOffline || (error?.isNetwork ?? false);
        Widget body;
        if (!_store.hasLoaded && _store.isLoading) {
          body = const Center(child: CircularProgressIndicator());
        } else if (!_store.hasLoaded && error != null) {
          body = _Message(
            icon: offline ? Icons.wifi_off_rounded : Icons.error_outline,
            text: offline ? tr('tcNeedsConnection') : errorText(error),
            onRetry: _store.refresh,
          );
        } else {
          body = RefreshIndicator(
            onRefresh: _store.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                if (error != null) ...[
                  ThresholdChangeNotice(message: offline ? tr('tcNeedsConnection') : errorText(error)),
                  const SizedBox(height: 14),
                ],
                if (items.isEmpty && _store.hasLoaded)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(tr('tcEmpty'), textAlign: TextAlign.center),
                  ),
                for (final request in items) ...[
                  ThresholdChangeCard(
                    request: request,
                    onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => ThresholdChangeRequestPage(requestId: request.id))),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_store.hasMore)
                  OutlinedButton(
                    onPressed: _store.isLoading ? null : _store.loadMore,
                    child: Text(_store.isLoading ? tr('tcLoading') : tr('tcLoadMore')),
                  ),
              ],
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('tcMyProposals')),
            bottom: _store.isLoading && _store.hasLoaded
                ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
                : null,
          ),
          body: body,
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, required this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: AppColors.offline, size: 40),
          const SizedBox(height: 12),
          Text(text, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(tr('retry'))),
        ]),
      ),
    );
  }
}
