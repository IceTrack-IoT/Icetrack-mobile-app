import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/state/app_state.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/infrastructure/api_config.dart';
import 'sign_in_page.dart';

/// Redirect shown when the backend refuses valid credentials with `ROLE_CHANNEL_MISMATCH` on the
/// MOBILE channel: the account is an owner, so the technician app sends them to the web application.
class OwnerRedirectPage extends StatelessWidget {
  const OwnerRedirectPage({super.key});

  Future<void> _openWeb(BuildContext context) async {
    final uri = ApiConfig.webAppUri;
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('ownerRedirectOpenFailed'))));
    }
  }

  void _backToSignIn(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SignInPage()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Watch(builder: (context) {
      return Scaffold(
        backgroundColor: AppColors.primaryDeep,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(28)),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Icon(Icons.storefront_outlined, size: 56, color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(tr('ownerRedirectTitle'), textAlign: TextAlign.center, style: text.headlineSmall),
                  const SizedBox(height: 12),
                  Text(tr('ownerRedirectBody'),
                      textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
                  const SizedBox(height: 24),
                  if (ApiConfig.webAppUri != null) ...[
                    FilledButton(onPressed: () => _openWeb(context), child: Text(tr('ownerRedirectOpenWeb'))),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton(onPressed: () => _backToSignIn(context), child: Text(tr('ownerRedirectBack'))),
                ]),
              ),
            ),
          ),
        ),
      );
    });
  }
}
