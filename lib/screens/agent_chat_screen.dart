import 'package:flutter/material.dart';
import '../data/app_strings.dart';
import '../models/agent_models.dart';
import '../services/ai_provider_service.dart';
import '../services/voice_service.dart';

class AgentChatScreen extends StatefulWidget {
  final UserAgentProfile agent;
  final String apiKey;
  final AuthSession? session;
  final void Function(UserAgentProfile updatedAgent) onAgentUpdated;

  const AgentChatScreen({
    super.key,
    required this.agent,
    required this.apiKey,
    this.session,
    required this.onAgentUpdated,
  });

  @override
  State<AgentChatScreen> createState() => _AgentChatScreenState();
}

class _AgentChatScreenState extends State<AgentChatScreen> {
  final TextEditingController _msgCtrl = TextEditingController();
  final VoiceService _voice = VoiceService();
  final AIProviderService _ai = AIProviderService();

  bool _isSending = false;
  bool _isListening = false;
  bool _autoSpeakReply = true;

  @override
  void dispose() {
    _voice.stopSpeaking();
    _voice.stopListening();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendQuestion([String? overrideText]) async {
    final text = (overrideText ?? _msgCtrl.text).trim();
    if (text.isEmpty || _isSending) return;

    _msgCtrl.clear();
    final userMsg = AgentChatMessage(
      role: 'user',
      text: text,
      timestamp: DateTime.now(),
    );

    final withUser = widget.agent.copyWith(
      chatHistory: [...widget.agent.chatHistory, userMsg],
    );
    widget.onAgentUpdated(withUser);

    setState(() => _isSending = true);
    final replyText = await _ai.askFollowUp(
      agent: withUser,
      apiKey: widget.apiKey,
      session: widget.session,
      question: text,
    );

    final botMsg = AgentChatMessage(
      role: 'assistant',
      text: replyText,
      timestamp: DateTime.now(),
    );
    final withBot = withUser.copyWith(
      chatHistory: [...withUser.chatHistory, botMsg],
    );
    widget.onAgentUpdated(withBot);

    if (mounted) {
      setState(() => _isSending = false);
      if (_autoSpeakReply) {
        _voice.speak(replyText, widget.agent.language);
      }
    }
  }

  Future<void> _toggleMic() async {
    if (_isListening) {
      await _voice.stopListening();
      setState(() => _isListening = false);
      return;
    }
    final ok = await _voice.startListening(
      lang: widget.agent.language,
      onResult: (words, isFinal) {
        setState(() {
          _msgCtrl.text = words;
          if (isFinal) _isListening = false;
        });
      },
    );
    if (mounted) setState(() => _isListening = ok);
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.agent.language;
    final messages = widget.agent.chatHistory;
    final activeProvider = widget.session?.selectedProvider ?? widget.agent.aiProvider;
    final hasKey = widget.apiKey.trim().isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${widget.agent.displayName} • ${hasKey ? activeProvider.displayName : "Instant Free AI (${activeProvider.id.toUpperCase()})"}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ),
              IconButton(
                tooltip: 'Auto-speak AI replies',
                icon: Icon(_autoSpeakReply ? Icons.volume_up : Icons.volume_off),
                onPressed: () {
                  setState(() => _autoSpeakReply = !_autoSpeakReply);
                  if (!_autoSpeakReply) _voice.stopSpeaking();
                },
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: messages.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.forum_outlined, size: 52),
                        const SizedBox(height: 12),
                        Text(
                          AppStrings.t(lang, 'ask_ai_hint'),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (ctx, i) {
                    final m = messages[i];
                    final isUser = m.role == 'user';
                    return Align(
                      alignment:
                          isUser ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 320),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isUser
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(m.text),
                            if (!isUser)
                              Align(
                                alignment: Alignment.centerRight,
                                child: IconButton(
                                  icon: const Icon(Icons.volume_up, size: 18),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _voice.speak(m.text, lang),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_isSending) const LinearProgressIndicator(minHeight: 3),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton.filledTonal(
                  onPressed: _toggleMic,
                  icon: Icon(_isListening ? Icons.stop : Icons.mic),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: InputDecoration(
                      hintText: AppStrings.t(lang, 'ask_ai_hint'),
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _sendQuestion(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  onPressed: _isSending ? null : () => _sendQuestion(),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
