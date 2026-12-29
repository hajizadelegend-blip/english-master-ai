import 'package:flutter/material.dart';

enum PlacementSkill { grammar, vocabulary, reading }

class PlacementQuestion {
  const PlacementQuestion({
    required this.id,
    required this.skill,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    this.passage,
  });

  final String id;
  final PlacementSkill skill;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String? passage;

  bool isCorrect(int? answerIndex) => answerIndex == correctIndex;
}

/// A preliminary placement estimate based on the number of correct answers.
/// Speaking and genuine audio-listening assessment are not included yet.
class PlacementResult {
  const PlacementResult({required this.correct, required this.total});

  final int correct;
  final int total;

  double get percentage => total == 0 ? 0 : correct / total * 100;

  String get estimatedLevel {
    if (percentage < 25) return 'Beginner';
    if (percentage < 50) return 'Elementary';
    if (percentage < 75) return 'Intermediate';
    return 'Upper-intermediate';
  }
}

const placementQuestions = <PlacementQuestion>[
  PlacementQuestion(
    id: 'g1',
    skill: PlacementSkill.grammar,
    prompt: 'She ___ to school every day.',
    options: ['go', 'goes', 'going', 'gone'],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'g2',
    skill: PlacementSkill.grammar,
    prompt: 'We have lived here ___ 2020.',
    options: ['for', 'since', 'during', 'from'],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'g3',
    skill: PlacementSkill.grammar,
    prompt: 'If I had more time, I ___ another language.',
    options: ['learn', 'will learn', 'would learn', 'learned'],
    correctIndex: 2,
  ),
  PlacementQuestion(
    id: 'g4',
    skill: PlacementSkill.grammar,
    prompt: 'The report ___ before the meeting started.',
    options: ['finished', 'has finished', 'had been finished', 'is finishing'],
    correctIndex: 2,
  ),
  PlacementQuestion(
    id: 'v1',
    skill: PlacementSkill.vocabulary,
    prompt: 'What does “borrow” mean?',
    options: [
      'Give something forever',
      'Take something and return it later',
      'Buy something expensive',
      'Make something new',
    ],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'v2',
    skill: PlacementSkill.vocabulary,
    prompt: 'Choose the closest meaning of “rapid”.',
    options: ['Quiet', 'Careful', 'Fast', 'Rare'],
    correctIndex: 2,
  ),
  PlacementQuestion(
    id: 'v3',
    skill: PlacementSkill.vocabulary,
    prompt: 'A person who designs buildings is an ___.',
    options: ['architect', 'accountant', 'athlete', 'editor'],
    correctIndex: 0,
  ),
  PlacementQuestion(
    id: 'v4',
    skill: PlacementSkill.vocabulary,
    prompt: '“The instructions were vague.” Vague means:',
    options: ['Very clear', 'Not clear or detailed', 'Extremely short', 'Incorrectly printed'],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'r1',
    skill: PlacementSkill.reading,
    passage:
        'Mina usually cycles to work. When it rains, she takes the bus because the roads become slippery.',
    prompt: 'Why does Mina take the bus when it rains?',
    options: [
      'Her bicycle is broken',
      'She prefers crowded buses',
      'The roads become slippery',
      'Her office is closed',
    ],
    correctIndex: 2,
  ),
  PlacementQuestion(
    id: 'r2',
    skill: PlacementSkill.reading,
    passage:
        'The library will remain open until 8 p.m. this week. Visitors must return borrowed books before leaving.',
    prompt: 'What must visitors do before leaving?',
    options: [
      'Pay an entrance fee',
      'Return borrowed books',
      'Reserve a computer',
      'Speak to the manager',
    ],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'r3',
    skill: PlacementSkill.reading,
    passage:
        'Although the first experiment failed, the team adjusted its method and tried again. The second attempt produced useful results.',
    prompt: 'What helped the team get useful results?',
    options: [
      'They stopped the project',
      'They changed their method',
      'They hired a new team',
      'They ignored the first result',
    ],
    correctIndex: 1,
  ),
  PlacementQuestion(
    id: 'r4',
    skill: PlacementSkill.reading,
    passage:
        'Online courses offer flexibility, but learners need to plan their time carefully to finish assignments.',
    prompt: 'What challenge of online courses is mentioned?',
    options: [
      'No learning materials',
      'Difficult travel',
      'Managing time',
      'Limited subjects',
    ],
    correctIndex: 2,
  ),
];

