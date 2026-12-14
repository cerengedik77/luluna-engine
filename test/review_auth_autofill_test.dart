import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/core/test_accounts.dart';
import 'package:luluna/data/models/user_role.dart';
import 'package:luluna/data/providers.dart';

void main() {
  group('Eski demo / inceleme e-postaları temizliği', () {
    test('purge listesinde inceleme hesapları var', () {
      expect(
        LegacyAuthEmails.emailsToPurge,
        contains('veli.inceleme@luluna.app'),
      );
      expect(
        LegacyAuthEmails.emailsToPurge,
        contains('ogretmen.inceleme@luluna.app'),
      );
    });

    test('accountRoleForEmail eşlemesi kapalı', () {
      expect(accountRoleForEmail('veli.inceleme@luluna.app'), isNull);
      expect(accountRoleForEmail('ogretmen.inceleme@luluna.app'), isNull);
    });

    test('resolveRoleForLogin yol bazlı çalışır', () {
      expect(
        resolveRoleForLogin(
          email: 'veli.inceleme@luluna.app',
          path: LoginPath.family,
        ),
        UserRole.parent,
      );
    });
  });
}
