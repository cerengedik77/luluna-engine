import 'package:flutter/material.dart';

import '../navigation.dart';

/// Pilot sürümünde kilitli özelliğin yerine gösterilen ekran.
class PaidFeatureScreen extends StatelessWidget {
  const PaidFeatureScreen({
    super.key,
    required this.title,
    required this.description,
    this.fallbackLocation = '/',
  });

  final String title;
  final String description;
  final String fallbackLocation;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              lulunaGoBack(context, fallbackLocation: fallbackLocation),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline_rounded, size: 64),
              const SizedBox(height: 16),
              Text(
                'Ücretli sürümde açılacak',
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(description, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
