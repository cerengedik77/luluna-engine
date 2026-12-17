import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/navigation.dart';
import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../data/models/child_profile.dart';
import '../../data/models/user_role.dart';
import '../../data/providers.dart';
import '../../data/repositories/family_session_repository.dart';
import '../family/presentation/family_session_providers.dart';

class ChildProfileScreen extends ConsumerStatefulWidget {
  const ChildProfileScreen({super.key, this.initialName});

  /// Yeni çocuk eklenirken velinin yazdığı ad.
  final String? initialName;

  @override
  ConsumerState<ChildProfileScreen> createState() =>
      _ChildProfileScreenState();
}

class _ChildProfileScreenState extends ConsumerState<ChildProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late List<String> _triggers;
  late List<String> _calmingItems;
  late VoiceTone _voiceTone;

  String? _selectedAgeGroup;
  late List<String> _selectedInterests;
  String? _selectedCommunicationLevel;
  String? _selectedPrimaryFocus;
  String? _selectedEducationEnvironment;
  bool _highSensitivitySound = false;
  bool _highSensitivityVisual = false;

  static const _ageDetails = [
    (title: '3-5 Yaş', subtitle: 'Okul Öncesi', value: '3-5 Yaş (Okul Öncesi)'),
    (title: '6-8 Yaş', subtitle: 'İlkokul', value: '6-8 Yaş (İlkokul)'),
    (title: '9-12 Yaş', subtitle: 'Ortaokul', value: '9-12 Yaş'),
    (title: '13+ Yaş', subtitle: 'Genç / İleri', value: '13+ Yaş'),
  ];

  static const _communicationDetails = [
    (
      title: 'Sözsüz / Görsel İletişim (AAC)',
      subtitle: 'Görsel kartlar, semboller ve jestlerle iletişim kurar',
      icon: Icons.touch_app_rounded,
    ),
    (
      title: 'Tek Kelimeler / Kısa İfadeler',
      subtitle: 'Temel ihtiyaçlarını tekil sözcüklerle ifade eder',
      icon: Icons.short_text_rounded,
    ),
    (
      title: 'Cümle Kurabiliyor (Konuşma Desteği)',
      subtitle: 'Cümle kurabilir, telaffuz ve artikülasyonda destek gerekir',
      icon: Icons.chat_bubble_outline_rounded,
    ),
    (
      title: 'Akıcı Konuşuyor',
      subtitle: 'Rahatça konuşur, sosyal iletişim ve anlama hedeflenir',
      icon: Icons.record_voice_over_rounded,
    ),
  ];

  static const _focusDetails = [
    (
      title: 'Otizm Spektrum Desteği',
      subtitle: 'Sosyal iletişim, duyusal denge ve rutin alışkanlıklar',
      icon: Icons.psychology_outlined,
    ),
    (
      title: 'Dikkat ve Odaklanma (DEHB)',
      subtitle: 'Konsantrasyon, odaklanma süresi ve yönerge takibi',
      icon: Icons.center_focus_strong_rounded,
    ),
    (
      title: 'Dil ve Konuşma Becerisi',
      subtitle: 'Kelime haznesi, sesletim ve ifade edici dil',
      icon: Icons.record_voice_over_outlined,
    ),
    (
      title: 'İnce Motor (Çizim / Yazma)',
      subtitle: 'El kasları, çizgi çizme ve koordinasyon egzersizleri',
      icon: Icons.draw_rounded,
    ),
    (
      title: 'Sosyal ve Günlük Yaşam',
      subtitle: 'Öz bakım, duyguları tanıma ve toplumsal uyum',
      icon: Icons.people_alt_outlined,
    ),
  ];

  static const _educationDetails = [
    (
      title: 'Özel Eğitim ve Rehabilitasyon',
      subtitle: 'Kurumda bireysel veya grup özel eğitimi alıyor',
      icon: Icons.apartment_rounded,
    ),
    (
      title: 'Kaynaştırma / Normal Okul',
      subtitle: 'Akranlarıyla birlikte genel sınıfta eğitim görüyor',
      icon: Icons.school_rounded,
    ),
    (
      title: 'Yalnızca Evde Destek',
      subtitle: 'Gelişim süreçleri evde aile rehberliğinde yürütülüyor',
      icon: Icons.home_rounded,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final existing = ref.read(appStateProvider).profile;
    _nameController =
        TextEditingController(text: existing?.name ?? widget.initialName ?? '');
    _triggers = [...?existing?.triggers];
    _calmingItems = [...?existing?.calmingItems];
    _voiceTone = existing?.voiceTone ?? VoiceTone.compassionate;

    _selectedAgeGroup = existing?.ageGroup ?? _ageDetails[0].value;
    _selectedInterests = [...?existing?.interests];
    _selectedCommunicationLevel =
        existing?.communicationLevel ?? _communicationDetails[0].title;
    _selectedPrimaryFocus = existing?.primaryFocus ?? _focusDetails[0].title;
    _selectedEducationEnvironment =
        existing?.educationEnvironment ?? _educationDetails[0].title;
    _highSensitivitySound = existing?.highSensitivitySound ?? false;
    _highSensitivityVisual = existing?.highSensitivityVisual ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = ChildProfile(
      name: _nameController.text.trim(),
      triggers: _triggers,
      calmingItems: _calmingItems,
      voiceTone: _voiceTone,
      ageGroup: _selectedAgeGroup,
      interests: _selectedInterests,
      communicationLevel: _selectedCommunicationLevel,
      primaryFocus: _selectedPrimaryFocus,
      educationEnvironment: _selectedEducationEnvironment,
      highSensitivitySound: _highSensitivitySound,
      highSensitivityVisual: _highSensitivityVisual,
    );
    try {
      await ref.read(appStateProvider.notifier).saveProfile(profile);
    } catch (e) {
      if (!mounted) return;
      showLulunaSnack(
        context,
        message:
            'Profil cihaza kaydedildi ancak buluta yazılamadı. '
            'İnterneti kontrol edip tekrar deneyin.',
        icon: Icons.cloud_off_outlined,
        isError: true,
      );
      return;
    }

    // Duyusal ayarları accessibility provider ile senkronize et
    if (_highSensitivityVisual) {
      final acc = ref.read(educationAccessibilityProvider);
      await ref.read(educationAccessibilityProvider.notifier).update(
            acc.copyWith(
              reducedDistractionMode: true,
              animationEnabled: false,
            ),
          );
    }

    if (!mounted) return;
    ref.invalidate(parentInviteCodeProvider);

    final role = ref.read(appStateProvider).role;
    if (role == UserRole.parent) {
      await ref
          .read(familySurfaceProvider.notifier)
          .setSurface(FamilySurface.parent);
      if (!mounted) return;
      context.go('/parent');
      return;
    }

    if (context.canPop()) {
      lulunaGoBack(context, fallbackLocation: '/student');
      return;
    }
    context.go('/student');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final role = ref.watch(appStateProvider).role;
    final home = role == UserRole.parent ? '/parent' : '/student';

    return EducationChromeScaffold(
      title: 'Çocuk Profili',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () async {
        final hasProfile = ref.read(appStateProvider).profile != null;
        if (!hasProfile && role == UserRole.parent) {
          await ref.read(appStateProvider.notifier).clearRole();
          if (context.mounted) {
            lulunaGoBack(context, fallbackLocation: '/onboarding/role');
          }
          return;
        }
        if (context.mounted) {
          if (role == UserRole.parent && hasProfile) {
            await ref
                .read(familySurfaceProvider.notifier)
                .setSurface(FamilySurface.parent);
            if (context.mounted) context.go('/parent');
            return;
          }
          lulunaGoBack(
            context,
            fallbackLocation: hasProfile ? home : '/onboarding/role',
          );
        }
      },
      body: Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            const EducationHubIntro(
              headline: 'Çocuğunu Tanıyalım',
              subtitle:
                  'Gireceğin bilgiler; oyunların zorluğunu ve sevdiği temaları '
                  'çocuğuna özel uyarlar.',
            ),

            // Kart 1: Temel Bilgiler
            LulunaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Temel Bilgiler',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Çocuğun adı',
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: (value) => (value == null || value.trim().isEmpty)
                        ? 'Lütfen bir isim girin'
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Yaş Grubu',
                    style: textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _AgeGridPill(
                              title: _ageDetails[0].title,
                              subtitle: _ageDetails[0].subtitle,
                              isSelected: _selectedAgeGroup == _ageDetails[0].value,
                              onTap: () => setState(
                                  () => _selectedAgeGroup = _ageDetails[0].value),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _AgeGridPill(
                              title: _ageDetails[1].title,
                              subtitle: _ageDetails[1].subtitle,
                              isSelected: _selectedAgeGroup == _ageDetails[1].value,
                              onTap: () => setState(
                                  () => _selectedAgeGroup = _ageDetails[1].value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _AgeGridPill(
                              title: _ageDetails[2].title,
                              subtitle: _ageDetails[2].subtitle,
                              isSelected: _selectedAgeGroup == _ageDetails[2].value,
                              onTap: () => setState(
                                  () => _selectedAgeGroup = _ageDetails[2].value),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _AgeGridPill(
                              title: _ageDetails[3].title,
                              subtitle: _ageDetails[3].subtitle,
                              isSelected: _selectedAgeGroup == _ageDetails[3].value,
                              onTap: () => setState(
                                  () => _selectedAgeGroup = _ageDetails[3].value),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Kart 3: İletişim ve Gelişim Odağı
            LulunaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'İletişim ve Konuşma Düzeyi',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'AAC kartları ve sesli alıştırmalar bu düzeye göre uyarlanır.',
                    style: textTheme.bodySmall?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in _communicationDetails)
                    _SelectableCardOption(
                      title: item.title,
                      subtitle: item.subtitle,
                      icon: item.icon,
                      isSelected: _selectedCommunicationLevel == item.title,
                      onTap: () => setState(
                          () => _selectedCommunicationLevel = item.title),
                    ),
                  const SizedBox(height: 18),
                  Text(
                    'Öncelikli Gelişim / Destek Alanı',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Ana sayfadaki önerilen egzersiz akışını belirler.',
                    style: textTheme.bodySmall?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in _focusDetails)
                    _SelectableCardOption(
                      title: item.title,
                      subtitle: item.subtitle,
                      icon: item.icon,
                      isSelected: _selectedPrimaryFocus == item.title,
                      onTap: () => setState(
                          () => _selectedPrimaryFocus = item.title),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kart 4: Eğitim Ortamı & Ses Tonu
            LulunaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Eğitim Ortamı',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Çocuğun takip ettiği eğitim süreci',
                    style: textTheme.bodySmall?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final item in _educationDetails)
                    _SelectableCardOption(
                      title: item.title,
                      subtitle: item.subtitle,
                      icon: item.icon,
                      isSelected: _selectedEducationEnvironment == item.title,
                      onTap: () => setState(
                          () => _selectedEducationEnvironment = item.title),
                    ),
                  const SizedBox(height: 20),
                  Text(
                    'Sesli Yönerge Tonu',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Etkinliklerde seslendirme tonu',
                    style: textTheme.bodySmall?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        for (final tone in VoiceTone.values)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setState(() => _voiceTone = tone),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                                decoration: BoxDecoration(
                                  color: _voiceTone == tone
                                      ? const Color(0xFF4458AC)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: _voiceTone == tone
                                      ? const [
                                          BoxShadow(
                                            color: Color(0x334458AC),
                                            blurRadius: 8,
                                            offset: Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Text(
                                  tone.label,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: _voiceTone == tone
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: _voiceTone == tone
                                        ? Colors.white
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kart 5: Duyusal Tercihler (Erişilebilirlik)
            LulunaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Duyusal Tercihler',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Çocuğun rahat hissetmesi için arayüz hassasiyeti ayarları',
                    style: textTheme.bodySmall?.copyWith(
                      color: LulunaColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Yüksek Ses Hassasiyeti',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    subtitle: const Text(
                      'Ani ve yüksek ses efektleri yumuşatılır veya kapatılır.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    value: _highSensitivitySound,
                    onChanged: (v) => setState(() => _highSensitivitySound = v),
                  ),
                  const Divider(height: 1, color: Color(0xFFF1F5F9)),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Hareketli Görsel Hassasiyeti',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                    subtitle: const Text(
                      'Dikkat dağıtıcı animasyonlar ve parlak efektler azaltılır.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                    ),
                    value: _highSensitivityVisual,
                    onChanged: (v) => setState(() => _highSensitivityVisual = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Kart 6: Özel Notlar ve Tetikleyiciler (Genişletilebilir)
            LulunaCard(
              child: Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    'Özel Notlar & Tetikleyiciler (İsteğe Bağlı)',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  subtitle: const Text(
                    'Fobiler, özel sakinleştiriciler ve ek ayrıntılar',
                    style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                  ),
                  children: [
                    const SizedBox(height: 12),
                    _ChipListEditor(
                      title: 'Dikkat Edilecek Durumlar (Tetikleyiciler)',
                      subtitle: 'Örn: Yüksek ses, karanlık, kalabalık ortam',
                      hint: 'Durum ekle...',
                      items: _triggers,
                      onChanged: (items) => setState(() => _triggers = items),
                    ),
                    const SizedBox(height: 16),
                    _ChipListEditor(
                      title: 'Motive Eden / Sakinleştiren Şeyler',
                      subtitle: 'Örn: Su sesi, favori oyuncağı, ninni',
                      hint: 'Öğe ekle...',
                      items: _calmingItems,
                      onChanged: (items) => setState(() => _calmingItems = items),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            LulunaPrimaryButton(
              label: role == UserRole.parent
                  ? 'Kaydet ve Veli Paneline Dön'
                  : 'Kaydet ve Başla',
              icon: Icons.check,
              onPressed: _save,
            ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AgeGridPill extends StatelessWidget {
  const _AgeGridPill({
    required this.title,
    required this.subtitle,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? const Color(0xFFEEF4FF) : const Color(0xFFFAFCFF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isSelected ? const Color(0xFF4458AC) : const Color(0xFFE2E8F0),
              width: isSelected ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? const Color(0xFF1E293B) : const Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: isSelected ? const Color(0xFF4458AC) : const Color(0xFF94A3B8),
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectableCardOption extends StatelessWidget {
  const _SelectableCardOption({
    required this.title,
    required this.isSelected,
    required this.onTap,
    this.subtitle,
    this.icon,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected ? const Color(0xFFEEF4FF) : const Color(0xFFFAFCFF),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? const Color(0xFF4458AC) : const Color(0xFFE2E8F0),
                width: isSelected ? 1.6 : 1.0,
              ),
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFDCE6FC)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      icon,
                      size: 20,
                      color: isSelected
                          ? const Color(0xFF384DA5)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected
                              ? const Color(0xFF1E293B)
                              : const Color(0xFF475569),
                        ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isSelected
                                ? const Color(0xFF475569)
                                : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? const Color(0xFF4458AC)
                          : const Color(0xFFCBD5E1),
                      width: isSelected ? 6 : 1.5,
                    ),
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChipListEditor extends StatefulWidget {
  const _ChipListEditor({
    required this.title,
    required this.hint,
    required this.items,
    required this.onChanged,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final String hint;
  final List<String> items;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_ChipListEditor> createState() => _ChipListEditorState();
}

class _ChipListEditorState extends State<_ChipListEditor> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _add() {
    final value = _controller.text.trim();
    if (value.isEmpty) return;
    widget.onChanged([...widget.items, value]);
    _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
        if (widget.subtitle != null) ...[
          const SizedBox(height: 4),
          Text(
            widget.subtitle!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: LulunaColors.onSurfaceVariant,
                ),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            hintText: widget.hint,
            filled: true,
            fillColor: LulunaColors.surfaceContainerLowest,
            suffixIcon: IconButton(
              icon: const Icon(Icons.add, color: LulunaColors.primary),
              onPressed: _add,
            ),
          ),
          onSubmitted: (_) => _add(),
        ),
        if (widget.items.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final item in widget.items)
                Chip(
                  label: Text(item),
                  backgroundColor: LulunaColors.secondaryContainer,
                  labelStyle: const TextStyle(
                    color: LulunaColors.onSecondaryContainer,
                    fontWeight: FontWeight.w500,
                  ),
                  deleteIconColor: LulunaColors.onSecondaryContainer,
                  side: BorderSide.none,
                  onDeleted: () => widget.onChanged(
                    [...widget.items]..remove(item),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
