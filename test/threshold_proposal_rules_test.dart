import 'package:flutter_test/flutter_test.dart';
import 'package:icetrack_mobile/assets/domain/model/threshold_change_request.dart';

void main() {
  const validReason = 'The manufacturer recommends it';

  Set<ThresholdProposalIssue> validate(double? min, double? max, {String reason = validReason}) =>
      ThresholdProposalRules.validate(
        minCelsius: min,
        maxCelsius: max,
        reason: reason,
        currentMinCelsius: 2,
        currentMaxCelsius: 8,
      );

  test('accepts a range within 0 to 30 °C, different from the current one', () {
    expect(validate(2, 6), isEmpty);
    expect(validate(0, 30), isEmpty);
  });

  test('requires both bounds', () {
    expect(validate(null, 6), {ThresholdProposalIssue.minRequired});
    expect(validate(2, null), {ThresholdProposalIssue.maxRequired});
  });

  test('refuses bounds outside 0 to 30 °C', () {
    expect(validate(-0.1, 6), {ThresholdProposalIssue.minOutOfRange});
    expect(validate(2, 30.1), {ThresholdProposalIssue.maxOutOfRange});
  });

  test('requires the minimum strictly below the maximum', () {
    expect(validate(6, 6), {ThresholdProposalIssue.minNotBelowMax});
    expect(validate(7, 6), {ThresholdProposalIssue.minNotBelowMax});
  });

  test('refuses the range in force', () {
    expect(validate(2, 8), {ThresholdProposalIssue.sameAsCurrent});
    expect(validate(2, 8.5), isEmpty);
  });

  test('counts the reason without the spaces at its start and end', () {
    expect(validate(2, 6, reason: '   123456789   '), {ThresholdProposalIssue.reasonTooShort});
    expect(validate(2, 6, reason: '  1234567890  '), isEmpty);
    expect(validate(2, 6, reason: 'a' * 500), isEmpty);
    expect(validate(2, 6, reason: 'a' * 501), {ThresholdProposalIssue.reasonTooLong});
    expect(validate(2, 6, reason: ' ${'a' * 500} '), isEmpty);
  });

  test('reads temperatures with a dot or a comma', () {
    expect(ThresholdProposalRules.parseCelsius('2.5'), 2.5);
    expect(ThresholdProposalRules.parseCelsius(' 2,5 '), 2.5);
    expect(ThresholdProposalRules.parseCelsius(''), isNull);
    expect(ThresholdProposalRules.parseCelsius('abc'), isNull);
    expect(ThresholdProposalRules.parseCelsius('NaN'), isNull);
  });
}
