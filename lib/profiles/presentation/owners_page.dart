import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/date_format.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../shared/presentation/error_text.dart';
import '../application/owner_directory_store.dart';
import '../domain/model/owner_directory_entry.dart';
import 'owner_detail_page.dart';

/// "Owners" tab (US-59): the owners the technician worked with, the most recent first, and the
/// other owners it finds by name. It needs a connection; without one it shows the last list read.
class OwnersPage extends StatefulWidget {
  const OwnersPage({super.key});

  @override
  State<OwnersPage> createState() => _OwnersPageState();
}

class _OwnersPageState extends State<OwnersPage> {
  final _store = OwnerDirectoryStore.instance;
  late final TextEditingController _search = TextEditingController(text: _store.query);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_store.hasLoaded) _store.refresh();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([AppState.instance, _store]),
      builder: (context, _) {
        final error = _store.loadError;
        final offline = AppState.instance.isOffline || (error?.isNetwork ?? false);
        final owners = _store.owners;
        return Scaffold(
          appBar: AppBar(
            title: Text(tr('ownersTitle')),
            bottom: _store.isLoading && _store.hasLoaded
                ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2))
                : null,
          ),
          body: RefreshIndicator(
            onRefresh: _store.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              children: [
                TextField(
                  controller: _search,
                  maxLength: OwnerDirectoryStore.searchMaxLength,
                  textInputAction: TextInputAction.search,
                  onChanged: _store.search,
                  decoration: InputDecoration(
                    labelText: tr('ownersSearch'),
                    hintText: tr('ownersSearchHint'),
                    prefixIcon: const Icon(Icons.search),
                    counterText: '',
                    helperText: _store.queryTooShort ? tr('ownersSearchTooShort') : null,
                    suffixIcon: _store.query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: tr('ownersClearSearch'),
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _search.clear();
                              _store.search('');
                            },
                          ),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(tr('ownersWorkedWithOnly')),
                  value: _store.workedWithOnly,
                  onChanged: _store.setWorkedWithOnly,
                ),
                if (error != null) ...[
                  _Notice(text: offline ? tr('ownersNeedsConnection') : errorText(error), onRetry: _store.refresh),
                  const SizedBox(height: 12),
                ],
                if (!_store.hasLoaded && _store.isLoading)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_store.hasLoaded && owners.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      tr(_store.query.trim().length >= OwnerDirectoryStore.searchMinLength ? 'ownersNoMatches' : 'ownersEmpty'),
                      textAlign: TextAlign.center,
                    ),
                  )
                else ...[
                  if (_store.hasLoaded)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          tr('ownersFound').replaceFirst('{count}', '${_store.totalElements}'),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ),
                  for (final owner in owners) ...[
                    _OwnerCard(
                      owner: owner,
                      onTap: () => Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => OwnerDetailPage(owner: owner))),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_store.hasMore)
                    OutlinedButton(
                      onPressed: _store.isLoading || offline ? null : _store.loadMore,
                      child: Text(_store.isLoading ? tr('ownersLoading') : tr('ownersLoadMore')),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.owner, required this.onTap});

  final OwnerDirectoryEntry owner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      child: Row(children: [
        IconCircle(icon: Icons.storefront_outlined, color: owner.workedWith ? AppColors.primary : AppColors.offline),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(owner.fullName, style: text.titleSmall),
            if (owner.workedWith) ...[
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                StatusBadge(
                  label: owner.hasActiveServiceRequest ? tr('ownersActiveOrder') : tr('ownersWorkedWith'),
                  color: owner.hasActiveServiceRequest ? AppColors.warning : AppColors.success,
                ),
              ]),
              if (owner.lastServiceRequestAt != null) ...[
                const SizedBox(height: 4),
                Text(
                  tr('ownersLastOrder').replaceFirst('{date}', formatDateTime(owner.lastServiceRequestAt)),
                  style: text.bodySmall,
                ),
              ],
            ],
          ]),
        ),
        const Icon(Icons.chevron_right, color: AppColors.offline),
      ]),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.onRetry});

  final String text;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline, color: AppColors.warning),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(color: AppColors.textMain))),
        TextButton(onPressed: onRetry, child: Text(tr('retry'))),
      ]),
    );
  }
}
