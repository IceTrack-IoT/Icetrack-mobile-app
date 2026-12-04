import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/core/state/app_state.dart';
import 'package:icetrack_mobile/iam/domain/model/legal_documents.dart';
import 'package:icetrack_mobile/iam/infrastructure/resources/authenticated_user_resource.dart';
import 'package:icetrack_mobile/iam/infrastructure/resources/google_resources.dart';
import 'package:icetrack_mobile/iam/infrastructure/resources/sign_up_technician_resource.dart';
import 'package:icetrack_mobile/shared/infrastructure/api_config.dart';
import 'package:icetrack_mobile/shared/infrastructure/api_exception.dart';
import 'package:icetrack_mobile/shared/presentation/error_text.dart';

void main() {
  tearDown(() => AppState.instance.languageCode = 'es');

  test('the sign-up bodies carry the accepted legal version', () {
    const signUp = SignUpTechnicianResource(
      username: 'ana.torres',
      password: 'SecurePass123',
      email: 'ana@example.com',
      fullName: 'Ana Torres',
      phone: '+51 987654321',
      street: 'Av. Primavera',
      city: 'Lima',
      postalCode: '15023',
      country: 'Perú',
      speciality: 'Refrigeration',
      certificationNumber: 'CERT-2024-001',
      acceptedLegalVersion: legalDocumentsVersion,
    );
    const google = CompleteGoogleTechnicianRegistrationResource(
      idToken: 'token',
      username: 'ana.torres',
      phone: '+51 987654321',
      street: 'Av. Primavera',
      city: 'Lima',
      postalCode: '15023',
      country: 'Perú',
      speciality: 'Refrigeration',
      certificationNumber: 'CERT-2024-001',
      acceptedLegalVersion: legalDocumentsVersion,
    );

    expect(signUp.toJson()['accepted_legal_version'], '2026-12-04');
    expect(google.toJson()['accepted_legal_version'], '2026-12-04');
  });

  test('the session responses tell whether the legal consent is still required', () {
    final required = AuthenticatedUserResource.fromJson({
      'id': 1,
      'username': 'ana.torres',
      'role': 'TECHNICIAN_ROLE',
      'provider': 'LOCAL',
      'token': 'access',
      'refresh_token': 'refresh',
      'legal_consent_required': true,
    });
    final olderBackend = AuthenticatedUserResource.fromJson({
      'id': 1,
      'token': 'access',
      'refresh_token': 'refresh',
    });
    final current = CurrentUserResource.fromJson({'id': 1, 'legal_consent_required': false});

    expect(required.legalConsentRequired, isTrue);
    expect(olderBackend.legalConsentRequired, isFalse);
    expect(current.legalConsentRequired, isFalse);
  });

  test('every legal document has its own page on the landing site', () {
    final urls = LegalDocument.values.map((d) => ApiConfig.landingUri(legalDocumentPage(d)).toString()).toSet();

    expect(urls, hasLength(4));
    expect(ApiConfig.landingUri(legalDocumentPage(LegalDocument.privacy)).toString(),
        'https://icetrack-iot.github.io/LandingPage-IceTrack_IoT/privacy.html');
  });

  test('an outdated legal version is explained by code', () {
    AppState.instance.languageCode = 'en';
    const error = ApiException(statusCode: 409, code: 'LEGAL_DOCUMENTS_VERSION_CONFLICT', message: 'Backend text');

    expect(errorText(error), 'The legal documents changed. Review them again and accept the current version.');
  });
}
