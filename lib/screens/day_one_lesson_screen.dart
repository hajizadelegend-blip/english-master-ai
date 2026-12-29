import 'package:flutter/material.dart';

import '../services/learning_progress_store.dart';

/// Beginner Day 1 lessons. Listening and Speaking are guided text activities
/// until real audio playback, recording and speech scoring are integrated.
class DayOneLessonScreen extends StatefulWidget {
  const DayOneLessonScreen({
    super.key,
    required this.userKey,
    required this.activityId,
    this.onCompleted,
  });

  final String userKey;
  final String activityId;
  final VoidCallback? onCompleted;

  @override
  State<DayOneLessonScreen> createState() => _DayOneLessonScreenState();
}

class _DayOneLessonScreenState extends State<DayOneLessonScreen> {
  int? _answer;
  bool _saving = false;
  String? _error;

  static const _lessons = <String, _Lesson>{
    'vocabulary': _Lesson('Everyday greetings', 'Learn five useful greetings.', 'Hello = سلام • Goodbye = خداحافظ • Please = لطفاً • Thank you = تشکر • Sorry = ببخشید', 'Which phrase means «تشکر»?', ['Please', 'Thank you', 'Goodbye'], 1, '“Thank you” is used to show gratitude.'),
    'grammar': _Lesson('The verb “to be”', 'Use am, is and are.', 'I am a student. You are kind. He is happy. Use am with I, is with he/she/it, and are with you/we/they.', 'Choose the correct sentence.', ['She are happy.', 'She am happy.', 'She is happy.'], 2, 'Use “is” with she: She is happy.'),
    'listening': _Lesson('Understand an introduction', 'Practice comprehension from a short transcript.', 'Practice transcript (audio is not connected yet): “Hi! My name is Sara. I am from Herat. I am a student.” Read it slowly, then answer.', 'Where is Sara from?', ['Kabul', 'Herat', 'London'], 1, 'The transcript says: “I am from Herat.” Audio playback will be added later.'),
    'writing': _Lesson('Write a simple introduction', 'Build a clear sentence about yourself.', 'Use this pattern: “My name is ___. I am from ___.” Start with a capital letter and finish with a full stop.', 'Which sentence is written correctly?', ['my name is Ali', 'My name is Ali.', 'My Name is ali'], 1, 'Start with a capital letter and end with a full stop.'),
    'reading': _Lesson('Read a short profile', 'Find facts in a short paragraph.', '“Omar is 18 years old. He lives in Herat. He likes books and football.”', 'What does Omar like?', ['Books and football', 'Cooking and music', 'Cars and films'], 0, 'The paragraph says Omar likes books and football.'),
    'speaking': _Lesson('Introduce yourself', 'Prepare a short spoken introduction.', 'Say aloud: “Hello. My name is ___. I am from ___. I am learning English.” Recording and pronunciation scoring are not connected yet.', 'Which is a good opening?', ['Hello, my name is ___.', 'Yesterday because blue.', 'At the under table.'], 0, 'Practice saying the sentence aloud three times. Voice feedback will be added with speech services.'),
  };

  @override
  Widget build(BuildContext context) {
    final lesson = _lessons[widget.activityId];
    if (lesson == null) {
      return Scaffold(appBar: AppBar(title: const Text('Lesson')), body: const Center(child: Text('This lesson is not available yet.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Day 1 • Beginner')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Text(lesson.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(lesson.goal),
          const SizedBox(height: 18),
          Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Learn', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
            const SizedBox(height: 10),
            Text(lesson.explanation, style: const TextStyle(height: 1.55)),
          ]))),
          const SizedBox(height: 18),
          Text('Quick check', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(lesson.prompt, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          for (var i = 0; i < lesson.choices.length; i++)
            Card(child: RadioListTile<int>(value: i, groupValue: _answer, title: Text(lesson.choices[i]), onChanged: _saving ? null : (value) => setState(() => _answer = value))),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          const SizedBox(height: 16),
          FilledButton(onPressed: _answer == null || _saving ? null : () => _finish(lesson), child: Text(_saving ? 'Saving…' : 'Check answer and complete lesson')),
          const SizedBox(height: 8),
          const Text('A correct answer is required to save this activity as complete.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey)),
        ]),
      ),
    );
  }

  Future<void> _finish(_Lesson lesson) async {
    if (_answer != lesson.correct) {
      setState(() => _error = 'Not quite. Review the lesson and try again.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final store = await LearningProgressStore.open(userKey: widget.userKey);
      await store.markActivityComplete(1, widget.activityId);
      if (!mounted) return;
      widget.onCompleted?.call();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${lesson.title} completed. ${lesson.note}')));
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() { _saving = false; _error = 'Could not save your progress. Please try again.'; });
    }
  }
}

class _Lesson {
  const _Lesson(this.title, this.goal, this.explanation, this.prompt, this.choices, this.correct, this.note);
  final String title;
  final String goal;
  final String explanation;
  final String prompt;
  final List<String> choices;
  final int correct;
  final String note;
}
