import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/agent_models.dart';
import '../services/voice_service.dart';

class AgentReportScreen extends StatefulWidget {
  final UserAgentProfile agent;

  const AgentReportScreen({super.key, required this.agent});

  @override
  State<AgentReportScreen> createState() => _AgentReportScreenState();
}

class _AgentReportScreenState extends State<AgentReportScreen> {
  final VoiceService _voice = VoiceService();

  @override
  void dispose() {
    _voice.stopSpeaking();
    super.dispose();
  }

  void _showJsonExport(BuildContext context) {
    final jsonStr = widget.agent.toPrettyJson();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('On-Device AI Agent JSON'),
        content: SizedBox(
          width: double.maxFinite,
          height: 360,
          child: SingleChildScrollView(
            child: SelectableText(
              jsonStr,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 11),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: jsonStr));
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Agent JSON copied to clipboard')),
              );
            },
            child: const Text('Copy JSON'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.agent.report;
    final sections = [
      ('Kundali Overview', Icons.auto_awesome, r.kundaliOverview),
      ('Horoscope Reading', Icons.brightness_5, r.horoscopeReading),
      ('Palmistry (Hastarekha)', Icons.back_hand_outlined, r.palmistryReading),
      ('Face Reading', Icons.face_retouching_natural, r.faceReading),
      ('Samudrik Body Reading', Icons.accessibility_new, r.bodySamudrikReading),
      ('Future Predictions', Icons.trending_up, r.futurePredictions),
      ('Remedies & Guidance', Icons.spa_outlined, r.remediesAndGuidance),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: Theme.of(context)
              .colorScheme
              .primaryContainer
              .withValues(alpha: 0.5),
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.smart_toy)),
            title: Text(
              '${widget.agent.displayName} • AI Agent',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              'Provider: ${widget.agent.aiProvider.displayName} • '
              '${widget.agent.answers.length} answers • '
              '${widget.agent.photoPaths.length} photos',
            ),
            trailing: IconButton(
              tooltip: 'View Agent JSON',
              icon: const Icon(Icons.data_object),
              onPressed: () => _showJsonExport(context),
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...sections.where((s) => s.$3.trim().isNotEmpty).map(
              (s) => Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(s.$2, color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.$1,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Speak aloud',
                            icon: const Icon(Icons.volume_up_outlined),
                            onPressed: () =>
                                _voice.speak(s.$3, widget.agent.language),
                          ),
                        ],
                      ),
                      const Divider(),
                      Text(
                        s.$3,
                        style: const TextStyle(height: 1.45, fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}
