import 'package:flutter/material.dart';

void main() {
  runApp(const EnglishMasterAI());
}

class EnglishMasterAI extends StatelessWidget {
  const EnglishMasterAI({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'English Master AI',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F6FF),
      appBar: AppBar(
        title: const Text('English Master AI'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.school, size: 85, color: Colors.blue),
              const SizedBox(height: 20),
              const Text(
                'Welcome to English Master AI',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Learn English step by step with Master AI.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 30),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start Learning'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LevelPage()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LevelPage extends StatelessWidget {
  const LevelPage({super.key});

  static const levels = [
    ('A1', 'Beginner', 'Start with basic words and simple sentences.'),
    ('A2', 'Elementary', 'Talk about everyday situations.'),
    ('B1', 'Intermediate', 'Build confidence in daily communication.'),
    ('B2', 'Upper Intermediate', 'Express ideas with more detail.'),
    ('C1', 'Advanced', 'Use English fluently and flexibly.'),
    ('C2', 'Proficient', 'Master nuanced and precise English.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose Your Level'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'سطح خود را انتخاب کنید',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          for (final level in levels)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue.shade50,
                  child: Text(level.$1,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                title: Text('${level.$1} - ${level.$2}'),
                subtitle: Text(level.$3),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonsPage(
                      level: level.$1,
                      title: level.$2,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class Lesson {
  final String title;
  final String description;
  final String explanation;
  final List<String> examples;
  final String question;
  final List<String> choices;
  final int correctIndex;

  const Lesson({
    required this.title,
    required this.description,
    required this.explanation,
    required this.examples,
    required this.question,
    required this.choices,
    required this.correctIndex,
  });
}

const sampleLessons = <String, List<Lesson>>{
  'A1': [
    Lesson(
      title: 'Greetings',
      description: 'Learn how to say hello.',
      explanation: 'Use these expressions when you meet someone.',
      examples: ['Hello! = سلام!', 'Good morning! = صبح بخیر!', 'How are you? = حالت چطور است؟'],
      question: 'Which phrase means «صبح بخیر»?',
      choices: ['Good night', 'Good morning', 'Goodbye'],
      correctIndex: 1,
    ),
    Lesson(
      title: 'Introducing yourself',
      description: 'Say your name and where you are from.',
      explanation: 'Use “My name is…” to tell someone your name.',
      examples: ['My name is Sara.', 'I am from Afghanistan.', 'Nice to meet you.'],
      question: 'Complete: “My name ___ Ali.”',
      choices: ['am', 'are', 'is'],
      correctIndex: 2,
    ),
    Lesson(
      title: 'The verb to be',
      description: 'Learn am, is and are.',
      explanation: 'Use am with I, is with he/she/it, and are with you/we/they.',
      examples: ['I am happy.', 'She is a teacher.', 'They are students.'],
      question: 'Choose the correct sentence.',
      choices: ['He are tall.', 'He is tall.', 'He am tall.'],
      correctIndex: 1,
    ),
  ],
  'A2': [
    Lesson(
      title: 'Daily routines',
      description: 'Talk about everyday activities.',
      explanation: 'Use the present simple for habits and routines.',
      examples: ['I wake up at seven.', 'She goes to school.', 'We study English every day.'],
      question: 'She ___ to work every day.',
      choices: ['go', 'goes', 'going'],
      correctIndex: 1,
    ),
    Lesson(
      title: 'Past simple',
      description: 'Talk about finished actions.',
      explanation: 'Use the past form of a verb for completed past actions.',
      examples: ['I watched a film yesterday.', 'He visited his friend.', 'We went home.'],
      question: 'Yesterday, I ___ football.',
      choices: ['play', 'played', 'playing'],
      correctIndex: 1,
    ),
  ],
  'B1': [
    Lesson(
      title: 'Present perfect',
      description: 'Connect past actions to the present.',
      explanation: 'Use have or has with the past participle.',
      examples: ['I have finished my work.', 'She has visited Herat.', 'Have you ever travelled abroad?'],
      question: 'They ___ already eaten.',
      choices: ['has', 'have', 'having'],
      correctIndex: 1,
    ),
    Lesson(
      title: 'Future plans',
      description: 'Talk about intentions and predictions.',
      explanation: 'Use “going to” for plans and “will” for many predictions or quick decisions.',
      examples: ['I am going to study tonight.', 'It will rain tomorrow.'],
      question: 'I am ___ to learn English.',
      choices: ['go', 'going', 'gone'],
      correctIndex: 1,
    ),
  ],
  'B2': [
    Lesson(
      title: 'Conditionals',
      description: 'Describe possible and imaginary situations.',
      explanation: 'The second conditional uses if + past simple, would + base verb.',
      examples: ['If I had time, I would travel.', 'If she studied, she would pass.'],
      question: 'If I won, I ___ celebrate.',
      choices: ['will', 'would', 'am'],
      correctIndex: 1,
    ),
  ],
  'C1': [
    Lesson(
      title: 'Advanced linking',
      description: 'Connect complex ideas clearly.',
      explanation: 'Use linking expressions to show contrast, cause and results.',
      examples: ['Nevertheless, the plan succeeded.', 'Furthermore, the results were consistent.'],
      question: 'Choose the best contrast linker: “___ it was difficult, we continued.”',
      choices: ['Although', 'Because', 'Therefore'],
      correctIndex: 0,
    ),
  ],
  'C2': [
    Lesson(
      title: 'Nuance and precision',
      description: 'Choose words with precise meanings.',
      explanation: 'Advanced English often depends on choosing the most accurate word for the context.',
      examples: ['The evidence is compelling.', 'Her explanation was remarkably concise.'],
      question: 'Which word means brief but complete?',
      choices: ['Vague', 'Concise', 'Lengthy'],
      correctIndex: 1,
    ),
  ],
};

class LessonsPage extends StatelessWidget {
  final String level;
  final String title;

  const LessonsPage({super.key, required this.level, required this.title});

  @override
  Widget build(BuildContext context) {
    final lessons = sampleLessons[level] ?? const <Lesson>[];
    return Scaffold(
      appBar: AppBar(
        title: Text('$level Lessons'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('$level - $title',
              style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text('Choose a lesson to study and complete its quiz.'),
          const SizedBox(height: 16),
          if (lessons.isEmpty)
            const Text('Lessons are being prepared.')
          else
            for (var i = 0; i < lessons.length; i++)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(lessons[i].title),
                  subtitle: Text(lessons[i].description),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LessonPage(
                        lesson: lessons[i],
                        lessonNumber: i + 1,
                      ),
                    ),
                  ),
                ),
              ),
        ],
      ),
    );
  }
}

class LessonPage extends StatefulWidget {
  final Lesson lesson;
  final int lessonNumber;

  const LessonPage({
    super.key,
    required this.lesson,
    required this.lessonNumber,
  });

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  int? selectedAnswer;
  bool submitted = false;

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final isCorrect = selectedAnswer == lesson.correctIndex;

    return Scaffold(
      appBar: AppBar(
        title: Text('Lesson ${widget.lessonNumber}'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(lesson.title,
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 12),
          Text(lesson.explanation, style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 20),
          const Text('Examples',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          for (final example in lesson.examples)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(example, style: const TextStyle(fontSize: 16)),
              ),
            ),
          const SizedBox(height: 20),
          const Divider(),
          const Text('Quick quiz',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Text(lesson.question, style: const TextStyle(fontSize: 17)),
          const SizedBox(height: 8),
          for (var i = 0; i < lesson.choices.length; i++)
            Card(
              child: RadioListTile<int>(
                value: i,
                groupValue: selectedAnswer,
                title: Text(lesson.choices[i]),
                onChanged: submitted
                    ? null
                    : (value) => setState(() => selectedAnswer = value),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: selectedAnswer == null || submitted
                ? null
                : () => setState(() => submitted = true),
            child: const Text('Check answer'),
          ),
          if (submitted) ...[
            const SizedBox(height: 12),
            Text(
              isCorrect
                  ? 'Correct! Great work. 🎉'
                  : 'Not quite. Correct answer: ${lesson.choices[lesson.correctIndex]}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: isCorrect ? Colors.green : Colors.red,
              ),
            ),
            OutlinedButton(
              onPressed: () => setState(() {
                selectedAnswer = null;
                submitted = false;
              }),
              child: const Text('Try again'),
            ),
          ],
        ],
      ),
    );
  }
}
