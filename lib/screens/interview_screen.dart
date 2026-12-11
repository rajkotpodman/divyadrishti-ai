import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../data/app_strings.dart';
import '../data/indian_cities.dart';
import '../data/interview_questions.dart';
import '../engine/kundali_engine.dart';
import '../models/agent_models.dart';
import '../models/kundali_models.dart';
import '../services/ai_provider_service.dart';
import '../services/voice_service.dart';

class InterviewScreen extends StatefulWidget {
  final AppLanguage language;
  final AuthSession session;

  const InterviewScreen({
    super.key,
    required this.language,
    required this.session,
  });

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  final VoiceService _voice = VoiceService();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _textCtrl = TextEditingController();

  final Map<String, String> _answers = {};
  final Map<String, String> _photoPaths = {};

  int _currentIndex = 0;
  bool _isListening = false;
  bool _isGenerating = false;

  double _birthLat = 22.3039; // Default Rajkot/Gujarat
  double _birthLon = 70.8022;
  double _birthTz = 5.5;

  List<InterviewQuestion> get _activeQuestions =>
      InterviewFlowData.activeQuestionsFor(_answers);

  InterviewQuestion get _currentQuestion => _activeQuestions[_currentIndex];

  @override
  void initState() {
    super.initState();
    _answers['q3_dob'] = '1995-08-15';
    _answers['q5_birth_time'] = '10:30';
    _speakCurrentQuestion();
  }

