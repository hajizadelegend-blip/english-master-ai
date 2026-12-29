import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';

import '../models/learning_rules.dart';
import 'day_one_lesson_screen.dart';
import '../services/learning_progress_store.dart';
import '../services/gamification_store.dart';
import '../services/public_assessment_payload.dart';

class DailyTestScreen extends StatefulWidget {
  const DailyTestScreen({super.key, required this.userKey, this.day = 1, this.useCloudAssessment = false, this.functions});
  final String userKey;
  final int day;
  /// Opt in only after Firebase is configured and the callable functions are deployed.
  final bool useCloudAssessment;
  final FirebaseFunctions? functions;

  @override
  State<DailyTestScreen> createState() => _DailyTestScreenState();
}

class _DailyTestScreenState extends State<DailyTestScreen> {
  static const _dayOneQuestions = <_DailyQuestion>[
    _DailyQuestion('Grammar', 'Choose the correct sentence.', ['She are happy.', 'She is happy.', 'She am happy.'], 1, 15, LearningSkill.grammar),
    _DailyQuestion('Vocabulary', 'What does “thank you” express?', ['Gratitude', 'Anger', 'Goodbye'], 0, 15, LearningSkill.vocabulary),
    _DailyQuestion('Listening', 'Text-based listening check: “Sara is from Herat.” Where is Sara from?', ['Kabul', 'Herat', 'London'], 1, 15, LearningSkill.listening),
    _DailyQuestion('Reading', 'Read: “Omar is a student.” What is Omar?', ['A teacher', 'A student', 'A doctor'], 1, 15, LearningSkill.reading),
    _DailyQuestion('Speaking', 'Which is the best greeting when meeting someone?', ['Good morning!', 'I am sorry.', 'Thank you.'], 0, 20, LearningSkill.speaking),
    _DailyQuestion('Writing', 'Choose a correct self-introduction.', ['My name are Ali.', 'I name Ali.', 'My name is Ali.'], 2, 20, LearningSkill.writing),
  ];

  static const _dayTwoQuestions = <_DailyQuestion>[
    _DailyQuestion('Grammar', 'Choose the correct sentence.', ['This are my pen.', 'This is my pen.', 'These is my pen.'], 1, 15, LearningSkill.grammar),
    _DailyQuestion('Vocabulary', 'What does “brother” mean?', ['خواهر', 'مادر', 'برادر'], 2, 15, LearningSkill.vocabulary),
    _DailyQuestion('Listening', 'Text-based check: “Mina has two sisters.” How many sisters?', ['One', 'Two', 'Three'], 1, 15, LearningSkill.listening),
    _DailyQuestion('Reading', 'Read: “Laila lives with her parents.” Who does she live with?', ['Her parents', 'Her friends', 'Her teacher'], 0, 15, LearningSkill.reading),
    _DailyQuestion('Speaking', 'Choose a clear sentence about a friend.', ['This is my friend.', 'Friend my this.', 'This my friend is?'], 0, 20, LearningSkill.speaking),
    _DailyQuestion('Writing', 'Choose the correct sentence.', ['I has a sister.', 'I have a sister.', 'I having sister.'], 1, 20, LearningSkill.writing),
  ];

  static const _dayThreeQuestions = <_DailyQuestion>[
    _DailyQuestion('Grammar', 'Choose the correct sentence.', ['There is two rooms.', 'There are two rooms.', 'There are a room.'], 1, 15, LearningSkill.grammar),
    _DailyQuestion('Vocabulary', 'What does “bedroom” mean?', ['اتاق خواب', 'آشپزخانه', 'باغچه'], 0, 15, LearningSkill.vocabulary),
    _DailyQuestion('Listening', 'Text-based check: “The table is in the kitchen.” Where is the table?', ['Bedroom', 'Garden', 'Kitchen'], 2, 15, LearningSkill.listening),
    _DailyQuestion('Reading', 'Read: “There are two bedrooms.” How many bedrooms?', ['One', 'Two', 'Three'], 1, 15, LearningSkill.reading),
    _DailyQuestion('Speaking', 'Choose the correct phrase for three chairs.', ['There are three chairs.', 'There is three chairs.', 'There are a chair.'], 0, 20, LearningSkill.speaking),
    _DailyQuestion('Writing', 'Choose a correct room description.', ['There is a bed in my room.', 'There are a bed in my room.', 'There is bed my room.'], 0, 20, LearningSkill.writing),
  ];

  static const _dayFourQuestions = <_DailyQuestion>[
    _DailyQuestion('Grammar', 'Choose the correct sentence.', ['He study every day.', 'He studies every day.', 'He studying every day.'], 1, 15, LearningSkill.grammar),
    _DailyQuestion('Vocabulary', 'What does “wake up” mean?', ['خوابیدن', 'بیدار شدن', 'صبحانه خوردن'], 1, 15, LearningSkill.vocabulary),
    _DailyQuestion('Listening', 'Text-based check: “Mina studies English in the evening.” When does she study?', ['In the morning', 'At noon', 'In the evening'], 2, 15, LearningSkill.listening),
    _DailyQuestion('Reading', 'Read: “Omid walks to school.” How does he go?', ['By bus', 'By car', 'On foot'], 2, 15, LearningSkill.reading),
    _DailyQuestion('Speaking', 'Choose the correct routine sentence.', ['She studies at night.', 'She study at night.', 'She studying at night.'], 0, 20, LearningSkill.speaking),
    _DailyQuestion('Writing', 'Choose a correct sentence.', ['I studies English.', 'I study English every day.', 'I studying English.'], 1, 20, LearningSkill.writing),
  ];

