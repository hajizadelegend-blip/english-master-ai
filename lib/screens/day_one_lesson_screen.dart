import 'package:flutter/material.dart';

import '../services/learning_progress_store.dart';

/// Beginner Day 1 lessons. Listening and Speaking are guided text activities
/// until real audio playback, recording and speech scoring are integrated.
class DayOneLessonScreen extends StatefulWidget {
  const DayOneLessonScreen({
    super.key,
    required this.userKey,
    required this.activityId,
    this.day = 1,
    this.onCompleted,
  });

  final String userKey;
  final String activityId;
  final int day;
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

  static const _dayTwoLessons = <String, _Lesson>{
    'vocabulary': _Lesson('People and family', 'Name people close to you.', 'mother = مادر • father = پدر • sister = خواهر • brother = برادر • friend = دوست', 'What does “sister” mean?', ['برادر', 'خواهر', 'دوست'], 1, 'Sister means خواهر.'),
    'grammar': _Lesson('This and that', 'Use this for something near and that for something farther away.', 'This is my book. That is your house. Use this for a nearby singular thing and that for a farther singular thing.', 'Choose the correct sentence for a book in your hand.', ['That are my book.', 'This is my book.', 'These is my book.'], 1, 'Use “This is” for one nearby thing.'),
    'listening': _Lesson('Listen for personal details', 'Read a short dialogue and find a detail.', 'Text transcript (audio is not connected yet): “My friend Mina has one brother and two sisters.”', 'How many sisters does Mina have?', ['One', 'Two', 'Three'], 1, 'The transcript says Mina has two sisters.'),
    'writing': _Lesson('Describe your family', 'Write a simple sentence about family.', 'Pattern: “I have one brother.” Use “a” before one singular countable noun when needed.', 'Which sentence is correct?', ['I has a sister.', 'I have a sister.', 'I having sister.'], 1, 'Use “I have” to talk about what you have.'),
    'reading': _Lesson('A family profile', 'Find information in a short paragraph.', '“Laila lives with her parents. She has one brother. Her brother is a student.”', 'Who does Laila live with?', ['Her parents', 'Her teacher', 'Her friends'], 0, 'Laila lives with her parents.'),
    'speaking': _Lesson('Talk about someone', 'Practise a short description aloud.', 'Say aloud: “This is my friend. His name is ___. He is kind.” Recording and pronunciation scoring are not connected yet.', 'Choose a clear introduction.', ['This my friend name.', 'This is my friend.', 'Friend is this my.'], 1, 'Practise the full sentence aloud three times.'),
  };