  @override
  void dispose() {
    _voice.stopSpeaking();
    _voice.stopListening();
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _speakCurrentQuestion() async {
    final q = _currentQuestion;
    await _voice.speak(q.textFor(widget.language), widget.language);
  }

  void _syncControllerToQuestion() {
    final q = _currentQuestion;
    _textCtrl.text = _answers[q.id] ?? '';
  }

  Future<void> _toggleListen() async {
    if (_isListening) {
      await _voice.stopListening();
      setState(() => _isListening = false);
      return;
    }
    final started = await _voice.startListening(
      lang: widget.language,
      onResult: (words, isFinal) {
        setState(() {
          _textCtrl.text = words;
          _answers[_currentQuestion.id] = words;
          if (isFinal) _isListening = false;
        });
      },
      onStatus: (status) {
        if (status == 'done' || status == 'notListening') {
          if (mounted) setState(() => _isListening = false);
        }
      },
    );
    if (mounted) {
      setState(() => _isListening = started);
      if (!started) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission or speech recognition unavailable.'),
          ),
        );
      }
    }
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final XFile? file = await _picker.pickImage(
      source: source,
      maxWidth: 1280,
      imageQuality: 85,
    );
    if (file != null) {
      setState(() {
        _photoPaths[_currentQuestion.id] = file.path;
        _answers[_currentQuestion.id] = file.path;
      });
    }
  }

  void _matchCityCoordinates(String placeText) {
    final lower = placeText.toLowerCase();
    for (final city in kIndianCities) {
      if (lower.contains(city.name.toLowerCase())) {
        _birthLat = city.latitude;
        _birthLon = city.longitude;
        _birthTz = city.timezoneOffsetHours;
        return;
      }
    }
  }

  Future<void> _nextOrFinish() async {
    final q = _currentQuestion;
    if (q.type == QuestionType.textOrVoice ||
        q.type == QuestionType.numberOrVoice) {
      _answers[q.id] = _textCtrl.text.trim();
      if (q.id == 'q4_birth_place') {
        _matchCityCoordinates(_answers[q.id] ?? '');
      }
    }

    if (q.required) {
      final val = q.type == QuestionType.imageUpload
          ? (_photoPaths[q.id] ?? '')
          : (_answers[q.id] ?? '');
      if (val.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(q.textFor(widget.language))),
        );
        return;
      }
    }

    await _voice.stopListening();
    await _voice.stopSpeaking();

    final questions = _activeQuestions;
    if (_currentIndex < questions.length - 1) {
      setState(() {
        _currentIndex++;
        _isListening = false;
        _syncControllerToQuestion();
      });
      await _speakCurrentQuestion();
    } else {
      await _generateAgentAndFinish();
    }
  }

  void _previous() {
    if (_currentIndex > 0) {
      _voice.stopListening();
      _voice.stopSpeaking();
      setState(() {
        _currentIndex--;
        _isListening = false;
        _syncControllerToQuestion();
      });
      _speakCurrentQuestion();
    }
  }

  Future<void> _generateAgentAndFinish() async {
    setState(() => _isGenerating = true);

    final dobStr = _answers['q3_dob'] ?? '1995-08-15';
    final timeStr = _answers['q5_birth_time'] ?? '10:30';
    final dob = DateTime.tryParse(dobStr) ?? DateTime(1995, 8, 15);
    final timeParts = timeStr.split(':');
    final hour = int.tryParse(timeParts.first) ?? 10;
    final minute = timeParts.length > 1 ? (int.tryParse(timeParts[1]) ?? 30) : 30;

    final birthProfile = BirthProfile(
      id: 'agent_${DateTime.now().millisecondsSinceEpoch}',
      name: _answers['q1_name']?.trim().isNotEmpty == true
          ? _answers['q1_name']!.trim()
          : 'DivyaDrishti User',
      birthDateTime: DateTime(dob.year, dob.month, dob.day, hour, minute),
      placeName: _answers['q4_birth_place']?.trim().isNotEmpty == true
          ? _answers['q4_birth_place']!.trim()
          : 'Rajkot, Gujarat',
      latitude: _birthLat,
      longitude: _birthLon,
      timezoneOffsetHours: _birthTz,
      gender: _answers['q2_gender'] ?? 'Male',
    );

    final chart = KundaliEngine.calculate(birthProfile);
    final summary = AIProviderService.buildKundaliSummaryMap(chart);

    final aiService = AIProviderService();
    final res = await aiService.generateFullReport(
      provider: widget.session.selectedProvider,
      apiKey: widget.session.activeApiKey,
      session: widget.session,
      language: widget.language,
      answers: _answers,
      photoPaths: _photoPaths,
      kundaliSummary: summary,
    );

    final agent = UserAgentProfile(
      agentId: birthProfile.id,
      createdAt: DateTime.now(),
      language: widget.language,
      aiProvider: widget.session.selectedProvider,
      answers: Map<String, String>.from(_answers),
      photoPaths: Map<String, String>.from(_photoPaths),
      birthProfile: birthProfile,
      calculatedKundaliSummary: summary,
      report: res.report,
      chatHistory: const [],
    );

    if (mounted) {
      if (res.notice != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res.notice!)),
        );
      }
      Navigator.of(context).pop(agent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language;
    final questions = _activeQuestions;
    final q = _currentQuestion;
    final progress = (_currentIndex + 1) / questions.length;

    if (_isGenerating) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 20),
                Text(
                  AppStrings.t(lang, 'creating_agent'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${AppStrings.t(lang, 'interview_title')} (${_currentIndex + 1}/${questions.length})',
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.t(lang, 'speak_question'),
            icon: const Icon(Icons.volume_up),
            onPressed: _speakCurrentQuestion,
          ),
          IconButton(
            tooltip: _voice.isMuted ? 'Unmute' : 'Mute',
            icon: Icon(_voice.isMuted ? Icons.volume_off : Icons.hearing),
            onPressed: () {
              setState(() => _voice.isMuted = !_voice.isMuted);
              if (_voice.isMuted) _voice.stopSpeaking();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          LinearProgressIndicator(value: progress, minHeight: 6),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Chip(
                  label: Text(q.categoryKey),
                  avatar: const Icon(Icons.category_outlined, size: 16),
                ),
                const SizedBox(height: 12),
                Card(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.45),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.textFor(lang),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.play_arrow, size: 18),
                              label: Text(AppStrings.t(lang, 'speak_question')),
                              onPressed: _speakCurrentQuestion,
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.speed, size: 18),
                              label: Text(
                                '${(_voice.speechRate * 2).toStringAsFixed(1)}x',
                              ),
                              onPressed: () {
                                setState(() {
                                  _voice.speechRate = _voice.speechRate >= 0.65
                                      ? 0.40
                                      : _voice.speechRate + 0.12;
                                });
                                _speakCurrentQuestion();
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _buildInputArea(q, lang),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (_currentIndex > 0)
                    OutlinedButton.icon(
                      onPressed: _previous,
                      icon: const Icon(Icons.arrow_back),
                      label: Text(AppStrings.t(lang, 'previous')),
                    ),
                  const Spacer(),
                  if (!q.required)
                    TextButton(
                      onPressed: () {
                        _answers.remove(q.id);
                        _textCtrl.clear();
                        _nextOrFinish();
                      },
                      child: Text(AppStrings.t(lang, 'skip')),
                    ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _nextOrFinish,
                    icon: Icon(_currentIndex == questions.length - 1
                        ? Icons.auto_awesome
                        : Icons.arrow_forward),
                    label: Text(
                      _currentIndex == questions.length - 1
                          ? AppStrings.t(lang, 'create_my_agent')
                          : AppStrings.t(lang, 'next'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(InterviewQuestion q, AppLanguage lang) {
    switch (q.type) {
      case QuestionType.textOrVoice:
      case QuestionType.numberOrVoice:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _textCtrl,
              maxLines: q.type == QuestionType.numberOrVoice ? 1 : 3,
              keyboardType: q.type == QuestionType.numberOrVoice
                  ? TextInputType.text
                  : TextInputType.multiline,
              decoration: InputDecoration(
                hintText: AppStrings.t(lang, 'type_answer_hint'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => _answers[q.id] = v,
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: _toggleListen,
              icon: Icon(_isListening ? Icons.stop : Icons.mic),
              label: Text(
                _isListening
                    ? AppStrings.t(lang, 'mic_listening')
                    : AppStrings.t(lang, 'mic_listen'),
              ),
            ),
            if (q.id == 'q4_birth_place') ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ['Rajkot', 'Ahmedabad', 'Surat', 'Vadodara', 'New Delhi', 'Mumbai']
                    .map(
                      (c) => ActionChip(
                        label: Text(c),
                        onPressed: () {
                          setState(() {
                            _textCtrl.text = c;
                            _answers[q.id] = c;
                            _matchCityCoordinates(c);
                          });
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        );

      case QuestionType.choice:
        final opts = q.optionsFor(lang);
        final selected = _answers[q.id];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: opts.map((opt) {
            final isSel = selected == opt;
            return ChoiceChip(
              label: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(opt, style: const TextStyle(fontSize: 15)),
              ),
              selected: isSel,
              onSelected: (_) => setState(() => _answers[q.id] = opt),
            );
          }).toList(),
        );

      case QuestionType.date:
        final currentDate =
            DateTime.tryParse(_answers[q.id] ?? '') ?? DateTime(1995, 8, 15);
        return OutlinedButton.icon(
          onPressed: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: currentDate,
              firstDate: DateTime(1920),
              lastDate: DateTime(2050),
            );
            if (picked != null) {
              setState(() {
                _answers[q.id] = DateFormat('yyyy-MM-dd').format(picked);
              });
            }
          },
          icon: const Icon(Icons.calendar_today),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              DateFormat('dd MMM yyyy').format(currentDate),
              style: const TextStyle(fontSize: 18),
            ),
          ),
        );

      case QuestionType.time:
        final parts = (_answers[q.id] ?? '10:30').split(':');
        final currentTime = TimeOfDay(
          hour: int.tryParse(parts.first) ?? 10,
          minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 30) : 30,
        );
        return OutlinedButton.icon(
          onPressed: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: currentTime,
            );
            if (picked != null) {
              setState(() {
                _answers[q.id] =
                    '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
              });
            }
          },
          icon: const Icon(Icons.access_time),
          label: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Text(
              currentTime.format(context),
              style: const TextStyle(fontSize: 18),
            ),
          ),
        );

      case QuestionType.imageUpload:
        final path = _photoPaths[q.id];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (path != null && path.isNotEmpty) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: kIsWeb
                    ? Container(
                        height: 140,
                        color: Colors.green.shade50,
                        alignment: Alignment.center,
                        child: Text(AppStrings.t(lang, 'photo_captured')),
                      )
                    : Image.file(
                        File(path),
                        height: 200,
                        fit: BoxFit.cover,
                      ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _pickPhoto(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: Text(AppStrings.t(lang, 'capture_camera')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickPhoto(ImageSource.gallery),
                    icon: const Icon(Icons.photo_library),
                    label: Text(AppStrings.t(lang, 'pick_gallery')),
                  ),
                ),
              ],
            ),
          ],
        );
    }
  }
}
