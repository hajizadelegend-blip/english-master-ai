import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/learning_rules.dart';
import '../services/learning_progress_store.dart';
import 'day_one_lesson_screen.dart';

/// A first connected level-exam flow. Its questions come from Day 28 review
/// content, which is only reachable after the learner passes all 28 daily tests.
class LevelFinalExamScreen extends StatefulWidget {
  const LevelFinalExamScreen({
    super.key,
    required this.userKey,
    this.onCompleted,
    this.useCloudExam = false,
    this.functions,
  });

  final String userKey;
  final ValueChanged<int>? onCompleted;
  final bool useCloudExam;
  final FirebaseFunctions? functions;

  @override
  State<LevelFinalExamScreen> createState() => _LevelFinalExamScreenState();
}

class _LevelFinalExamScreenState extends State<LevelFinalExamScreen> {
  final Map<int, int> _answers = {};
  final TextEditingController _paragraph = TextEditingController();
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  late List<DailyLessonQuestion> _questions;
  List<String> _questionIds = <String>[];

  @override
  void initState() {
    super.initState();
    // Select one assessed item per non-writing skill from different parts
    // of the 28-day curriculum. The exam gate guarantees every selected
    // lesson was completed and its daily test was passed.
    const sourceDays = <String, int>{
      'Grammar': 6,
      'Vocabulary': 10,
      'Listening': 14,
      'Reading': 18,
      'Speaking': 22,
    };
    _questions = sourceDays.entries.map((entry) {
      final dayQuestions = DayOneLessonScreen.dailyQuestionsForDay(entry.value);
      return dayQuestions.firstWhere((question) => question.category == entry.key);
    }).toList();
    _checkEligibility();
  }

  @override
  void dispose() {
    _paragraph.dispose();
    super.dispose();
  }

