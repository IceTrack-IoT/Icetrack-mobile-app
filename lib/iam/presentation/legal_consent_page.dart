import 'package:flutter/material.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/presentation/error_text.dart';
import '../../administration/presentation/admin_home_page.dart';
import '../../shared/presentation/home_shell.dart';
import '../application/auth_service.dart';
import 'legal_consent_field.dart';
import 'sign_in_page.dart';

/// Where a signed-in account goes: first the legal consent when it has not accepted the legal documents in
/// force, then the administration home for the administrator and the app for a technician.
Widget signedInHome() {
  if (AuthService.instance.legalConsentRequired) return const LegalConsentPage();
  return AuthService.instance.user?.isAdmin == true ? const AdminHomePage() : const HomeShell();
}

/// Asks a technician who registered before the legal documents in force, or before their last
/// change, to accept them. The app stays closed until they do; they may sign out instead.
class LegalConsentPage extends StatefulWidget {
  const LegalConsentPage({super.key});

  @override
  State<LegalConsentPage> createState() => _LegalConsentPageState();
}

class _LegalConsentPageState extends State<LegalConsentPage> {
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  String? _error;

  Future<void> _accept() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await AuthService.instance.acceptLegalDocuments();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => signedInHome()), (_) => false);
    } catch (error) {
      if (mounted) setState(() => _error = errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signOut() async {
    final navigator = Navigator.of(context);
    await AuthService.instance.signOut();
    navigator.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const SignInPage()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('legalConsentTitle')), automaticallyImplyLeading: false),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: [
          Text(tr('legalConsentIntro'), style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
          const SizedBox(height: 16),
          for (final key in ['legalConsentPointProfile', 'legalConsentPointContact', 'legalConsentPointOwners'])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(Icons.check_circle_outline, size: 18, color: AppColors.primary),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(tr(key), style: text.bodyMedium)),
              ]),
            ),
          const SizedBox(height: 8),
          LegalConsentField(enabled: !_loading),
          if (_error != null) ...[
            const SizedBox(height: 8),
            FormMessage(text: _error!),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _loading ? null : _accept,
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text(tr('legalConsentContinue')),
          ),
          const SizedBox(height: 8),
          TextButton(onPressed: _loading ? null : _signOut, child: Text(tr('signOut'))),
        ]),
      ),
    );
  }
}
