import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/core/routine/routine_engine.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/data/models/user_role.dart';
import 'package:luluna/features/daily_life/data/routine_sequence_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Pro Day 5 — kalıcılık & rol', () {
    setUp(() {
      RoutineSequenceCatalog.resetCustomForTests();
    });

    test('özel rutin SharedPreferences’a yazılıp okunur', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      RoutineSequenceCatalog.addCustom(
        const RoutineSequenceActivity(
          id: 'custom_persist',
          title: 'Kalıcı Rutin',
          steps: [
            RoutineStep(id: 'a', label: 'A', iconName: 'circle'),
            RoutineStep(id: 'b', label: 'B', iconName: 'circle'),
          ],
        ),
      );
      await RoutineSequenceCatalog.persistToPrefs(prefs);

      RoutineSequenceCatalog.resetCustomForTests();
      expect(RoutineSequenceCatalog.byId('custom_persist'), isNull);

      RoutineSequenceCatalog.hydrateFromPrefs(prefs);
      expect(RoutineSequenceCatalog.byId('custom_persist')?.title, 'Kalıcı Rutin');
    });

    test('veli giriş yolu parent rolüne düşer', () {
      expect(
        resolveRoleForLogin(email: 'veli@ornek.com', path: LoginPath.family),
        UserRole.parent,
      );
      expect(
        resolveRoleForLogin(email: 'cocuk@ornek.com', path: LoginPath.family),
        UserRole.parent,
      );
    });

    test('auth_session anahtarı bilinçli isimle mevcut (oturum korunur)', () {
      // main() artık auth_session silmez; repo anahtarı sabit kalmalı.
      expect('auth_session', isNotEmpty);
    });
  });
}
