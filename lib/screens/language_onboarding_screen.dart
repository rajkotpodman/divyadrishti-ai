import 'package:flutter/material.dart';
import '../data/app_strings.dart';
import '../models/agent_models.dart';

class LanguageOnboardingScreen extends StatefulWidget {
  final AppLanguage initialLanguage;
  final void Function(AppLanguage selected) onLanguageConfirmed;

  const LanguageOnboardingScreen({
    super.key,
    this.initialLanguage = AppLanguage.hiIN,
    required this.onLanguageConfirmed,
  });

  @override
  State<LanguageOnboardingScreen> createState() =>
      _LanguageOnboardingScreenState();
}

class _LanguageOnboardingScreenState extends State<LanguageOnboardingScreen> {
  late AppLanguage _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialLanguage;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 52,
                color: Color(0xFFD96B16),
              ),
              const SizedBox(height: 10),
              Text(
                AppStrings.t(_selected, 'app_title'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF4A1C0B),
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                AppStrings.t(_selected, 'choose_language'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: AppLanguage.values.length,
                  itemBuilder: (ctx, i) {
                    final lang = AppLanguage.values[i];
                    final isSelected = lang == _selected;
                    return Card(
                      color: isSelected
                          ? Theme.of(context)
                              .colorScheme
                              .primaryContainer
                              .withValues(alpha: 0.7)
                          : null,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        dense: true,
                        leading: Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        title: Text(
                          lang.nativeName,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text('${lang.englishName} (${lang.localeCode})'),
                        onTap: () => setState(() => _selected = lang),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => widget.onLanguageConfirmed(_selected),
                icon: const Icon(Icons.arrow_forward),
                label: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    AppStrings.t(_selected, 'continue'),
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
