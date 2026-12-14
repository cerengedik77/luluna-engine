import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../data/providers.dart';
import '../data/feedback_model.dart';
import '../data/feedback_repository.dart';

/// LuLuna sade ve akıllı geri bildirim/değerlendirme sayfasını açar.
Future<void> showLuLunaFeedbackSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => const FeedbackBottomSheet(),
  );
}

class FeedbackBottomSheet extends ConsumerStatefulWidget {
  const FeedbackBottomSheet({super.key});

  @override
  ConsumerState<FeedbackBottomSheet> createState() =>
      _FeedbackBottomSheetState();
}

class _FeedbackBottomSheetState extends ConsumerState<FeedbackBottomSheet> {
  int _rating = 5;
  final _commentController = TextEditingController();
  var _isSubmitting = false;
  var _submitted = false;

  String get _ratingLabel => switch (_rating) {
        1 => 'Geliştirilmesi Gereken Noktalar Var',
        2 => 'Daha İyi Olabilir',
        3 => 'Fena Değil / Eksikler Var',
        4 => 'Çok Başarılı! 😊',
        _ => 'Harika, Çok Sevdik!',
      };

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final app = ref.read(appStateProvider);
    final repository = ref.read(feedbackRepositoryProvider);

    final feedback = AppFeedback(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      rating: _rating,
      category: 'Genel',
      comment: _commentController.text.trim(),
      createdAt: DateTime.now(),
      userRole: app.role?.name,
      appVersion: '1.0.1',
    );

    await repository.saveFeedback(feedback);

    if (!mounted) return;
    setState(() {
      _isSubmitting = false;
      _submitted = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _submitted ? _buildSuccessView() : _buildFormView(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormView() {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey('form_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: const Color(0xFFEEF4FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(
                Icons.star_rounded,
                size: 28,
                color: LulunaColors.button,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'LuLuna\'yı Değerlendir',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fikirleriniz çocuklarımızın geleceği için kıymetli.',
                    style: textTheme.bodySmall?.copyWith(
                      color: const Color(0xFF64748B),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  final starValue = index + 1;
                  final isSelected = starValue <= _rating;
                  return IconButton(
                    key: Key('star_$starValue'),
                    iconSize: 42,
                    visualDensity: VisualDensity.compact,
                    splashRadius: 26,
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _rating = starValue);
                    },
                    icon: Icon(
                      isSelected
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: isSelected
                          ? const Color(0xFFFFA000)
                          : const Color(0xFFCBD5E1),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  _ratingLabel,
                  key: ValueKey(_rating),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF334155),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          'Görüş veya Öneriniz (Opsiyonel)',
          style: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: const Color(0xFF334155),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _commentController,
          maxLines: 3,
          minLines: 2,
          style: const TextStyle(fontSize: 14.5, color: Color(0xFF1E293B)),
          decoration: InputDecoration(
            hintText:
                'Uygulama deneyiminiz hakkında paylaşmak istedikleriniz...',
            hintStyle:
                const TextStyle(color: Color(0xFF94A3B8), fontSize: 13.5),
            filled: true,
            fillColor: const Color(0xFFF8FAFC),
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(
                color: LulunaColors.button,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 52,
          child: FilledButton(
            key: const Key('submit_feedback_button'),
            onPressed: _isSubmitting ? null : _submit,
            style: FilledButton.styleFrom(
              backgroundColor: LulunaColors.button,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Görüşümü Gönder',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView() {
    final repository = ref.read(feedbackRepositoryProvider);
    final isHighRating = _rating >= 4;

    return Padding(
      key: const ValueKey('success_view'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        children: [
          Text(
            isHighRating
                ? 'Çok Teşekkür Ederiz!'
                : 'Görüşünüz Alındı 💙',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E293B),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            isHighRating
                ? 'Güzel değerlendirmeniz bizim için çok kıymetli. '
                    'LuLuna\'yı mağazada da 5 yıldızla puanlayarak daha fazla özel eğitim öğrencisine ve aileye ulaşmamıza yardımcı olmak ister misiniz?'
                : 'Geri bildiriminiz için teşekkürler! LuLuna\'yı geliştirmek ve size en iyi deneyimi sunmak için ekibimiz notlarınızı hemen inceleyecek.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.45,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 26),
          if (isHighRating) ...[
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                key: const Key('rate_on_store_button'),
                onPressed: () async {
                  await repository.openPlayStore();
                  if (mounted) Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: LulunaColors.button,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Mağazada Puanla',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: TextButton(
                key: const Key('close_feedback_button'),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Kapat',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ),
          ] else ...[
            if (_commentController.text.isNotEmpty) ...[
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('send_email_button'),
                  onPressed: () async {
                    await repository.sendEmail(
                      subject: 'LuLuna Geri Bildirim ($_rating Yıldız)',
                      body: _commentController.text,
                    );
                    if (mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.email_outlined, size: 18),
                  label: const Text(
                    'E-posta Olarak da İlet',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: LulunaColors.button,
                    side: const BorderSide(color: Color(0xFFD8E2FF)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                key: const Key('done_feedback_button'),
                onPressed: () => Navigator.of(context).pop(),
                style: FilledButton.styleFrom(
                  backgroundColor: LulunaColors.button,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  'Tamam',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
