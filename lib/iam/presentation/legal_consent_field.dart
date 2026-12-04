import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/infrastructure/api_config.dart';
import '../domain/model/legal_documents.dart';

String legalDocumentTitle(LegalDocument document) => switch (document) {
      LegalDocument.privacy => tr('legalPrivacy'),
      LegalDocument.terms => tr('legalTerms'),
      LegalDocument.dpa => tr('legalDpa'),
      LegalDocument.compliance => tr('legalCompliance'),
    };

/// Opens a legal document of the landing site in the browser.
Future<bool> openLegalDocument(LegalDocument document) =>
    launchUrl(ApiConfig.landingUri(legalDocumentPage(document)), mode: LaunchMode.externalApplication);

/// Links to every legal document, opened in the browser.
class LegalDocumentLinks extends StatelessWidget {
  const LegalDocumentLinks({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 4, runSpacing: 0, children: [
      for (final document in LegalDocument.values)
        TextButton.icon(
          onPressed: () => openLegalDocument(document),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: Text(legalDocumentTitle(document)),
        ),
    ]);
  }
}

/// Required checkbox of a form with which the technician accepts the legal documents in force,
/// including the visibility of their professional profile to owners. The form does not validate
/// until it is ticked.
class LegalConsentField extends FormField<bool> {
  LegalConsentField({super.key, super.enabled = true})
      : super(
          initialValue: false,
          validator: (value) => value == true ? null : tr('legalConsentRequired'),
          builder: (state) {
            final text = Theme.of(state.context).textTheme;
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: state.value ?? false,
                onChanged: state.widget.enabled ? state.didChange : null,
                title: Text(tr('legalConsentAccept'), style: text.bodyMedium),
              ),
              const LegalDocumentLinks(),
              if (state.hasError)
                Padding(
                  padding: const EdgeInsets.only(left: 12, top: 4),
                  child: Text(state.errorText!, style: text.bodySmall?.copyWith(color: AppColors.danger)),
                ),
            ]);
          },
        );
}
