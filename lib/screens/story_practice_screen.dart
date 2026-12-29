import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/gamification_store.dart';
import '../services/firebase_story_repository.dart';

/// Original, beginner-friendly branching English story.
class StoryPracticeScreen extends StatefulWidget {
  const StoryPracticeScreen({super.key, required this.userKey, this.useCloudRewards = false});
  final String userKey;
  final bool useCloudRewards;

  @override
  State<StoryPracticeScreen> createState() => _StoryPracticeScreenState();
}

class _StoryPracticeScreenState extends State<StoryPracticeScreen> {
  static const _bookshopScenes = <_StoryScene>[
    _StoryScene(
      speaker: 'Sara',
      line: 'Good morning! Welcome to the little bookshop. How can I help you?',
      translation: 'صبح بخیر! به کتاب‌فروشی کوچک ما خوش آمدید. چطور می‌توانم کمک کنم؟',
      question: 'What is the best reply if you want to buy a book?',
      choices: ['I would like a book, please.', 'I am from Herat.', 'See you yesterday.'],
      correct: 0,
      explanation: '“I would like…” is a polite way to ask for something.',
    ),
    _StoryScene(
      speaker: 'Shop assistant',
      line: 'Of course. Are you looking for a storybook or a dictionary?',
      translation: 'حتماً. دنبال کتاب داستان هستید یا فرهنگ لغت؟',
      question: 'Which answer asks for a dictionary?',
      choices: ['A storybook, please.', 'A dictionary, please.', 'I am twelve o’clock.'],
      correct: 1,
      explanation: 'Use “A dictionary, please” to choose the dictionary.',
    ),
    _StoryScene(
      speaker: 'Sara',
      line: 'Here you are. The dictionary is five dollars.',
      translation: 'بفرمایید. قیمت فرهنگ لغت پنج دلار است.',
      question: 'How much is the dictionary?',
      choices: ['It is five dollars.', 'It is very hungry.', 'It is next Monday.'],
      correct: 0,
      explanation: '“How much” asks about a price. It costs five dollars.',
    ),
  ];

  static const _cafeScenes = <_StoryScene>[
    _StoryScene(
      speaker: 'Waiter',
      line: 'Hello! Welcome to Sunny Café. What would you like to drink?',
      translation: 'سلام! به کافهٔ آفتاب خوش آمدید. چه نوشیدنی میل دارید؟',
      question: 'How do you politely order tea?',
      choices: ['Tea, please.', 'I tea yesterday.', 'Where is your school?'],
      correct: 0,
      explanation: 'A short “Tea, please” is polite and natural when ordering.',
    ),
    _StoryScene(
      speaker: 'Waiter',
      line: 'Would you like milk or sugar with your tea?',
      translation: 'چای‌تان را با شیر میل دارید یا شکر؟',
      question: 'How can you ask for sugar?',
      choices: ['No, I am sugar.', 'Sugar, please.', 'I have a blue.'],
      correct: 1,
      explanation: '“Sugar, please” clearly tells the waiter what you want.',
    ),
    _StoryScene(
      speaker: 'Waiter',
      line: 'Certainly. Your tea is ready. Would you like anything else?',
      translation: 'حتماً. چای شما آماده است. چیز دیگری میل دارید؟',
      question: 'Which reply politely says you need nothing else?',
      choices: ['Nothing else, thank you.', 'I am nothing yesterday.', 'Give me Monday.'],
      correct: 0,
      explanation: '“Nothing else, thank you” is a polite way to finish your order.',
    ),
  ];

  static const _airportScenes = <_StoryScene>[
    _StoryScene(
      speaker: 'Airport agent',
      line: 'Good afternoon. May I see your passport and ticket, please?',
      translation: 'بعدازظهر بخیر. ممکن است پاسپورت و تکت شما را ببینم؟',
      question: 'What should you say when you hand over your passport?',
      choices: ['Here you are.', 'I am a passport.', 'Yesterday is blue.'],
      correct: 0,
      explanation: '“Here you are” is a natural phrase when giving someone an item.',
    ),
    _StoryScene(
      speaker: 'Airport agent',
      line: 'Thank you. Are you checking in any bags today?',
      translation: 'تشکر. امروز باری برای تحویل‌دادن دارید؟',
      question: 'Which answer says you have one bag?',
      choices: ['I have one bag.', 'I one bag yesterday.', 'The bag is hungry.'],
      correct: 0,
      explanation: 'Use “I have…” to tell the agent what you have.',
    ),
    _StoryScene(
      speaker: 'Airport agent',
      line: 'Your gate is number twelve. Have a pleasant flight!',
      translation: 'دروازهٔ پرواز شما شمارهٔ دوازده است. پرواز خوبی داشته باشید!',
      question: 'How can you politely respond?',
      choices: ['Thank you very much.', 'I am gate twelve.', 'Good night yesterday.'],
      correct: 0,
      explanation: '“Thank you very much” is a polite response.',
    ),
  ];