class PlacementAssessmentScreen extends StatefulWidget {
  const PlacementAssessmentScreen({
    super.key,
    this.onCompleted,
    this.questions = placementQuestions,
  });

  final ValueChanged<PlacementResult>? onCompleted;
  final List<PlacementQuestion> questions;

  @override
  State<PlacementAssessmentScreen> createState() =>
      _PlacementAssessmentScreenState();
}

class _PlacementAssessmentScreenState extends State<PlacementAssessmentScreen> {
  final Map<String, int> _answers = {};
  int _index = 0;

  PlacementQuestion get _question => widget.questions[_index];

  void _finish() {
    final correct = widget.questions
        .where((q) => q.isCorrect(_answers[q.id]))
        .length;
    widget.onCompleted?.call(
      PlacementResult(correct: correct, total: widget.questions.length),
    );
    showDialog<void>(
      context: context,
      builder: (context) {
        final result =
            PlacementResult(correct: correct, total: widget.questions.length);
        return AlertDialog(
          title: const Text('Your estimated level'),
          content: Text(
            '${result.estimatedLevel}\n'
            '${result.correct} of ${result.total} correct '
            '(${result.percentage.toStringAsFixed(0)}%).\n\n'
            'This is a preliminary estimate. Speaking and real audio-listening '
            'checks will be added when speech services are connected.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final q = _question;
    final progress = (_index + 1) / widget.questions.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Placement test')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
            Text('Question ${_index + 1} of ${widget.questions.length}',
                style: const TextStyle(
                    color: Color(0xFF153A6B), fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: LinearProgressIndicator(value: progress, minHeight: 7),
            ),
            const SizedBox(height: 20),
            Text(
              q.skill.name.toUpperCase(),
              style: const TextStyle(
                  color: Color(0xFF153A6B),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.1),
            ),
            if (q.passage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0F7),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(q.passage!,
                    style: const TextStyle(
                        color: Color(0xFF203752), height: 1.5)),
              ),
            ],
            const SizedBox(height: 17),
            Text(q.prompt,
                style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF102B4E))),
            const SizedBox(height: 14),
            for (var i = 0; i < q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: OutlinedButton(
                  onPressed: () => setState(() => _answers[q.id] = i),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 15, vertical: 14),
                    backgroundColor: _answers[q.id] == i
                        ? const Color(0xFFE8EEF6)
                        : Colors.white,
                    side: BorderSide(
                      color: _answers[q.id] == i
                          ? const Color(0xFF153A6B)
                          : const Color(0xFFD5DFEC),
                      width: _answers[q.id] == i ? 1.5 : 1,
                    ),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(q.options[i],
                            style: const TextStyle(
                                color: Color(0xFF203752), fontSize: 14)),
                      ),
                      if (_answers[q.id] == i)
                        const Icon(Icons.check_circle,
                            color: Color(0xFF153A6B), size: 19),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (_index > 0)
                  TextButton(
                    onPressed: () => setState(() => _index--),
                    child: const Text('Previous'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _answers[q.id] == null
                      ? null
                      : () {
                          if (_index == widget.questions.length - 1) {
                            _finish();
                          } else {
                            setState(() => _index++);
                          }
                        },
                  child: Text(_index == widget.questions.length - 1
                      ? 'Finish test'
                      : 'Next'),
                ),
              ],
            ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
