import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/data/models/skill_keys.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/engine/domain/skill_map.dart';
import 'package:luluna/features/engine/domain/telemetry_event.dart';
import 'package:luluna/features/engine/domain/trial.dart';

/// Uygulamanın bugün deneme ürettiği tüm kategori kimlikleri.
const _launchCategories = {
  // Matematik
  'number_recognition': 'mat.sayi_tanima',
  'learn_numbers': 'mat.sayi_tanima',
  'learn_digits': 'mat.sayi_tanima',
  'number_ordering': 'mat.sayi_sirasi',
  'rhythmic_counting': 'mat.sayi_sirasi',
  'fill_blank': 'mat.sayi_sirasi',
  'addition': 'mat.toplama',
  'subtraction': 'mat.cikarma',
  'word_problems': 'mat.problem',
  // Türkçe / dil
  'five_w1h': 'dil.5n1k',
  'antonyms': 'dil.zit',
  'synonyms': 'dil.es_anlam',
  'homophones': 'dil.es_anlam',
  'concepts': 'dil.kavram',
  'event_ordering': 'dil.siralama',
  'word_ordering': 'dil.siralama',
  'alphabetical': 'dil.alfabe',
  // Günlük yaşam ve sosyal
  'aac': 'gy.ihtiyac_bildirme',
  'communication': 'sos.diyalog',
  'pronunciation': 'sos.telaffuz',
  'emotion': 'sos.duygu_tanima',
};

void main() {
  final map = SkillMap.v1;

  group('Beceri haritası v1', () {
    test('tutarlı: yinelenen kimlik, hedefsiz beceri, çakışan kaynak yok', () {
      expect(map.validate(), isEmpty);
    });

    test('çıkış alanlarında beta olmayan beceriler var', () {
      for (final d in [
        SkillDomain.math,
        SkillDomain.language,
        SkillDomain.dailyLiving,
        SkillDomain.social,
      ]) {
        expect(map.launch.where((s) => s.domain == d), isNotEmpty,
            reason: d.label);
      }
      expect(map.inDomain(SkillDomain.other).every((s) => s.beta), isTrue);
    });

    test('bugünkü tüm kategoriler doğru beceriye çözülür', () {
      _launchCategories.forEach((category, skillId) {
        expect(map.resolve(category: category)?.id, skillId,
            reason: category);
      });
    });

    test('SkillKeys içindeki her kategori bir beceriye çözülür', () {
      for (final key in SkillKeys.mvp) {
        final category = SkillKeys.toCategory(key);
        if (category == null || category == 'routine') continue;
        expect(map.resolve(category: category), isNotNull, reason: key);
      }
    });

    test('senaryolar senaryo kimliğinden çözülür', () {
      expect(map.resolve(category: 'scenario', questionId: 'restaurant')?.id,
          'gy.restoran');
      expect(map.resolve(category: 'scenario', questionId: 'market')?.id,
          'gy.alisveris');
      expect(map.resolve(category: 'scenario', questionId: 'yok'), isNull);
    });

    test('rutin adımı kategoriden önce gelir', () {
      expect(map.resolve(category: 'routine', stepId: 'brush')?.id,
          'gy.dis_fircalama');
      expect(map.resolve(category: 'routine', stepId: 'coat')?.id,
          'gy.giyinme');
    });

    test('eski skill_key değerleri çözülür', () {
      expect(map.byLegacyKey('toplama')?.id, 'mat.toplama');
      expect(map.byLegacyKey('zit_kavramlar')?.id, 'dil.zit');
      expect(map.byLegacyKey('aac')?.id, 'gy.ihtiyac_bildirme');
    });

    test('hedef → beceri', () {
      expect(map.skillOfGoal('mat.toplama.h1')?.id, 'mat.toplama');
      expect(map.goalById('mat.toplama.h1')?.criterion, isNotEmpty);
    });

    test('BEP eşleştirme listesi haritadaki her hedefi içerir', () {
      final csv = File('docs/BEP_ESLESTIRME.csv').readAsStringSync();
      final rows = csv.split('\n').where((l) => l.trim().isNotEmpty).toList();
      final listed = {
        for (final r in rows.skip(1)) r.split(',').first.replaceAll('﻿', ''),
      };
      final goals = {
        for (final s in map.skills)
          for (final g in s.goals) g.id,
      };
      expect(listed, goals);
    });
  });

  group('Deneme formatı v2', () {
    test('v1 ipucu adları beş kademeli ölçeğe çevrilir', () {
      expect(PromptLevel.parse('none'), PromptLevel.independent);
      expect(PromptLevel.parse('replay'), PromptLevel.verbal);
      expect(PromptLevel.parse('hint'), PromptLevel.model);
      expect(PromptLevel.parse('physical'), PromptLevel.physical);
      expect(PromptLevel.parse(null), PromptLevel.independent);
    });

    test('ortam ve kaynak varsayılanları', () {
      expect(TrialContext.parse(null), TrialContext.app);
      expect(TrialContext.parse('home'), TrialContext.home);
      expect(TrialSource.parse(null), TrialSource.game);
      expect(TrialSource.parse('teacherObservation'),
          TrialSource.teacherObservation);
    });

    test('TrialBuilder beceri, hedef, ortam ve kaynağı doldurur', () {
      final at = DateTime(2026, 12, 1, 10);
      final attempts = [
        ActivityAttempt(
          id: 'a1',
          studentId: 'kid',
          skill: 'mathematics',
          category: 'addition',
          difficulty: 'easy',
          questionId: 'q1',
          givenAnswer: '5',
          correct: true,
          attemptedAt: at,
          durationMs: 3000,
        ),
        ActivityAttempt(
          id: 'a2',
          studentId: 'kid',
          skill: 'dailyLife',
          category: 'scenario',
          difficulty: 'easy',
          questionId: 'restaurant',
          givenAnswer: 'pizza',
          correct: true,
          attemptedAt: at.add(const Duration(minutes: 1)),
        ),
      ];
      final events = [
        TelemetryEvent(
          type: TelemetryEventType.answer,
          at: at,
          studentId: 'kid',
          sessionId: 's1',
          questionId: 'q1',
          data: const {
            'correct': true,
            'tryIndex': 1,
            'prompt': 'verbal',
            'context': 'home',
            'source': 'parentObservation',
          },
        ),
      ];

      final trials = TrialBuilder.build(attempts: attempts, events: events);

      expect(trials[0].skillId, 'mat.toplama');
      expect(trials[0].goalId, 'mat.toplama.h1');
      expect(trials[0].prompt, PromptLevel.verbal);
      expect(trials[0].context, TrialContext.home);
      expect(trials[0].source, TrialSource.parentObservation);
      expect(trials[0].isIndependentCorrect, isFalse);

      expect(trials[1].skillId, 'gy.restoran');
      expect(trials[1].context, TrialContext.app);
      expect(trials[1].source, TrialSource.game);
      expect(trials[1].isIndependentCorrect, isTrue);
    });
  });
}