  static const _dayFiveQuestions = <_DailyQuestion>[
    _DailyQuestion('Grammar', 'Choose the correct phrase.', ['an rice', 'some rice', 'a rice'], 1, 15, LearningSkill.grammar),
    _DailyQuestion('Vocabulary', 'What does “water” mean?', ['چای', 'نان', 'آب'], 2, 15, LearningSkill.vocabulary),
    _DailyQuestion('Listening', 'Text-based check: “Can I have a cup of tea?” What does the customer order?', ['Tea', 'Coffee', 'Juice'], 0, 15, LearningSkill.listening),
    _DailyQuestion('Reading', 'Menu: “rice, soup, tea, water”. Which drink is listed?', ['Milkshake', 'Tea', 'Soda'], 1, 15, LearningSkill.reading),
    _DailyQuestion('Speaking', 'Choose the correct sentence.', ['I likes tea.', 'I like tea.', 'I liking tea.'], 1, 20, LearningSkill.speaking),
    _DailyQuestion('Writing', 'Choose a polite request.', ['Can I have some water, please?', 'Give water now.', 'I water have.'], 0, 20, LearningSkill.writing),
  ];

  List<_DailyQuestion> get _questions {
    if (_cloudQuestions != null) return _cloudQuestions!;
    List<_DailyQuestion> base;
    if (widget.day == 1) {
      base = _dayOneQuestions;
    } else if (widget.day == 2) {
      base = _dayTwoQuestions;
    } else if (widget.day == 3) {
      base = _dayThreeQuestions;
    } else if (widget.day == 4) {
      base = _dayFourQuestions;
    } else if (widget.day == 5) {
      base = _dayFiveQuestions;
    } else {
      base = DayOneLessonScreen.dailyQuestionsForDay(widget.day).map((q) {
      final skill = switch (q.category) {
        'Grammar' => LearningSkill.grammar,
        'Vocabulary' => LearningSkill.vocabulary,
        'Listening' => LearningSkill.listening,
        'Reading' => LearningSkill.reading,
        'Speaking' => LearningSkill.speaking,
        _ => LearningSkill.writing,
      };
      return _DailyQuestion(q.category, q.prompt, q.options, q.correctIndex, q.points, skill);
      }).toList();
    }
    if (!_remediationMode) return base;
    // A second attempt presents the same learning objective with options in a
    // different order, so the learner must recall the answer rather than
    // memorise its previous position.
    return base.map((question) {
      final options = question.options;
      final shifted = <String>[...options.skip(1), options.first];
      final correctIndex = (question.correctIndex - 1 + options.length) % options.length;
      return _DailyQuestion(
        question.category,
        'Practice again: ${question.prompt}',
        shifted,
        correctIndex,
        question.points,
        question.skill,
      );
    }).toList();
  }

  final Map<int, int> _answers = {};
  final ScrollController _scrollController = ScrollController();
  List<_DailyQuestion>? _cloudQuestions;
  bool _loading = true;
  bool _submitting = false;
  bool _remediationMode = false;
  List<String> _missedSkills = <String>[];
  String? _error;

  @override
  void initState() {
    super.initState();
    _checkEligibility();
  }

