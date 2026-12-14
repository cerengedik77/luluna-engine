import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/family_linking.dart';
import 'package:luluna/data/repositories/family_session_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('FamilySessionRepository', () {
    test('PIN kaydet, doğrula, yanlış reddet', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = FamilySessionRepository(prefs, userId: 'parent-1');

      expect(repo.hasPin, isFalse);
      expect(FamilySessionRepository.isValidPin('12'), isFalse);
      expect(FamilySessionRepository.isValidPin('1234'), isTrue);

      await repo.savePin('2580');
      expect(repo.hasPin, isTrue);
      expect(repo.verifyPin('2580'), isTrue);
      expect(repo.verifyPin('0000'), isFalse);
      expect(repo.loadPinHash(), isNot(contains('2580')));
    });

    test('yüzey kalıcıdır', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = FamilySessionRepository(prefs, userId: 'parent-1');
      expect(repo.loadSurface(), FamilySurface.parent);
      await repo.saveSurface(FamilySurface.child);
      expect(repo.loadSurface(), FamilySurface.child);
    });
  });

  group('FamilyLinking veli oturumu', () {
    test('auth uid boşsa yerel kanonik id kullanır', () {
      expect(
        FamilyLinking.studentRecordId(
          authUserId: '',
          email: 'veli@ornek.com',
        ),
        FamilyLinking.demoChildId,
      );
      expect(
        FamilyLinking.studentRecordId(
          authUserId: 'parent-auth',
          email: 'veli@ornek.com',
        ),
        'parent-auth',
      );
    });
  });
}
