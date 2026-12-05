import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nalar/data/local/nalar_storage.dart';

void main() {
  test('Data tiap akun tersimpan terpisah', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    final siswaA = NalarStorage(prefs, userId: 'uid_a');
    final siswaB = NalarStorage(prefs, userId: 'uid_b');

    await siswaA.saveStreakDays(5);

    expect(siswaA.getStreakDays(), 5);
    expect(siswaB.getStreakDays(), 0);
  });
}
