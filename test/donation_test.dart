import 'package:codo/admins/donation_failure.dart';
import 'package:codo/admins/donations_admin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('mapDonationError', () {
    test('maps each server code to its domain error', () {
      expect(mapDonationError('invalid-argument'), DonationError.notAllowed);
      expect(mapDonationError('unauthenticated'), DonationError.signedOut);
      expect(mapDonationError('unavailable'), DonationError.unavailable);
      expect(mapDonationError('deadline-exceeded'), DonationError.network);
    });

    test('maps an unexpected code to unknown', () {
      expect(mapDonationError('internal'), DonationError.unknown);
    });
  });
}
