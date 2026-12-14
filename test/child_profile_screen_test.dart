import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/app/widgets/luluna_ui.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/features/onboarding/child_profile_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Çocuk Profili ekranı tüm pedagojik ve erişilebilirlik alanlarını render eder ve kaydeder', (tester) async {
    tester.view.physicalSize = const Size(800, 3600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    SharedPreferences.setMockInitialValues({
      'active_role': 'parent',
      'user_role': 'parent',
      'demo_mode': false,
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const MaterialApp(
          home: ChildProfileScreen(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Başlık ve intro doğrulanır
    expect(find.text('Çocuğunu Tanıyalım'), findsOneWidget);

    // Temel bilgiler kartı
    expect(find.text('Temel Bilgiler'), findsOneWidget);
    expect(find.text('Yaş Grubu'), findsOneWidget);
    expect(find.text('3-5 Yaş'), findsOneWidget);
    expect(find.text('Okul Öncesi'), findsOneWidget);
    expect(find.text('6-8 Yaş'), findsOneWidget);
    expect(find.text('İlkokul'), findsOneWidget);


    // İletişim ve gelişim odağı kartı
    expect(find.text('İletişim ve Konuşma Düzeyi'), findsOneWidget);
    expect(find.text('Sözsüz / Görsel İletişim (AAC)'), findsOneWidget);
    expect(find.text('Öncelikli Gelişim / Destek Alanı'), findsOneWidget);
    expect(find.text('Otizm Spektrum Desteği'), findsOneWidget);

    // Duyusal tercihler kartı
    expect(find.text('Duyusal Tercihler'), findsOneWidget);
    expect(find.text('Yüksek Ses Hassasiyeti'), findsOneWidget);
    expect(find.text('Hareketli Görsel Hassasiyeti'), findsOneWidget);

    // İsim girip kaydetme akışı
    await tester.enterText(find.byType(TextFormField).first, 'Ali Can');
    await tester.tap(find.text('6-8 Yaş'));
    await tester.pump();

    await tester.ensureVisible(find.byType(LulunaPrimaryButton));
    await tester.pumpAndSettle();

    expect(find.text('Kaydet ve Veli Paneline Dön'), findsOneWidget);
  });
}
