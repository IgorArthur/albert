import 'package:albert/features/profile/presentation/getx/profile_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats date as MM/DD/YYYY in English and DD/MM/YYYY in Portuguese', () {
    final dob = DateTime(1998, 10, 24);
    expect(ProfileController.formatDateForLanguage(dob, 'en'), '10/24/1998');
    expect(ProfileController.formatDateForLanguage(dob, 'pt'), '24/10/1998');

    final singleDigit = DateTime(2001, 3, 7);
    expect(
        ProfileController.formatDateForLanguage(singleDigit, 'en'), '03/07/2001');
    expect(
        ProfileController.formatDateForLanguage(singleDigit, 'pt'), '07/03/2001');
  });
}
