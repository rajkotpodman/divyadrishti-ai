import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../data/app_strings.dart';
import '../models/agent_models.dart';

class ProAboutScreen extends StatelessWidget {
  final AppLanguage language;

  const ProAboutScreen({super.key, required this.language});

  static const String whatsappProUrl = 'https://wa.me/919898048483';
  static const String donationUrl =
      'https://docs.google.com/forms/d/e/1FAIpQLScJ7WjuxEXqdoSlUtxN7NQ8UeKpbEAeA9iIO-IXOmBmYzlLHQ/viewform?usp=sharing&ouid=116676179363878319046';
  static const String digitalStoreUrl = 'https://wa.me/c/919898048483';
  static const String githubRepoUrl =
      'https://github.com/rajkotpodman/divyadrishti-ai';

  Future<void> _openExternal(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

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
                Row(
                  children: [
                    const Icon(Icons.auto_awesome, color: Color(0xFFD96B16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        AppStrings.t(language, 'app_title'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    IconButton(
                      tooltip: AppStrings.t(language, 'github_repo'),
                      icon: const Icon(Icons.code),
                      onPressed: () => _openExternal(githubRepoUrl),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  AppStrings.t(language, 'about_detailed_desc'),
                  style: const TextStyle(height: 1.45),
                ),
                const Divider(height: 24),
                Text(
                  AppStrings.t(language, 'creator_credit'),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4A1C0B),
                  ),
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _openExternal(githubRepoUrl),
                  child: Row(
                    children: [
                      const Icon(Icons.link, size: 18, color: Colors.blue),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '${AppStrings.t(language, 'github_repo')}: $githubRepoUrl',
                          style: const TextStyle(
                            color: Colors.blue,
                            decoration: TextDecoration.underline,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 8,
              runSpacing: 10,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFD96B16),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openExternal(whatsappProUrl),
                  child: Text(AppStrings.t(language, 'buy_pro_btn')),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openExternal(donationUrl),
                  child: Text(AppStrings.t(language, 'donate_btn')),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1565C0),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  onPressed: () => _openExternal(digitalStoreUrl),
                  child: Text(AppStrings.t(language, 'store_btn')),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Privacy & Permanent Memory',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  '• All 35+ interview answers, Kundali calculations, and uploaded photos are stored locally on your device as your Personal AI Agent.\n'
                  '• Your Google Account selection is saved permanently per AI provider so you do not have to sign in again.\n'
                  '• Astrology, Palmistry, and Samudrik Shastra readings are provided for cultural and informational guidance.',
                  style: TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 10),
                Text(
                  AppStrings.t(language, 'data_secure_device'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.green.shade800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
