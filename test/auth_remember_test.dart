import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/repositories/auth_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Beni hatırla kapalıysa oturum diske yazılmaz', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = LocalAuthRepository(prefs);
    await auth.registerEmail(email: 'a@test.com', password: 'secret12');
    await auth.signInEmail(
      email: 'a@test.com',
      password: 'secret12',
      rememberMe: false,
    );

    expect(auth.loadSession()?.email, 'a@test.com');
    expect(prefs.getString(LocalAuthRepository.sessionKey), isNull);
    expect(RememberMePrefs.isEnabled(prefs), isFalse);

    final restarted = LocalAuthRepository(prefs);
    expect(restarted.loadSession(), isNull);
  });

  test('Beni hatırla açıkken e-posta ve oturum kalır', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = LocalAuthRepository(prefs);
    await auth.registerEmail(email: 'b@test.com', password: 'secret12');
    await auth.signInEmail(
      email: 'b@test.com',
      password: 'secret12',
    );

    expect(prefs.getString(LocalAuthRepository.sessionKey), isNotNull);
    expect(RememberMePrefs.isEnabled(prefs), isTrue);
    expect(RememberMePrefs.email(prefs), 'b@test.com');
  });
}
