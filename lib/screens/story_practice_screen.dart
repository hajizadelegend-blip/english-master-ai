import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/gamification_store.dart';

/// Original, beginner-friendly branching English story.
class StoryPracticeScreen extends StatefulWidget {
  const StoryPracticeScreen({super.key, required this.userKey});
  final String userKey;

  @override
  State<StoryPracticeScreen> createState() => _StoryPracticeScreenState();
}

class _StoryPracticeScreenState extends State<StoryPracticeScreen> {
  static const _scenes = <_StoryScene>[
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

  int _scene = 0;
  int? _selected;
  bool _checked = false;
  bool _finished = false;
  bool _saving = false;
  int _score = 0;
  String? _message;

  Future<void> _checkAnswer() async {
    if (_selected == null || _checked) return;
    final correct = _selected == _scenes[_scene].correct;
    setState(() {
      _checked = true;
      if (correct) _score++;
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
      });
      return;
    }
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'english_master_story_bookshop_completed_${widget.userKey}';
      final firstCompletion = !(prefs.getBool(key) ?? false);
      if (firstCompletion) {
        final game = await GamificationStore.open(userKey: widget.userKey);
        await game.awardGems(5);
        await prefs.setBool(key, true);
      }
      if (!mounted) return;
      setState(() {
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
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text('🦁', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 12),
                    const Text('Story completed!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900, color: brown)),
                    const SizedBox(height: 8),
                    Text('You answered $_score of ${_scenes.length} questions correctly.', style: const TextStyle(color: brown)),
                    const SizedBox(height: 8),
                    const Text('Your first completion earns 5 gems.', style: TextStyle(color: brown)),
                    const SizedBox(height: 20),
                    FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Back to learning')),
                  ]),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(children: [
                    Expanded(child: Text('BOOKSHOP · SCENE ${_scene + 1}/${_scenes.length}', style: const TextStyle(color: brown, fontWeight: FontWeight.w800, letterSpacing: .7))),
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
                      const Text('📚  A visit to the bookshop', style: TextStyle(color: brown, fontSize: 18, fontWeight: FontWeight.w900)),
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