  Future<void> _checkEligibility() async {
    try {
      if (widget.useCloudAssessment) {
        final client = widget.functions ?? FirebaseFunctions.instance;
        final response = await client.httpsCallable('getDailyAssessment').call({'day': widget.day});
        final questions = parsePublicAssessmentQuestions(
          response.data,
          expectedCount: 6,
          expectedPoints: const {
            'Grammar': 15,
            'Vocabulary': 15,
            'Listening': 15,
            'Reading': 15,
            'Speaking': 20,
            'Writing': 20,
          },
        ).map((item) {
          final skill = switch (item.category) {
            'Grammar' => LearningSkill.grammar,
            'Vocabulary' => LearningSkill.vocabulary,
            'Listening' => LearningSkill.listening,
            'Reading' => LearningSkill.reading,
            'Speaking' => LearningSkill.speaking,
            'Writing' => LearningSkill.writing,
            _ => throw const FormatException('Unknown question category.'),
          };
          return _DailyQuestion(item.category, item.prompt, item.options,
              -1, item.points, skill, id: item.id);
        }).toList();
        setState(() { _cloudQuestions = questions; _loading = false; });
      } else {
        final store = await LearningProgressStore.open(userKey: widget.userKey);
        if (store.completedActivities(widget.day).length != LearningProgressStore.dailyActivities.length) {
          setState(() { _error = 'Complete all six daily lessons before taking this test.'; _loading = false; });
        } else {
          setState(() => _loading = false);
        }
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load your learning progress.';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_answers.length != _questions.length || _submitting) return;
    setState(() => _submitting = true);
    var score = 0;
    final missedSkills = <String>[];
    final reviewNotes = <String>[];
    late final bool passed;
    var cloudRewardGranted = false;
    if (widget.useCloudAssessment) {
      try {
        final answers = <String, int>{};
        for (var i = 0; i < _questions.length; i++) {
          answers[_questions[i].id!] = _answers[i]!;
        }
        final response = await (widget.functions ?? FirebaseFunctions.instance)
            .httpsCallable('submitDailyTest')
            .call({'day': widget.day, 'answers': answers});
        final payload = response.data;
        if (payload is! Map || payload['score'] is! int || payload['passed'] is! bool) {
          throw const FormatException('Invalid grading response.');
        }
        score = payload['score'] as int;
        passed = payload['passed'] as bool;
        cloudRewardGranted = payload['rewardGranted'] == true;
      } catch (_) {
        if (mounted) setState(() { _submitting = false; _error = 'The server could not grade this test. Please try again.'; });
        return;
      }
    } else {
      final store = await LearningProgressStore.open(userKey: widget.userKey);
      for (var i = 0; i < _questions.length; i++) {
        if (_answers[i] == _questions[i].correctIndex) {
          score += _questions[i].points;
        } else {
          missedSkills.add(_questions[i].category);
          final missed = _questions[i];
          reviewNotes.add('• ${missed.category}: ${missed.prompt} Correct answer: ${missed.options[missed.correctIndex]}.');
          await store.recordMistake(missed.skill);
        }
      }
      passed = await store.saveDailyTestScore(widget.day, score);
    }
    if (passed && !widget.useCloudAssessment) {
      final game = await GamificationStore.open(userKey: widget.userKey);
      await game.awardDailyPass(day: widget.day);
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Text(passed ? 'Daily test passed!' : 'Keep practising'),
        content: Text(passed
            ? (widget.useCloudAssessment
                ? 'Your server-verified score is $score/100. You passed and the next day is unlocked. ${cloudRewardGranted ? 'You earned 50 XP and 5 gems!' : 'Your first-pass reward was already claimed.'}'
                : 'Your score is $score/100. You passed and the next day is unlocked.')
            : widget.useCloudAssessment ? 'Your server-verified score is $score/100. You need at least 70/100. Review the lessons and try again. The next day remains locked.' : 'Your score is $score/100. You need at least 70/100. Review these areas: ${missedSkills.toSet().join(', ')}.\n\nAnswer review:\n${reviewNotes.join('\n')}\n\nRead the matching lesson again, practise making your own example, then retake the test. The next day remains locked.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Continue'))],
      ),
    );
    if (!mounted) return;
    if (passed) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _remediationMode = !widget.useCloudAssessment;
        _missedSkills = missedSkills.toSet().toList();
        _answers.clear();
        _submitting = false;
      });
      // The failed attempt ends near the submit button. Return to the top so
      // the remediation guidance is immediately visible on the next attempt.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(appBar: AppBar(title: const Text('Daily test')), body: Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center))));
    return Scaffold(
      appBar: AppBar(title: Text('Day ${widget.day} test')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(20),
            children: [
        Text(_remediationMode
            ? 'Review and retry: focus on ${_missedSkills.join(', ')}. The answer choices have been rearranged; review those lessons, then answer all six questions again. You need 70/100 to unlock the next day.'
            : 'Answer all six questions. You need 70/100 to unlock the next day.', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        const Text('Listening and speaking questions are currently text-based checks; audio and voice scoring are not connected yet.', style: TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 18),
        for (var i = 0; i < _questions.length; i++) _questionCard(i),
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: _answers.length == _questions.length && !_submitting ? _submit : null,
            icon: const Icon(Icons.fact_check_outlined),
            label: Text(_submitting ? 'Saving…' : 'Submit daily test'),
          ),
        ),
          ]),
        ),
      ),
    );
  }

  Widget _questionCard(int index) {
    final question = _questions[index];
    return Card(
      margin: const EdgeInsets.only(bottom: 13),
      child: Padding(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${question.category} • ${question.points} points', style: const TextStyle(color: const Color(0xFF153A6B), fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Text('${index + 1}. ${question.prompt}', style: const TextStyle(fontWeight: FontWeight.w600)),
        for (var option = 0; option < question.options.length; option++)
          RadioListTile<int>(
            contentPadding: EdgeInsets.zero, dense: true, value: option,
            groupValue: _answers[index],
            title: Text(question.options[option]),
            onChanged: (value) => setState(() => _answers[index] = value!),
          ),
      ])),
    );
  }
}

class _DailyQuestion {
  const _DailyQuestion(this.category, this.prompt, this.options, this.correctIndex, this.points, this.skill, {this.id});
  final String? id;
  final String category;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final int points;
  final LearningSkill skill;
}
