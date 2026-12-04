import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/shared/infrastructure/api_exception.dart';
import 'package:icetrack_mobile/shared/presentation/error_text.dart';

void main() {
  test('a channel mismatch means the account is an owner on the mobile app', () {
    const error = ApiException(statusCode: 403, code: 'ROLE_CHANNEL_MISMATCH');
    expect(isChannelMismatch(error), isTrue);
  });

  test('other errors are not channel mismatches', () {
    expect(isChannelMismatch(const ApiException(statusCode: 401, code: 'BAD_CREDENTIALS')), isFalse);
    expect(isChannelMismatch(const ApiException.network()), isFalse);
    expect(isChannelMismatch(StateError('x')), isFalse);
  });
}