  static const _dayThreeLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Rooms and places', 'Name common rooms and places.', 'kitchen = آشپزخانه • bedroom = اتاق خواب • bathroom = حمام • living room = اتاق نشیمن • garden = باغچه', 'Where do you usually sleep?', ['Kitchen', 'Bedroom', 'Garden'], 1, 'A bedroom is where you usually sleep.'),
    'grammar': _Lesson('There is and there are', 'Describe one thing or more than one thing.', 'Use “There is” with one thing: There is a table. Use “There are” with more than one: There are two chairs.', 'Choose the correct sentence.', ['There are a sofa.', 'There is two rooms.', 'There are two rooms.'], 2, 'Use “There are” with plural nouns.'),
    'listening': _Lesson('Find a place in a description', 'Read a short description and identify a room.', 'Text transcript (audio is not connected yet): “Our kitchen is next to the living room. There is a small table in the kitchen.”', 'Where is the small table?', ['In the kitchen', 'In the garden', 'In the bedroom'], 0, 'The transcript places the table in the kitchen.'),
    'writing': _Lesson('Describe a room', 'Write a simple sentence about a room.', 'Pattern: “There is a bed in my bedroom.” Remember: use “a” before one singular countable noun.', 'Which sentence is correct?', ['There is a bed in my room.', 'There are a bed in my room.', 'There is bed my room.'], 0, '“There is a bed” describes one bed.'),
    'reading': _Lesson('Read a home description', 'Find details in a short paragraph.', '“Nadia’s home has three rooms. There is a kitchen and two bedrooms. The garden is small.”', 'How many bedrooms are there?', ['One', 'Two', 'Three'], 1, 'The text says there are two bedrooms.'),
    'speaking': _Lesson('Describe your home', 'Practise describing a place aloud.', 'Say aloud: “There is a living room in my home. There are two bedrooms.” Recording and pronunciation scoring are not connected yet.', 'Choose the correct phrase for three chairs.', ['There is three chairs.', 'There are three chairs.', 'There are a chair.'], 1, 'Use “There are” with three chairs.'),
  };

  static const _dayFourLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Daily routines', 'Learn common everyday actions.', 'wake up = بیدار شدن • have breakfast = صبحانه خوردن • go to work = به کار رفتن • study = درس خواندن • go to bed = خوابیدن', 'What does “wake up” mean?', ['خوابیدن', 'بیدار شدن', 'درس خواندن'], 1, 'Wake up means بیدار شدن.'),
    'grammar': _Lesson('Present simple', 'Use the present simple for habits and routines.', 'Use the base verb with I/you/we/they: “I study.” Add -s with he/she/it: “She studies.”', 'Choose the correct sentence.', ['He study every day.', 'He studies every day.', 'He studying every day.'], 1, 'Use studies with he.'),
    'listening': _Lesson('A daily schedule', 'Find routine details in a short transcript.', 'Text transcript (audio is not connected yet): “Mina wakes up at seven. She has breakfast at half past seven and studies English in the evening.”', 'When does Mina study English?', ['In the morning', 'At noon', 'In the evening'], 2, 'Mina studies English in the evening.'),
    'writing': _Lesson('Write about your routine', 'Build a sentence about a daily habit.', 'Pattern: “I study English every day.” Use the base verb with I.', 'Which sentence is correct?', ['I studies English every day.', 'I study English every day.', 'I studying English every day.'], 1, 'Use “I study”, not “I studies”.'),
    'reading': _Lesson('Read about a routine', 'Understand a short daily schedule.', '“Omid gets up early. He walks to school at eight. After school, he reads a book and helps his family.”', 'How does Omid go to school?', ['By bus', 'By car', 'On foot'], 2, 'He walks to school, so he goes on foot.'),
    'speaking': _Lesson('Talk about your day', 'Practise describing a daily routine aloud.', 'Say aloud: “I wake up at seven. I study English in the evening.” Recording and pronunciation scoring are not connected yet.', 'Choose the correct sentence.', ['She study at night.', 'She studies at night.', 'She studying at night.'], 1, 'With she, use “studies”.'),
  };

  static const _dayFiveLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Food and drinks', 'Learn common food and drink words.', 'bread = نان • rice = برنج • water = آب • tea = چای • apple = سیب', 'Which word means «آب»?', ['Tea', 'Water', 'Bread'], 1, 'Water means آب.'),
    'grammar': _Lesson('Countable and uncountable nouns', 'Use some with plural or uncountable nouns.', 'Use “some” in positive sentences: “some apples”, “some rice”. Use “a/an” with one countable item: “an apple”.', 'Choose the correct phrase.', ['an rice', 'some rice', 'a rice'], 1, 'Rice is uncountable, so use “some rice”.'),
    'listening': _Lesson('Ordering a drink', 'Understand a short café conversation.', 'Text transcript (audio is not connected yet): “Customer: Can I have a cup of tea, please? Server: Of course. Anything else? Customer: A glass of water, please.”', 'What does the customer order first?', ['Coffee', 'Tea', 'Juice'], 1, 'The customer first asks for a cup of tea.'),
    'writing': _Lesson('Write a food request', 'Make a polite request.', 'Pattern: “Can I have some water, please?” Use “Can I have…?” to ask politely.', 'Which request is polite and correct?', ['Can I have some water, please?', 'Give water now.', 'I water have.'], 0, '“Can I have… please?” is a polite request.'),
    'reading': _Lesson('Read a simple menu', 'Find food and drink information.', '“Today’s menu: rice and chicken, vegetable soup, tea, water and apple juice.”', 'Which drink is listed on the menu?', ['Tea', 'Milkshake', 'Lemon soda'], 0, 'Tea is listed on the menu.'),
    'speaking': _Lesson('Talk about food you like', 'Practise saying what you like.', 'Say aloud: “I like apples. I drink water every day.” Recording and pronunciation scoring are not connected yet.', 'Choose the correct sentence.', ['I likes tea.', 'I like tea.', 'I liking tea.'], 1, 'Use “I like”, not “I likes”.'),
  };

  @override
  Widget build(BuildContext context) {
    final lessons = widget.day == 1 ? _lessons : widget.day == 2 ? _dayTwoLessons : widget.day == 3 ? _dayThreeLessons : widget.day == 4 ? _dayFourLessons : widget.day == 5 ? _dayFiveLessons : null;
    final lesson = lessons?[widget.activityId];
    if (lesson == null) {
      return Scaffold(appBar: AppBar(title: const Text('Lesson')), body: const Center(child: Text('This lesson is not available yet.')));
    }
    return Scaffold(
      appBar: AppBar(title: Text('Day ${widget.day} • Beginner')),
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
      await store.markActivityComplete(widget.day, widget.activityId);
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