  List<_StoryScene> get _scenes => switch (_storyIndex) {
    0 => _bookshopScenes,
    1 => _cafeScenes,
    _ => _airportScenes,
  };
  String get _storyId => const ['bookshop', 'cafe', 'airport'][_storyIndex];
  String get _storyLabel => const ['BOOKSHOP', 'CAFE', 'AIRPORT'][_storyIndex];
  String get _storyTitle => const ['A visit to the bookshop', 'A morning at Sunny Café', 'At the airport'][_storyIndex];

  final _replyController = TextEditingController();
  String? _replyFeedback;

  int _storyIndex = 0;
  int _scene = 0;
  int? _selected;
  bool _checked = false;
  bool _finished = false;
  bool _saving = false;
  int _score = 0;
  final List<int> _answers = <int>[];
  bool _rewardEarned = false;
  String? _message;

  void _checkTypedReply() {
    final typed = _replyController.text.toLowerCase().replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
    final expected = _scenes[_scene].choices[_scenes[_scene].correct]
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 2)
        .toSet();
    final words = typed.split(RegExp(r'\s+')).toSet();
    final matches = typed.isNotEmpty && expected.every(words.contains);
    setState(() {
      _replyFeedback = matches
          ? 'Nice work! You used the key words. Your sentence: "${_replyController.text.trim()}"'
          : 'Keep practising. A useful example is: ${_scenes[_scene].choices[_scenes[_scene].correct]}';
    });
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _checkAnswer() async {
    if (_selected == null || _checked) return;
    final correct = _selected == _scenes[_scene].correct;
    setState(() {
      _checked = true;
      if (correct) _score++;
      _answers.add(_selected!);
      _message = correct ? 'Correct! ${_scenes[_scene].explanation}' : 'Not quite. ${_scenes[_scene].explanation}';
    });
  }