  Future<void> _checkEligibility() async {
    try {
      if (widget.useCloudExam) {
        final client = widget.functions ?? FirebaseFunctions.instance;
        final progressResponse = await client.httpsCallable('getMyProgress').call();
        final progress = progressResponse.data;
        final days = progress is Map ? progress['days'] : null;
        final completed = days is Map
            ? List<int>.generate(28, (index) => index + 1).where((day) {
                final value = days['day-$day'];
                return value is Map && value['passed'] == true;
              }).length
            : 0;
        if (completed != 28) {
          throw StateError('Complete all 28 daily tests before taking the level exam.');
        }
        final examResponse = await client.httpsCallable('getFinalExam').call();
        final payload = examResponse.data;
        if (payload is! Map || payload['questions'] is! List) {
          throw const FormatException('Invalid final exam response.');
        }
        final questions = <DailyLessonQuestion>[];
        final ids = <String>{};
        final categories = <String>{};
        const expectedPoints = <String, int>{
          'Grammar': 15,
          'Vocabulary': 15,
          'Listening': 15,
          'Reading': 15,
          'Speaking': 20,
        };
        for (final item in payload['questions'] as List) {
          if (item is! Map || item['id'] is! String ||
              item['category'] is! String || item['prompt'] is! String ||
              item['options'] is! List || item['points'] is! int) {
            throw const FormatException('Invalid final exam question.');
          }
          final id = item['id'] as String;
          final category = item['category'] as String;
          final rawOptions = item['options'] as List;
          if (id.trim().isEmpty || !ids.add(id) ||
              !categories.add(category) || rawOptions.length != 3 ||
              rawOptions.any((option) => option is! String || option.trim().isEmpty) ||
              item['prompt'].toString().trim().isEmpty ||
              expectedPoints[category] != item['points']) {
            throw const FormatException('Final exam question content is invalid.');
          }
          final options = rawOptions.cast<String>();
          questions.add(DailyLessonQuestion(
            category: category,
            prompt: item['prompt'] as String,
            options: options,
            correctIndex: -1,
            points: item['points'] as int,
          ));
        }
        if (questions.length != 5 || categories.length != expectedPoints.length) {
          throw const FormatException('Expected five unique skill questions.');
        }
        if (!mounted) return;
        setState(() {
          _questions = questions;
          _questionIds = ids;
          _loading = false;
        });
        return;
      }
      final store = await LearningProgressStore.open(userKey: widget.userKey);
      if (!mounted) return;
      if (store.completedDays != 28) {
        setState(() {
          _error = 'Complete and pass all 28 daily tests before taking the level exam.';
          _loading = false;
        });
      } else if (store.finalExamPassed) {
        setState(() {
          _error = 'You have already passed this level exam with ${store.finalExamScore}/100.';
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not verify your eligibility or load the level exam.';
        _loading = false;
      });
    }
  }

  int get _paragraphLines => _paragraph.text
      .split(RegExp(r'\r?\n'))
      .where((line) => line.trim().isNotEmpty)
      .length;

  Future<void> _submit() async {
    if (_answers.length != _questions.length || _submitting) return;
    setState(() => _submitting = true);
    var score = 0;
    late final bool passed;
    if (widget.useCloudExam) {
      try {
        final answers = <String, int>{};
        for (var i = 0; i < _questions.length; i++) {
          answers[_questionIds[i]] = _answers[i]!;
        }
        final response = await (widget.functions ?? FirebaseFunctions.instance)
            .httpsCallable('submitFinalExam')
            .call({'answers': answers, 'paragraph': _paragraph.text});
        final payload = response.data;
        if (payload is! Map || payload['score'] is! int || payload['passed'] is! bool) {
          throw const FormatException('Invalid final exam grading response.');
        }
        score = payload['score'] as int;
        passed = payload['passed'] as bool;
      } catch (_) {
        if (mounted) {
          setState(() {
            _submitting = false;
            _error = 'The server could not grade the level exam. Please try again.';
          });
        }
        return;
      }
    } else {
      final objectiveScores = <LearningSkill, int>{
        LearningSkill.grammar: 0,
        LearningSkill.vocabulary: 0,
        LearningSkill.listening: 0,
        LearningSkill.reading: 0,
        LearningSkill.speaking: 0,
      };
      for (var i = 0; i < _questions.length; i++) {
        if (_answers[i] == _questions[i].correctIndex) {
          final skill = switch (_questions[i].category) {
            'Grammar' => LearningSkill.grammar,
            'Vocabulary' => LearningSkill.vocabulary,
            'Listening' => LearningSkill.listening,
            'Reading' => LearningSkill.reading,
            'Speaking' => LearningSkill.speaking,
            _ => throw StateError('Unexpected final exam category.'),
          };
          objectiveScores[skill] = _questions[i].points;
        }
      }
      final store = await LearningProgressStore.open(userKey: widget.userKey);
      score = LevelExamScoring.calculate(
        objectiveScores: objectiveScores,
        paragraphLines: _paragraphLines,
      );
      passed = await store.saveFinalExamScore(score);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(passed ? 'Level completed!' : 'Repeat this level'),
        content: Text(passed
            ? 'Your score is $score/100. You passed the level exam. The next-level curriculum still needs to be added before it can be unlocked.'
            : 'Your score is $score/100. You need at least 60/100. Review this level and take the exam again.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    widget.onCompleted?.call(score);
    Navigator.of(context).pop(score);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Level exam')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(_error!, textAlign: TextAlign.center),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('28-day level exam')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'This exam samples Grammar, Vocabulary, Listening, Reading and Speaking from lessons across the 28-day course. All 28 daily tests must be passed first. You need 60/100 to pass.',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          const Text(
            'Listening and speaking are currently text-based checks. The paragraph receives its 20 points when it contains at least seven non-empty lines; AI writing-quality scoring is not connected yet.',
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _questions.length; i++) _questionCard(i),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Writing • 20 points',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text('Write a paragraph about your English-learning journey in at least seven lines.'),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _paragraph,
                    minLines: 7,
                    maxLines: 12,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      hintText: 'Write your seven-line paragraph here…',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('Non-empty lines: $_paragraphLines / 7'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _answers.length == _questions.length && !_submitting
                ? _submit
                : null,
            child: Text(_submitting ? 'Saving…' : 'Submit level exam'),
          ),
        ],
      ),
    );
  }

  Widget _questionCard(int index) {
    final question = _questions[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${question.category} • ${question.points} points',
              style: const TextStyle(
                color: Colors.blue,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text('${index + 1}. ${question.prompt}'),
            for (var option = 0; option < question.options.length; option++)
              RadioListTile<int>(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: option,
                groupValue: _answers[index],
                title: Text(question.options[option]),
                onChanged: (value) => setState(() => _answers[index] = value!),
              ),
          ],
        ),
      ),
    );
  }
}
