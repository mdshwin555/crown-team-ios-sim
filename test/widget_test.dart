import 'package:flutter_test/flutter_test.dart';
import 'package:med_team2/core/utils/phone_number.dart';

/// Kept as the default entry point; the real suites live next to it.
void main() {
  test('Syrian numbers are normalised like the backend does', () {
    expect(PhoneNumber.normalize('0930834187'), '+963930834187');
    expect(PhoneNumber.normalize('930834187'), '+963930834187');
    expect(PhoneNumber.normalize('+9630930834187'), '+963930834187');
    expect(PhoneNumber.normalize('00963930834187'), '+963930834187');
    expect(PhoneNumber.normalize(' 093 083-4187 '), '+963930834187');
    expect(PhoneNumber.validate('0930834187'), isNull);
    expect(PhoneNumber.validate('12345'), isNotNull);
    expect(PhoneNumber.validate('+15555550123'), isNull, reason: 'App Store review account');
  });
}