  Future<void> _next() async {
    if (!_checked) return;
    if (_scene < _scenes.length - 1) {
      setState(() {
        _scene++;
        _selected = null;
        _checked = false;
        _message = null;
        _replyController.clear();
        _replyFeedback = null;
      });
      return;
    }
    setState(() => _saving = true);
    try {
      if (widget.useCloudRewards) {
        final result = await FirebaseStoryRepository.open().complete(storyId: _storyId, answers: List<int>.unmodifiable(_answers));
        if (!mounted) return;
        setState(() {
          _score = result.score;
          _rewardEarned = result.rewarded;
          _message = result.passed
              ? (result.rewarded ? 'You earned 5 gems!' : 'Story completed. Your first-completion reward was already claimed.')
              : 'Keep practising: answer at least two questions correctly to complete this story.';
          _finished = true;
          _saving = false;
        });
        return;
      }
      final passed = _score >= 2;
      final prefs = await SharedPreferences.getInstance();
      final key = 'english_master_story_${_storyId}_completed_${widget.userKey}';
      final firstCompletion = passed && !(prefs.getBool(key) ?? false);
      if (firstCompletion) {
        final game = await GamificationStore.open(userKey: widget.userKey);
        await game.awardGems(5);
        await prefs.setBool(key, true);
      }
      if (!mounted) return;
      setState(() {
        _rewardEarned = firstCompletion;
        _message = passed
            ? (firstCompletion ? 'You earned 5 gems!' : 'Story completed. Your first-completion reward was already claimed.')
            : 'Keep practising: answer at least two questions correctly to complete this story.';
        _finished = true;
        _saving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save your story reward. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFC88918);
    const brown = Color(0xFF49351F);
    final scene = _scenes[_scene];
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      appBar: AppBar(
        title: const Text('Story time'),
        backgroundColor: const Color(0xFFFFF8E8),
        foregroundColor: brown,
      ),
      body: SafeArea(
        child: _finished
            ? Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('🦁', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 12),
                    const Text('Story completed!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: brown)),
                    const SizedBox(height: 8),
                    Text('You answered $_score of ${_scenes.length} questions correctly.', style: const TextStyle(color: brown)),
                    const SizedBox(height: 8),
                    Text(_message ?? (widget.useCloudRewards ? (_rewardEarned ? 'You earned 5 gems!' : 'First-completion reward already claimed.') : 'Your first completion earns 5 gems.'), style: const TextStyle(color: brown)),
                    const SizedBox(height: 20),
                    if (_storyIndex < 2) ...[
                      FilledButton.icon(
                        key: ValueKey('story-next-$_storyIndex'),
                        onPressed: () => setState(() {
                          _storyIndex++;
                          _scene = 0;
                          _selected = null;
                          _checked = false;
                          _finished = false;
                          _score = 0;
                          _answers.clear();
                          _rewardEarned = false;
                          _message = null;
                          _replyController.clear();
                          _replyFeedback = null;
                        }),
                        icon: Icon(_storyIndex == 0 ? Icons.local_cafe_rounded : Icons.flight_takeoff_rounded),
                        label: Text(_storyIndex == 0 ? 'Try the café story' : 'Try the airport story'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Back to learning')),
                  ]),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(children: [
                    Expanded(child: Text('$_storyLabel · SCENE ${_scene + 1}/${_scenes.length}', style: const TextStyle(color: brown, fontWeight: FontWeight.w800, letterSpacing: .7))),
                    Text('$_score correct', style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
                  ]),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(value: (_scene + (_checked ? 1 : 0)) / _scenes.length, minHeight: 9, color: gold, backgroundColor: const Color(0xFFEADFCB)),
                  ),
                  const SizedBox(height: 22),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: gold.withValues(alpha: .22))),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text((const ['📚  ', '☕  ', '✈️  '][_storyIndex]) + _storyTitle, style: const TextStyle(color: brown, fontSize: 18, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 18),
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const CircleAvatar(backgroundColor: Color(0xFFFFE8B0), child: Text('🧑‍🏫')),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(scene.speaker, style: const TextStyle(color: gold, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 5),
                          Text(scene.line, style: const TextStyle(color: brown, fontSize: 17, height: 1.4)),
                          const SizedBox(height: 8),
                          Text(scene.translation, style: const TextStyle(color: Color(0xFF8B765B), fontSize: 13)),
                        ])),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF0CE),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: gold.withValues(alpha: .35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('✍️  Your turn: write your reply', style: TextStyle(color: brown, fontWeight: FontWeight.w900, fontSize: 16)),
                        const SizedBox(height: 6),
                        const Text('Try writing your own English sentence before choosing an answer.', style: TextStyle(color: brown)),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _replyController,
                          onChanged: (_) => setState(() {}),
                          textCapitalization: TextCapitalization.sentences,
                          enabled: _replyFeedback == null,
                          decoration: InputDecoration(
                            hintText: 'Type your reply in English…',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _replyController.text.trim().isEmpty || _replyFeedback != null ? null : _checkTypedReply,
                            icon: const Icon(Icons.spellcheck_rounded),
                            label: const Text('Check my sentence'),
                          ),
                        ),
                        if (_replyFeedback != null)
                          Text(_replyFeedback!, style: const TextStyle(color: brown, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(scene.question, style: const TextStyle(color: brown, fontSize: 18, fontWeight: FontWeight.w900)),
                  const SizedBox(height: 12),
                  for (var i = 0; i < scene.choices.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Material(
                        color: _checked && i == scene.correct
                            ? const Color(0xFFE5F3DD)
                            : _selected == i ? const Color(0xFFFFE8B0) : Colors.white,
                        borderRadius: BorderRadius.circular(15),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(15),
                          onTap: _checked ? null : () => setState(() => _selected = i),
                          child: Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(15), border: Border.all(color: _selected == i ? gold : const Color(0xFFEADFCB))),
                            child: Row(children: [
                              Expanded(child: Text(scene.choices[i], style: const TextStyle(color: brown, fontWeight: FontWeight.w700))),
                              if (_checked && i == scene.correct) const Icon(Icons.check_circle, color: Colors.green),
                              if (_checked && i == _selected && i != scene.correct) const Icon(Icons.cancel, color: Colors.red),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  if (_message != null) ...[
                    const SizedBox(height: 4),
                    Text(_message!, style: TextStyle(color: _selected == scene.correct ? Colors.green.shade800 : Colors.red.shade800, fontWeight: FontWeight.w700)),
                  ],
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _saving ? null : (_checked ? _next : (_selected == null ? null : _checkAnswer)),
                    child: Text(_saving ? 'Saving…' : _checked ? (_scene == _scenes.length - 1 ? 'Finish story' : 'Continue') : 'Check answer'),
                  ),
                ],
              ),
      ),
    );
  }
}

class _StoryScene {
  const _StoryScene({
    required this.speaker, required this.line, required this.translation,
    required this.question, required this.choices, required this.correct,
    required this.explanation,
  });
  final String speaker;
  final String line;
  final String translation;
  final String question;
  final List<String> choices;
  final int correct;
  final String explanation;
}
