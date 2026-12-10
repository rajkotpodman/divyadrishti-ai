import 'package:flutter/material.dart';

class AboutPrivacyScreen extends StatelessWidget {
  const AboutPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vedic Kundali — Jyotish',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 4),
                const Text('Version 1.0.0 • Offline Vedic Astrology Engine'),
                const SizedBox(height: 12),
                const Text(
                  'Calculates Sidereal (Nirayana) planetary longitudes using Chitra Paksha (Lahiri) Ayanamsa, Lagna & Navamsha (D-9) charts in both North Indian and South Indian styles, Janma Panchang, 120-year Vimshottari Dasha, Yogas & Doshas, and 36-point Ashtakoota Gun Milan.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Privacy Policy',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  '• 100% Offline Processing: All astronomical and astrological calculations are performed locally on your device.\n'
                  '• Local Storage Only: Birth profiles you save are stored exclusively on your device using Android local storage.\n'
                  '• Zero Data Collection: We do not collect, transmit, sell, or share your personal birth details, location, or usage data with any third party.\n'
                  '• No Account Required: Use all features without signing in.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Astrological Disclaimer',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  'This application is intended for cultural, educational, and informational purposes based on traditional Vedic Jyotish principles. Predictions and compatibility scores should not replace professional medical, legal, or financial advice.',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
