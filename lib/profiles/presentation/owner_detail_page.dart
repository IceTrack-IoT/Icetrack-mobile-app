import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/i18n/date_format.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/widgets.dart';
import '../../shared/presentation/launcher.dart';
import '../domain/model/owner_directory_entry.dart';

/// An owner of the directory (US-59). Of an owner the technician worked with: contact with call and
/// email buttons, the sites where it worked with directions, and its orders for the owner. Of any
/// other owner: the name only. The owner's address and RUC are never shown.
class OwnerDetailPage extends StatelessWidget {
  const OwnerDetailPage({super.key, required this.owner});

  final OwnerDirectoryEntry owner;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(owner.fullName)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          Text(owner.fullName, style: text.headlineSmall),
          const SizedBox(height: 16),
          if (!owner.workedWith)
            AppCard(child: Text(tr('ownersNameOnly')))
          else ...[
            SectionTitle(tr('ownersContact')),
            const SizedBox(height: 8),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (owner.phone != null) ...[
                  KeyValueRow(icon: Icons.phone_outlined, label: tr('ownersPhone'), value: owner.phone!),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => callPhone(owner.phone!),
                    icon: const Icon(Icons.call),
                    label: Text(tr('ownersCall')),
                  ),
                  const SizedBox(height: 12),
                ],
                if (owner.email != null) ...[
                  KeyValueRow(icon: Icons.email_outlined, label: tr('ownersEmail'), value: owner.email!),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => sendEmail(owner.email!),
                    icon: const Icon(Icons.mail_outline),
                    label: Text(tr('ownersWrite')),
                  ),
                ],
                if (owner.phone == null && owner.email == null) Text(tr('ownersNoContact')),
              ]),
            ),
            const SizedBox(height: 20),
            SectionTitle(tr('ownersOrders')),
            const SizedBox(height: 8),
            AppCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                KeyValueRow(
                  icon: Icons.assignment_outlined,
                  label: tr('ownersOrdersCount'),
                  value: '${owner.serviceRequestsCount}',
                  isNumeric: true,
                ),
                if (owner.lastServiceRequestAt != null) ...[
                  const SizedBox(height: 12),
                  KeyValueRow(
                    icon: Icons.event_outlined,
                    label: tr('ownersLastOrderLabel'),
                    value: formatDateTime(owner.lastServiceRequestAt),
                    isNumeric: true,
                  ),
                ],
                const SizedBox(height: 12),
                StatusBadge(
                  label: owner.hasActiveServiceRequest ? tr('ownersActiveOrder') : tr('ownersNoActiveOrder'),
                  color: owner.hasActiveServiceRequest ? AppColors.warning : AppColors.offline,
                ),
              ]),
            ),
            const SizedBox(height: 20),
            SectionTitle(tr('ownersSites')),
            const SizedBox(height: 8),
            if (owner.sites.isEmpty) Text(tr('ownersNoSites')),
            for (final site in owner.sites) ...[
              AppCard(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(site.name, style: text.titleSmall),
                  const SizedBox(height: 4),
                  Text(site.address, style: text.bodySmall),
                  if (site.hasLocation) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => openNavigation(directionsUrl(site.latitude!, site.longitude!)),
                      icon: const Icon(Icons.directions_outlined),
                      label: Text(tr('howToGetThere')),
                    ),
                  ],
                ]),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}
