/// The legal documents an account accepts: the privacy policy, the terms of service, the data
/// processing agreement and the compliance center, published together on the landing site.
enum LegalDocument { privacy, terms, dpa, compliance }

/// The version of the legal documents this app shows: the date they were published. It must be the
/// version in force on the backend, which rejects any other one.
const String legalDocumentsVersion = '2026-12-04';

/// The page of the landing site each document is published at.
String legalDocumentPage(LegalDocument document) => switch (document) {
      LegalDocument.privacy => 'privacy.html',
      LegalDocument.terms => 'terms.html',
      LegalDocument.dpa => 'dpa.html',
      LegalDocument.compliance => 'compliance.html',
    };
