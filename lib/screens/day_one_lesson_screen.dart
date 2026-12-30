import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_rules.dart';
import '../services/learning_progress_store.dart';
import '../services/gamification_store.dart';
import '../services/firebase_wallet_repository.dart';

/// Beginner Day 1 lessons. Listening and Speaking are guided text activities
/// until real audio playback, recording and speech scoring are integrated.
class DayOneLessonScreen extends StatefulWidget {
  const DayOneLessonScreen({
    super.key,
    required this.userKey,
    required this.activityId,
    this.day = 1,
    this.onCompleted,
    this.progressRepository,
    this.useCloudWallet = false,
  });

  final String userKey;
  final String activityId;
  final int day;
  final VoidCallback? onCompleted;
  final LearningProgressRepository? progressRepository;
  final bool useCloudWallet;

  /// Returns the six skill checks for a day, derived from its lesson content.
  static List<DailyLessonQuestion> dailyQuestionsForDay(int day) =>
      _DayOneLessonScreenState.dailyQuestionsForDay(day);

  @override
  State<DayOneLessonScreen> createState() => _DayOneLessonScreenState();
}

class _DayOneLessonScreenState extends State<DayOneLessonScreen> {
  int? _answer;
  final TextEditingController _writingController = TextEditingController();
  bool _saving = false;
  bool _checkingWriting = false;
  String? _writingFeedback;
  String? _error;
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool _isPlayingAudio = false;
  bool _isListening = false;
  String _spokenWords = '';

  static const _lessons = <String, _Lesson>{
    'vocabulary': _Lesson('Everyday greetings', 'Learn five useful greetings.', 'Hello = سلام • Goodbye = خداحافظ • Please = لطفاً • Thank you = تشکر • Sorry = ببخشید', 'Which phrase means «تشکر»?', ['Please', 'Thank you', 'Goodbye'], 1, '“Thank you” is used to show gratitude.'),
    'grammar': _Lesson('The verb “to be”', 'Use am, is and are.', 'I am a student. You are kind. He is happy. Use am with I, is with he/she/it, and are with you/we/they.', 'Choose the correct sentence.', ['She are happy.', 'She am happy.', 'She is happy.'], 2, 'Use “is” with she: She is happy.'),
    'listening': _Lesson('Understand an introduction', 'Listen to Sara’s short introduction, then answer.', 'Listening script: “Hello, my name is Sara. I am from Herat. I am learning English.”', 'Where is Sara from?', ['Kabul', 'Herat', 'London'], 1, 'Sara says she is from Herat.'),
    'writing': _Lesson('Write a simple introduction', 'Build a clear sentence about yourself.', 'Use this pattern: “My name is ___. I am from ___.” Start with a capital letter and finish with a full stop.', 'Which sentence is written correctly?', ['my name is Ali', 'My name is Ali.', 'My Name is ali'], 1, 'Start with a capital letter and end with a full stop.'),
    'reading': _Lesson('Read a short profile', 'Find facts in a short paragraph.', '“Omar is 18 years old. He lives in Herat. He likes books and football.”', 'What does Omar like?', ['Books and football', 'Cooking and music', 'Cars and films'], 0, 'The paragraph says Omar likes books and football.'),
    'speaking': _Lesson('Introduce yourself', 'Prepare a short spoken introduction.', 'Say aloud: “Hello. My name is ___. I am from ___. I am learning English.” Use the microphone to practise saying this sentence aloud.', 'Which is a good opening?', ['Hello, my name is ___.', 'Yesterday because blue.', 'At the under table.'], 0, 'Practice saying the sentence aloud three times. Your recognized words will appear below.'),
  };

  static const _dayTwoLessons = <String, _Lesson>{
    'vocabulary': _Lesson('People and family', 'Name people close to you.', 'mother = مادر • father = پدر • sister = خواهر • brother = برادر • friend = دوست', 'What does “sister” mean?', ['برادر', 'خواهر', 'دوست'], 1, 'Sister means خواهر.'),
    'grammar': _Lesson('This and that', 'Use this for something near and that for something farther away.', 'This is my book. That is your house. Use this for a nearby singular thing and that for a farther singular thing.', 'Choose the correct sentence for a book in your hand.', ['That are my book.', 'This is my book.', 'These is my book.'], 1, 'Use “This is” for one nearby thing.'),
    'listening': _Lesson('Listen for personal details', 'Read a short dialogue and find a detail.', 'Listening script: “My friend Mina has one brother and two sisters.”', 'How many sisters does Mina have?', ['One', 'Two', 'Three'], 1, 'The transcript says Mina has two sisters.'),
    'writing': _Lesson('Describe your family', 'Write a simple sentence about family.', 'Pattern: “I have one brother.” Use “a” before one singular countable noun when needed.', 'Which sentence is correct?', ['I has a sister.', 'I have a sister.', 'I having sister.'], 1, 'Use “I have” to talk about what you have.'),
    'reading': _Lesson('A family profile', 'Find information in a short paragraph.', '“Laila lives with her parents. She has one brother. Her brother is a student.”', 'Who does Laila live with?', ['Her parents', 'Her teacher', 'Her friends'], 0, 'Laila lives with her parents.'),
    'speaking': _Lesson('Talk about someone', 'Practise a short description aloud.', 'Say aloud: “This is my friend. His name is ___. He is kind.” Use the microphone to practise saying this sentence aloud.', 'Choose a clear introduction.', ['This my friend name.', 'This is my friend.', 'Friend is this my.'], 1, 'Practise the full sentence aloud three times.'),
  };

  static const _dayThreeLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Rooms and places', 'Name common rooms and places.', 'kitchen = آشپزخانه • bedroom = اتاق خواب • bathroom = حمام • living room = اتاق نشیمن • garden = باغچه', 'Where do you usually sleep?', ['Kitchen', 'Bedroom', 'Garden'], 1, 'A bedroom is where you usually sleep.'),
    'grammar': _Lesson('There is and there are', 'Describe one thing or more than one thing.', 'Use “There is” with one thing: There is a table. Use “There are” with more than one: There are two chairs.', 'Choose the correct sentence.', ['There are a sofa.', 'There is two rooms.', 'There are two rooms.'], 2, 'Use “There are” with plural nouns.'),
    'listening': _Lesson('Find a place in a description', 'Read a short description and identify a room.', 'Listening script: “Our kitchen is next to the living room. There is a small table in the kitchen.”', 'Where is the small table?', ['In the kitchen', 'In the garden', 'In the bedroom'], 0, 'The transcript places the table in the kitchen.'),
    'writing': _Lesson('Describe a room', 'Write a simple sentence about a room.', 'Pattern: “There is a bed in my bedroom.” Remember: use “a” before one singular countable noun.', 'Which sentence is correct?', ['There is a bed in my room.', 'There are a bed in my room.', 'There is bed my room.'], 0, '“There is a bed” describes one bed.'),
    'reading': _Lesson('Read a home description', 'Find details in a short paragraph.', '“Nadia’s home has three rooms. There is a kitchen and two bedrooms. The garden is small.”', 'How many bedrooms are there?', ['One', 'Two', 'Three'], 1, 'The text says there are two bedrooms.'),
    'speaking': _Lesson('Describe your home', 'Practise describing a place aloud.', 'Say aloud: “There is a living room in my home. There are two bedrooms.” Use the microphone to practise saying this sentence aloud.', 'Choose the correct phrase for three chairs.', ['There is three chairs.', 'There are three chairs.', 'There are a chair.'], 1, 'Use “There are” with three chairs.'),
  };

  static const _dayFourLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Daily routines', 'Learn common everyday actions.', 'wake up = بیدار شدن • have breakfast = صبحانه خوردن • go to work = به کار رفتن • study = درس خواندن • go to bed = خوابیدن', 'What does “wake up” mean?', ['خوابیدن', 'بیدار شدن', 'درس خواندن'], 1, 'Wake up means بیدار شدن.'),
    'grammar': _Lesson('Present simple', 'Use the present simple for habits and routines.', 'Use the base verb with I/you/we/they: “I study.” Add -s with he/she/it: “She studies.”', 'Choose the correct sentence.', ['He study every day.', 'He studies every day.', 'He studying every day.'], 1, 'Use studies with he.'),
    'listening': _Lesson('A daily schedule', 'Find routine details in a short transcript.', 'Listening script: “Mina wakes up at seven. She has breakfast at half past seven and studies English in the evening.”', 'When does Mina study English?', ['In the morning', 'At noon', 'In the evening'], 2, 'Mina studies English in the evening.'),
    'writing': _Lesson('Write about your routine', 'Build a sentence about a daily habit.', 'Pattern: “I study English every day.” Use the base verb with I.', 'Which sentence is correct?', ['I studies English every day.', 'I study English every day.', 'I studying English every day.'], 1, 'Use “I study”, not “I studies”.'),
    'reading': _Lesson('Read about a routine', 'Understand a short daily schedule.', '“Omid gets up early. He walks to school at eight. After school, he reads a book and helps his family.”', 'How does Omid go to school?', ['By bus', 'By car', 'On foot'], 2, 'He walks to school, so he goes on foot.'),
    'speaking': _Lesson('Talk about your day', 'Practise describing a daily routine aloud.', 'Say aloud: “I wake up at seven. I study English in the evening.” Use the microphone to practise saying this sentence aloud.', 'Choose the correct sentence.', ['She study at night.', 'She studies at night.', 'She studying at night.'], 1, 'With she, use “studies”.'),
  };

  static const _dayFiveLessons = <String, _Lesson>{
    'vocabulary': _Lesson('Food and drinks', 'Learn common food and drink words.', 'bread = نان • rice = برنج • water = آب • tea = چای • apple = سیب', 'Which word means «آب»?', ['Tea', 'Water', 'Bread'], 1, 'Water means آب.'),
    'grammar': _Lesson('Countable and uncountable nouns', 'Use some with plural or uncountable nouns.', 'Use “some” in positive sentences: “some apples”, “some rice”. Use “a/an” with one countable item: “an apple”.', 'Choose the correct phrase.', ['an rice', 'some rice', 'a rice'], 1, 'Rice is uncountable, so use “some rice”.'),
    'listening': _Lesson('Ordering a drink', 'Understand a short café conversation.', 'Listening script: “Customer: Can I have a cup of tea, please? Server: Of course. Anything else? Customer: A glass of water, please.”', 'What does the customer order first?', ['Coffee', 'Tea', 'Juice'], 1, 'The customer first asks for a cup of tea.'),
    'writing': _Lesson('Write a food request', 'Make a polite request.', 'Pattern: “Can I have some water, please?” Use “Can I have…?” to ask politely.', 'Which request is polite and correct?', ['Can I have some water, please?', 'Give water now.', 'I water have.'], 0, '“Can I have… please?” is a polite request.'),
    'reading': _Lesson('Read a simple menu', 'Find food and drink information.', '“Today’s menu: rice and chicken, vegetable soup, tea, water and apple juice.”', 'Which drink is listed on the menu?', ['Tea', 'Milkshake', 'Lemon soda'], 0, 'Tea is listed on the menu.'),
    'speaking': _Lesson('Talk about food you like', 'Practise saying what you like.', 'Say aloud: “I like apples. I drink water every day.” Use the microphone to practise saying this sentence aloud.', 'Choose the correct sentence.', ['I likes tea.', 'I like tea.', 'I liking tea.'], 1, 'Use “I like”, not “I likes”.'),
  };


  // Days 6–28 provide a complete six-skill lesson set for every day.
  static final Map<int, Map<String, _Lesson>> _additionalDays = {
    6: _makeDay('Clothes and colours', 'shirt = پیراهن • trousers = شلوار • shoes = کفش • red = سرخ • blue = آبی', 'Adjectives', 'Put the adjective before the noun: a blue shirt, red shoes.', 'Shopping for clothes', '“Nadia needs a warm coat. She chooses a blue coat and black shoes.”', 'What colour is Nadia’s coat?', ['Blue', 'Green', 'White'], 0, 'Describe clothes', 'Write: “I am wearing a ___ shirt.”', 'Which sentence is correct?', ['I wearing a blue shirt.', 'I am wearing a blue shirt.', 'I wears blue shirt.'], 1, 'Read a clothing description', '“Sam has a white shirt and brown shoes.”', 'What colour are Sam’s shoes?', ['Black', 'Brown', 'White'], 1, 'Speak about clothes', 'Say: “Today I am wearing ___.”'),
    7: _makeDay('Weather and seasons', 'sunny = آفتابی • rainy = بارانی • cloudy = ابری • windy = بادی • winter = زمستان', 'Present continuous', 'Use am/is/are + verb-ing for actions happening now: It is raining.', 'A weather report', '“It is cloudy today. The wind is strong, and rain is coming.”', 'What is the weather like?', ['Snowy', 'Cloudy', 'Hot'], 1, 'Write a weather report', 'Write: “Today it is ___.”', 'Choose the correct sentence.', ['It raining today.', 'It is rain today.', 'It is raining today.'], 2, 'Read about the seasons', '“Winter is cold. People wear coats and drink hot tea.”', 'What do people wear?', ['Coats', 'Sandals', 'Shorts'], 0, 'Talk about weather', 'Say: “Today the weather is ___.”'),
    8: _makeDay('Time and appointments', 'clock = ساعت • morning = صبح • afternoon = بعدازظهر • evening = شام • appointment = قرار', 'Prepositions of time', 'Use at for clock times, on for days, and in for parts of the day: at 8, on Monday, in the morning.', 'Making an appointment', '“The appointment is at ten on Tuesday morning.”', 'What time is the appointment?', ['Nine', 'Ten', 'Eleven'], 1, 'Write an appointment', 'Write: “My class starts at ___.”', 'Choose the correct phrase.', ['at Monday', 'in 8 o’clock', 'at ten o’clock'], 2, 'Read a timetable', '“The bus leaves at 7:30 in the morning.”', 'When does the bus leave?', ['7:30', '8:30', '9:30'], 0, 'Say your schedule', 'Say: “I get up at ___.”'),
    9: _makeDay('Places in town', 'bank = بانک • hospital = شفاخانه • library = کتابخانه • market = بازار • station = ایستگاه', 'Can and could for requests', 'Use “Could you…?” for a polite request and “Can I…?” to ask permission.', 'Asking for directions', '“Excuse me, where is the library? It is next to the bank.”', 'What is next to the library?', ['The bank', 'The school', 'The park'], 0, 'Write directions', 'Write: “Go straight and turn ___.”', 'Which request is polite?', ['Tell me now!', 'Could you help me, please?', 'You help me.'], 1, 'Read a town guide', '“The hospital is opposite the market.”', 'Where is the hospital?', ['Behind the market', 'Opposite the market', 'Inside the market'], 1, 'Ask for directions', 'Say: “Excuse me, how can I get to the ___?”'),
    10: _makeDay('Transport and travel', 'bus = بس • train = قطار • ticket = تکت • journey = سفر • airport = میدان هوایی', 'Past simple: regular verbs', 'For finished past actions, add -ed to regular verbs: walk → walked; visit → visited.', 'A train journey', '“Yesterday, Ali travelled by train and visited his uncle.”', 'How did Ali travel?', ['By bus', 'By train', 'By plane'], 1, 'Write about a trip', 'Write: “Yesterday I visited ___.”', 'Choose the past form of “visit”.', ['visiting', 'visits', 'visited'], 2, 'Read a travel note', '“Sara bought a ticket and waited at the station.”', 'What did Sara buy?', ['A ticket', 'A map', 'A bag'], 0, 'Talk about travel', 'Say: “I usually travel by ___.”'),
    11: _makeDay('Health and the body', 'head = سر • stomach = معده • fever = تب • cough = سرفه • medicine = دوا', 'Should and shouldn’t', 'Use should for advice and shouldn’t for advice against an action.', 'At the clinic', '“The doctor says: You should rest and drink water.”', 'What should the patient do?', ['Run fast', 'Rest', 'Skip water'], 1, 'Write health advice', 'Write: “You should ___.”', 'Which is good advice?', ['You should rest.', 'You should to rest.', 'You should resting.'], 0, 'Read a health tip', '“If you have a fever, tell an adult and get medical advice.”', 'What should you do with a fever?', ['Ignore it', 'Get advice', 'Exercise hard'], 1, 'Describe how you feel', 'Say: “I have a ___.”'),
    12: _makeDay('Home and furniture', 'table = میز • chair = چوکی • sofa = مبل • shelf = الماریچه • curtain = پرده', 'Possessive adjectives', 'Use my, your, his, her, our and their before nouns: her room, their house.', 'Finding a room', '“This is our living room. Their sofa is beside the window.”', 'Whose sofa is mentioned?', ['Our', 'Their', 'His'], 1, 'Write about your room', 'Write: “My ___ is next to the window.”', 'Choose the correct phrase.', ['she room', 'hers room', 'her room'], 2, 'Read a home description', '“Their table is small, but their chairs are comfortable.”', 'What is small?', ['The table', 'The chairs', 'The sofa'], 0, 'Describe your home', 'Say: “In my room, there is ___.”'),
    13: _makeDay('Jobs and workplaces', 'teacher = معلم • nurse = نرس • driver = راننده • office = دفتر • farmer = دهقان', 'A/an and occupations', 'Use a before consonant sounds and an before vowel sounds: a teacher, an engineer.', 'Talking about jobs', '“My aunt is a nurse. My uncle is an engineer.”', 'What is the uncle’s job?', ['Teacher', 'Engineer', 'Driver'], 1, 'Write about a job', 'Write: “I want to be a ___.”', 'Choose the correct phrase.', ['an teacher', 'a engineer', 'a nurse'], 2, 'Read a job profile', '“Ramin is a driver. He works for a bus company.”', 'Where does Ramin work?', ['A bus company', 'A hospital', 'A school'], 0, 'Talk about future work', 'Say: “I want to be a ___.”'),
    14: _makeDay('Hobbies and free time', 'painting = نقاشی • cycling = بایسکل‌سواری • dancing = رقص • chess = شطرنج • gardening = باغبانی', 'Like/love/hate + -ing', 'After like, love and hate, use a verb ending in -ing: I enjoy reading.', 'Weekend plans', '“Mina loves painting and enjoys cycling on weekends.”', 'What does Mina love?', ['Painting', 'Cooking', 'Swimming'], 0, 'Write about a hobby', 'Write: “I enjoy ___.”', 'Choose the correct sentence.', ['I enjoy to read.', 'I enjoy reading.', 'I enjoys read.'], 1, 'Read about free time', '“Omid plays chess with his friends every Friday.”', 'What does Omid play?', ['Football', 'Chess', 'Tennis'], 1, 'Speak about hobbies', 'Say: “In my free time, I enjoy ___.”'),
    15: _makeDay('Shopping and money', 'price = قیمت • cheap = ارزان • expensive = گران • change = باقی پول • receipt = رسید', 'How much and how many', 'Use how much with uncountable nouns and how many with countable plural nouns.', 'At a shop', '“How much is this bag? It costs twenty dollars.”', 'How much is the bag?', ['Ten dollars', 'Twenty dollars', 'Thirty dollars'], 1, 'Write a shopping list', 'Write: “I need ___ apples.”', 'Choose the correct question.', ['How many water?', 'How much apples?', 'How many apples?'], 2, 'Read a receipt', '“Two notebooks cost six dollars. One pen costs one dollar.”', 'How much is one pen?', ['One dollar', 'Six dollars', 'Seven dollars'], 0, 'Ask about prices', 'Say: “How much does this ___ cost?”'),
    16: _makeDay('School and study', 'lesson = درس • subject = مضمون • homework = کارخانگی • exam = امتحان • notebook = کتابچه', 'Adverbs of frequency', 'Put usually, often and never before most verbs: I usually study. Put them after be: She is always ready.', 'A school day', '“Farid usually does his homework after school.”', 'When does Farid do homework?', ['Before school', 'After school', 'At midnight'], 1, 'Write a study habit', 'Write: “I usually study ___.”', 'Choose the correct sentence.', ['I study always English.', 'I always study English.', 'Always I English study.'], 1, 'Read a student profile', '“Lina never misses her English class.”', 'Does Lina miss class?', ['Yes, often', 'No, never', 'Sometimes'], 1, 'Talk about learning', 'Say: “I usually study English ___.”'),
    17: _makeDay('Family events and celebrations', 'birthday = تولد • wedding = عروسی • guest = مهمان • gift = تحفه • celebrate = تجلیل کردن', 'Past simple: irregular verbs', 'Some past verbs are irregular: go → went, have → had, see → saw, buy → bought.', 'A birthday party', '“Last Friday, we went to a party and bought a gift.”', 'What did they buy?', ['A cake', 'A gift', 'A book'], 1, 'Write about a celebration', 'Write: “Last year, I went to ___.”', 'What is the past of “go”?', ['goed', 'going', 'went'], 2, 'Read a celebration story', '“They had dinner together and took family photos.”', 'What did they take?', ['Photos', 'Tickets', 'Lessons'], 0, 'Talk about a celebration', 'Say: “I celebrate ___ with my family.”'),
    18: _makeDay('Nature and the environment', 'river = رودخانه • mountain = کوه • forest = جنگل • pollution = آلودگی • protect = محافظت کردن', 'Comparatives', 'Use -er or more to compare: taller, smaller, more beautiful. Add than for the comparison.', 'Protecting nature', '“The river is cleaner than it was last year.”', 'What is cleaner?', ['The road', 'The river', 'The city'], 1, 'Compare two places', 'Write: “A ___ is bigger than a ___.”', 'Choose the correct comparison.', ['more tall', 'taller', 'most tall'], 1, 'Read about a forest', '“The forest is home to many birds and animals.”', 'What lives in the forest?', ['Only fish', 'Birds and animals', 'Cars'], 1, 'Describe nature', 'Say: “The ___ is more beautiful than ___.”'),
    19: _makeDay('Technology and communication', 'screen = صفحه • keyboard = صفحه‌کلید • message = پیام • website = وب‌سایت • password = رمز عبور', 'Going to for plans', 'Use am/is/are going to + base verb for plans: I am going to call you.', 'Sending a message', '“I am going to send my teacher an email tonight.”', 'What will the speaker send?', ['A letter', 'An email', 'A parcel'], 1, 'Write about a plan', 'Write: “I am going to ___ tonight.”', 'Choose the correct form.', ['She going to study.', 'She is going to study.', 'She is go study.'], 1, 'Read a message', '“Please change your password and keep it private.”', 'What should stay private?', ['Your password', 'Your lunch', 'Your notebook'], 0, 'Talk about technology', 'Say: “I am going to use my phone to ___.”'),
    20: _makeDay('Food, recipes and quantities', 'flour = آرد • oil = روغن • onion = پیاز • spoon = قاشق • boil = جوشاندن', 'Some, any, much and many', 'Use some in positive offers, any in many questions/negatives, much with uncountable nouns and many with countable plurals.', 'Following a recipe', '“Add two onions, some oil and a little water.”', 'How many onions are needed?', ['One', 'Two', 'Three'], 1, 'Write a recipe step', 'Write: “Add ___ water.”', 'Choose the correct phrase.', ['many water', 'a few water', 'a little water'], 2, 'Read a recipe', '“Boil the rice for fifteen minutes.”', 'How long should the rice boil?', ['Ten minutes', 'Fifteen minutes', 'Twenty minutes'], 1, 'Explain a recipe', 'Say: “First, I ___; then I ___.”'),
    21: _makeDay('Describing people', 'friendly = دوستانه • polite = مودب • brave = شجاع • quiet = آرام • helpful = کمک‌کننده', 'Relative clauses: who', 'Use who to add information about people: A nurse is a person who helps patients.', 'Meeting a new friend', '“I met a friendly woman who works at our school.”', 'Where does the woman work?', ['At a school', 'At a bank', 'At a hotel'], 0, 'Describe a person', 'Write: “A good friend is someone who ___.”', 'Choose the correct sentence.', ['A teacher who helps students.', 'A teacher which helps students.', 'A teacher who help students.'], 0, 'Read a character profile', '“Hadi is quiet, but he is always helpful.”', 'What is Hadi like?', ['Helpful', 'Rude', 'Careless'], 0, 'Describe someone', 'Say: “I know someone who is ___.”'),
    22: _makeDay('Experiences and achievements', 'experience = تجربه • achieve = به دست آوردن • improve = بهتر کردن • learn = آموختن • travel = سفر کردن', 'Present perfect: ever and never', 'Use have/has + past participle for life experiences: Have you ever travelled? I have never flown.', 'Talking about experiences', '“Have you ever visited another city? I have visited Kabul.”', 'Which city has the speaker visited?', ['Herat', 'Kabul', 'Mazar'], 1, 'Write about an experience', 'Write: “I have never ___.”', 'Choose the correct form.', ['She have travelled.', 'She has travel.', 'She has travelled.'], 2, 'Read about an achievement', '“Nadia has learned one hundred new words this month.”', 'What has Nadia learned?', ['New words', 'New songs', 'New recipes'], 0, 'Talk about experiences', 'Say: “I have never ___, but I want to.”'),
    23: _makeDay('Plans, invitations and arrangements', 'invite = دعوت کردن • available = وقت داشتن • meeting = جلسه • arrange = تنظیم کردن • cancel = لغو کردن', 'Will for offers and decisions', 'Use will for quick decisions, promises and offers: I will help you.', 'Making an invitation', '“Would you like to join us for dinner on Saturday?”', 'What is the invitation for?', ['Dinner', 'A lesson', 'A trip'], 0, 'Write an invitation', 'Write: “Would you like to ___?”', 'Choose the natural response.', ['Yes, I’d love to.', 'Yes, I loving.', 'Yes, I do to.'], 0, 'Read an arrangement', '“The meeting has been moved to Thursday.”', 'When is the meeting now?', ['Tuesday', 'Wednesday', 'Thursday'], 2, 'Invite a friend', 'Say: “Would you like to ___ with me?”'),
    24: _makeDay('Problems and solutions', 'problem = مشکل • solution = راه‌حل • repair = ترمیم کردن • broken = خراب • advice = مشوره', 'First conditional', 'Use if + present simple, will + base verb for a real future possibility: If it rains, we will stay home.', 'Solving a problem', '“If the bus is late, we will call a taxi.”', 'What will they do if the bus is late?', ['Walk home', 'Call a taxi', 'Wait all day'], 1, 'Write a solution', 'Write: “If I have time, I will ___.”', 'Choose the correct conditional.', ['If it rain, we stay.', 'If it rains, we will stay.', 'If it will rain, we stay.'], 1, 'Read a problem note', '“My phone is broken, so I will take it to a repair shop.”', 'Where will the phone go?', ['A library', 'A repair shop', 'A market'], 1, 'Explain a solution', 'Say: “If ___ happens, I will ___.”'),
    25: _makeDay('Opinions and preferences', 'opinion = نظر • prefer = ترجیح دادن • agree = موافق بودن • disagree = مخالف بودن • reason = دلیل', 'Because and although', 'Use because to give a reason. Use although to show contrast: Although it was cold, we went out.', 'Sharing an opinion', '“I prefer walking because it is healthy.”', 'Why does the speaker prefer walking?', ['It is healthy', 'It is expensive', 'It is difficult'], 0, 'Write your opinion', 'Write: “I think ___ because ___.”', 'Choose the correct connector.', ['I stayed home because I was ill.', 'I stayed home although I was ill because.', 'Because I was ill so.'], 0, 'Read two opinions', '“Although the film was long, I enjoyed it.”', 'Did the reader enjoy the film?', ['Yes', 'No', 'Not stated'], 0, 'Give an opinion', 'Say: “In my opinion, ___ because ___.”'),
    26: _makeDay('Work, goals and responsibilities', 'goal = هدف • responsibility = مسئولیت • deadline = مهلت • colleague = همکار • progress = پیشرفت', 'Must, have to and don’t have to', 'Use must/have to for necessity. Use don’t have to when something is not necessary.', 'At work', '“We have to finish the report today, but we don’t have to print it.”', 'What must they finish?', ['A report', 'A poster', 'A letter'], 0, 'Write about a responsibility', 'Write: “I have to ___ every day.”', 'Which means it is not necessary?', ['Must do it', 'Don’t have to do it', 'Have to do it'], 1, 'Read a work schedule', '“The team must arrive before nine.”', 'When must the team arrive?', ['After nine', 'Before nine', 'At noon'], 1, 'Talk about a goal', 'Say: “My goal is to ___.”'),
    27: _makeDay('News and important events', 'headline = سرخط خبر • report = گزارش • event = رویداد • local = محلی • announce = اعلام کردن', 'Passive voice: present simple', 'Use am/is/are + past participle when the action is more important than the doer: English is spoken here.', 'A local announcement', '“A new library is opened in the town every year.”', 'What is opened?', ['A library', 'A hospital', 'A station'], 0, 'Write a short report', 'Write: “The event is ___ every year.”', 'Choose the passive sentence.', ['People speak English here.', 'English is spoken here.', 'English speaking here.'], 1, 'Read a short news item', '“The road is closed today because of repairs.”', 'Why is the road closed?', ['A festival', 'Repairs', 'A race'], 1, 'Report an event', 'Say: “The event is held ___.”'),
    28: _makeDay('Review and real-life communication', 'review = مرور • confident = بااعتمادبه‌نفس • fluent = روان • explain = توضیح دادن • communicate = ارتباط برقرار کردن', 'Mixed grammar review', 'Review present, past, future, questions and connectors. Choose the tense that matches the time and meaning.', 'A full-day conversation', '“Yesterday I studied. Today I am practising. Tomorrow I will speak with a new friend.”', 'What will the speaker do tomorrow?', ['Study yesterday', 'Speak with a friend', 'Buy a ticket'], 1, 'Write a short personal paragraph', 'Write three connected sentences about yesterday, today and tomorrow.', 'Which sentence is correct?', ['Yesterday I go. Today I practise. Tomorrow I will speak.', 'Yesterday I went. Today I am practising. Tomorrow I will speak.', 'Yesterday I going. Today I practised tomorrow.'], 1, 'Read a learning reflection', '“I have learned new words, improved my grammar and practised speaking every day.”', 'What has the learner improved?', ['Grammar', 'Cooking', 'Driving'], 0, 'Give a short self-introduction', 'Say: “I am learning English. I can ___, and next I want to ___.”'),
  };

  static _Lesson _vocabularyLesson(String title, String vocabulary) {
    final entries = vocabulary.split(' • ');
    final parsed = entries.map((entry) {
      final parts = entry.split(' = ');
      return parts.length == 2 ? (word: parts[0].trim(), meaning: parts[1].trim()) : (word: entry.trim(), meaning: '');
    }).toList();
    final valid = parsed.where((entry) => entry.meaning.isNotEmpty).toList();
    final correct = valid.isEmpty ? 'review' : valid.first.word;
    final meaning = valid.isEmpty ? 'today’s vocabulary' : valid.first.meaning;
    final choices = <String>[correct, ...valid.skip(1).take(2).map((entry) => entry.word)];
    while (choices.length < 3) {
      choices.add('another word');
    }
    return _Lesson(
      title,
      'Learn and use today’s key words.',
      vocabulary,
      'Which English word means «$meaning»?',
      choices,
      0,
      'Review the words and make your own examples.',
    );
  }

  static Map<String, _Lesson> _makeDay(
    String vocabularyTitle, String vocabulary, String grammarTitle, String grammar,
    String listeningTitle, String listeningText, String listeningPrompt,
    List<String> listeningChoices, int listeningCorrect,
    String writingTitle, String writingText, String writingPrompt,
    List<String> writingChoices, int writingCorrect,
    String readingTitle, String readingText, String readingPrompt,
    List<String> readingChoices, int readingCorrect,
    String speakingTitle, String speakingText,
  ) => {
    'vocabulary': _vocabularyLesson(vocabularyTitle, vocabulary),
    'grammar': _Lesson(grammarTitle, 'Learn today’s grammar point and apply it.', grammar, 'Which statement best describes $grammarTitle?', [grammar, 'Use any verb form randomly.', 'Grammar has no patterns.'], 0, 'Use the rule in your own sentence.'),
    'listening': _Lesson(listeningTitle, 'Read the listening script carefully and answer.', 'Listening script: $listeningText', listeningPrompt, listeningChoices, listeningCorrect, 'Listen for the key detail. Play the listening script above, then answer.'),
    'writing': _Lesson(writingTitle, 'Practise writing with today’s language.', writingText, writingPrompt, writingChoices, writingCorrect, 'Write your own sentence using today’s pattern.'),
    'reading': _Lesson(readingTitle, 'Read and find the requested information.', readingText, readingPrompt, readingChoices, readingCorrect, 'Find the answer in the reading passage.'),
    'speaking': _Lesson(speakingTitle, 'Say the example aloud and practise clearly.', '$speakingText Use the microphone to practise saying this sentence aloud.', 'What should you do to practise speaking?', ['Say the example aloud and repeat it', 'Only look at the screen', 'Skip the practice'], 0, 'Repeat aloud three times; audio recording and pronunciation scoring will be added later.'),
  };


  /// Builds the daily test directly from the six lesson checks for that day.
  static List<DailyLessonQuestion> dailyQuestionsForDay(int day) {
    final lessons = day == 1 ? _lessons
        : day == 2 ? _dayTwoLessons
        : day == 3 ? _dayThreeLessons
        : day == 4 ? _dayFourLessons
        : day == 5 ? _dayFiveLessons
        : _additionalDays[day];
    if (lessons == null) return const [];
    const order = ['grammar', 'vocabulary', 'listening', 'reading', 'speaking', 'writing'];
    const points = [15, 15, 15, 15, 20, 20];
    return List.generate(order.length, (i) {
      final lesson = lessons[order[i]]!;
      return DailyLessonQuestion(
        category: order[i][0].toUpperCase() + order[i].substring(1),
        prompt: lesson.prompt,
        options: lesson.choices,
        correctIndex: lesson.correct,
        points: points[i],
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _tts.setStartHandler(() {
      if (mounted) setState(() => _isPlayingAudio = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _isPlayingAudio = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _isPlayingAudio = false);
    });
    _tts.setErrorHandler((message) {
      if (mounted) setState(() {
        _isPlayingAudio = false;
        _error = 'Audio error: $message';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final lessons = widget.day == 1 ? _lessons : widget.day == 2 ? _dayTwoLessons : widget.day == 3 ? _dayThreeLessons : widget.day == 4 ? _dayFourLessons : widget.day == 5 ? _dayFiveLessons : _additionalDays[widget.day];
    final lesson = lessons?[widget.activityId];
    if (lesson == null) {
      return Scaffold(appBar: AppBar(title: const Text('Lesson')), body: const Center(child: Text('This lesson is not available yet.')));
    }
    final skillLabel = widget.activityId[0].toUpperCase() + widget.activityId.substring(1);
    return Scaffold(
      appBar: AppBar(title: Text('Day ${widget.day} • Beginner')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8EEF6),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        'DAY ${widget.day}  •  $skillLabel',
                        style: const TextStyle(
                          color: Color(0xFF153A6B),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: .6,
                        ),
                      ),
                    ),
                    const Spacer(),
                    const Icon(Icons.school_outlined, color: Color(0xFF153A6B), size: 19),
                    const SizedBox(width: 6),
                    const Text('Beginner', style: TextStyle(color: Color(0xFF102B4E), fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  lesson.title,
                  style: const TextStyle(
                    color: Color(0xFF102B4E),
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 7),
                Text(lesson.goal, style: const TextStyle(color: Color(0xFF46566D), fontSize: 16, height: 1.45)),
                const SizedBox(height: 22),
                Card(
                  elevation: 0,
                  color: const Color(0xFFF5F8FC),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: Color(0xFFDCE5F0)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.auto_stories_outlined, color: Color(0xFF153A6B)),
                            SizedBox(width: 9),
                            Text('Learn', style: TextStyle(color: Color(0xFF153A6B), fontSize: 18, fontWeight: FontWeight.w800)),
                          ],
                        ),
                        const SizedBox(height: 13),
                        if (widget.activityId == 'vocabulary')
                          ..._buildVocabularyEntries(lesson.explanation)
                        else
                          Text(lesson.explanation, style: const TextStyle(color: Color(0xFF26364A), height: 1.7, fontSize: 15)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                if (widget.activityId == 'listening' || widget.activityId == 'speaking' || widget.activityId == 'vocabulary') ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _isPlayingAudio ? _stopLessonAudio : () => _playLessonAudio(lesson),
                      icon: Icon(_isPlayingAudio ? Icons.stop_circle_outlined : Icons.volume_up_rounded),
                      label: Text(_isPlayingAudio ? 'Stop audio' : widget.activityId == 'listening' ? 'Play listening audio' : widget.activityId == 'vocabulary' ? 'Hear vocabulary' : 'Hear an example'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (widget.activityId == 'speaking') ...[
                  const Text(
                    'Speaking practice',
                    style: TextStyle(color: Color(0xFF102B4E), fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Read the example, then tap the microphone and say it in English. You do not need to type.',
                    style: TextStyle(color: Color(0xFF26364A), height: 1.5),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF5FC),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      lesson.explanation,
                      style: const TextStyle(fontSize: 17, height: 1.6, color: Color(0xFF102B4E), fontWeight: FontWeight.w600),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: FilledButton.icon(
                      onPressed: _saving ? null : (_isListening ? _stopSpeaking : _startSpeaking),
                      icon: Icon(_isListening ? Icons.stop_circle_outlined : Icons.mic),
                      label: Text(_isListening ? 'Stop speaking' : 'Start speaking'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _isListening ? Colors.red.shade700 : const Color(0xFF153A6B),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _isListening ? 'Listening… Speak clearly in English.' : 'Tap the microphone when you are ready.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _isListening ? Colors.red.shade700 : Colors.grey.shade700),
                  ),
                  if (_spokenWords.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const Text('What we heard:', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF153A6B))),
                    const SizedBox(height: 6),
                    Text(_spokenWords, style: const TextStyle(fontSize: 16, height: 1.5)),
                    const SizedBox(height: 10),
                    Text(
                      'Target words matched: ${_speakingMatchCount(lesson)} / ${_speakingTargetWords(lesson).length}',
                      style: const TextStyle(color: Color(0xFF153A6B), fontWeight: FontWeight.w700),
                    ),
                    if (_missingSpeakingWords(lesson).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          'Try these words again: ${_missingSpeakingWords(lesson).join(', ')}',
                          style: const TextStyle(color: Color(0xFF8B5E16), height: 1.4),
                        ),
                      ),
                    const Text(
                      'This compares recognized words only; it is not a pronunciation or accent score.',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ] else if (widget.activityId == 'writing') ...[
                  const Text(
                    'Your turn to write',
                    style: TextStyle(color: Color(0xFF102B4E), fontSize: 21, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  const Text('Write a short introduction about yourself using the pattern in the lesson above.', style: TextStyle(color: Color(0xFF26364A), fontWeight: FontWeight.w600, height: 1.5)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _writingController,
                    minLines: 3,
                    maxLines: 5,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: 'Write your answer in English…',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onChanged: (_) => setState(() => _error = null),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _checkingWriting ? null : () => _getWritingFeedback(lesson),
                      icon: _checkingWriting
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.auto_awesome_rounded),
                      label: Text(_checkingWriting ? 'Checking your writing…' : 'Get AI writing feedback'),
                    ),
                  ),
                  if (_writingFeedback != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: const Color(0xFFEFF5FC), borderRadius: BorderRadius.circular(14)),
                      child: SelectableText(_writingFeedback!, style: const TextStyle(height: 1.5)),
                    ),
                  ],
                  const SizedBox(height: 8),
                  const Text('Basic completion check: use at least four words, a capital letter and ending punctuation. The AI feedback button checks grammar and clarity.', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ] else ...[
                const Text(
                  'Quick check',
                  style: TextStyle(color: Color(0xFF102B4E), fontSize: 21, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(lesson.prompt, style: const TextStyle(color: Color(0xFF26364A), fontWeight: FontWeight.w600, height: 1.5)),
                const SizedBox(height: 12),
                RadioGroup<int>(
                  groupValue: _answer,
                  onChanged: (value) {
                    if (!_saving) setState(() => _answer = value);
                  },
                  child: Column(
                    children: [
                      for (var i = 0; i < lesson.choices.length; i++)
                        Card(
                          margin: const EdgeInsets.only(bottom: 9),
                          elevation: 0,
                          color: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: _answer == i ? const Color(0xFF153A6B) : const Color(0xFFDCE5F0),
                              width: _answer == i ? 1.5 : 1,
                            ),
                          ),
                          child: RadioListTile<int>(
                            key: ValueKey('lesson-choice-$i'),
                            activeColor: const Color(0xFF153A6B),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                            value: i,
                            title: Text(lesson.choices[i], style: const TextStyle(color: Color(0xFF26364A))),
                          ),
                        ),
                    ],
                  ),
                ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(_error!, style: const TextStyle(color: Colors.red)),
                  ),
                const SizedBox(height: 18),
                const Text(
                  'A correct answer is required to save this activity as complete.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
                const SizedBox(height: 16),
                      ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: SizedBox(
            height: 52,
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving || (widget.activityId == 'speaking' ? _spokenWords.trim().isEmpty : widget.activityId == 'writing' ? false : _answer == null) ? null : () => _finish(lesson),
              icon: Icon(_saving ? Icons.hourglass_top : Icons.check_circle_outline),
              label: Text(_saving ? 'Saving…' : widget.activityId == 'speaking' ? 'Complete speaking practice' : 'Check answer and complete lesson'),
            ),
          ),
        ),
      ),
    );
  }


  List<String> _normalizedWords(String value) => RegExp(r"[a-z']+")
      .allMatches(value.toLowerCase())
      .map((match) => match.group(0)!)
      .toList();

  List<String> _speakingTargetWords(_Lesson lesson) =>
      _normalizedWords(_spokenLessonText(lesson).replaceAll('your name', '').replaceAll('your city', ''));

  int _speakingMatchCount(_Lesson lesson) {
    final heard = _normalizedWords(_spokenWords).toSet();
    return _speakingTargetWords(lesson).where(heard.contains).length;
  }

  List<String> _missingSpeakingWords(_Lesson lesson) {
    final heard = _normalizedWords(_spokenWords).toSet();
    return _speakingTargetWords(lesson).where((word) => !heard.contains(word)).toSet().toList();
  }

  List<Widget> _buildVocabularyEntries(String content) {
    return content.split('•').map((entry) {
      final parts = entry.split('=');
      final word = parts.first.trim();
      final meaning = parts.length > 1 ? parts.sublist(1).join('=').trim() : '';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          children: [
            Expanded(
              child: Text(word, style: const TextStyle(color: Color(0xFF153A6B), fontWeight: FontWeight.w800, fontSize: 16)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(meaning, textAlign: TextAlign.end, style: const TextStyle(color: Color(0xFF46566D), fontSize: 15)),
            ),
          ],
        ),
      );
    }).toList();
  }

  String _spokenLessonText(_Lesson lesson) {
    if (widget.activityId == 'vocabulary') {
      return lesson.explanation
          .split('•')
          .map((entry) => entry.split('=').first.trim())
          .where((word) => word.isNotEmpty)
          .join(', ');
    }
    final quoted = RegExp("[“\\\"]([^”\\\"]+)[”\\\"]").firstMatch(lesson.explanation);
    if (quoted != null) {
      var phrase = quoted.group(1)!;
      if (widget.activityId == 'speaking') {
        phrase = phrase.replaceFirst('___', 'your name').replaceFirst('___', 'your city');
      } else {
        phrase = phrase.replaceAll('___', 'your name');
      }
      return phrase;
    }
    return lesson.explanation
        .replaceAll(RegExp(r'^(Practice transcript|Text transcript|Listening script)[^:]*:\s*', caseSensitive: false), '')
        .replaceAll('___', 'your name');
  }

  Future<void> _playLessonAudio(_Lesson lesson) async {
    if (_isPlayingAudio) return;
    final text = _spokenLessonText(lesson).trim();
    if (text.isEmpty) {
      setState(() => _error = 'There is no lesson text available to play.');
      return;
    }
    setState(() { _error = null; _isPlayingAudio = true; });
    try {
      await _tts.stop();
      await _tts.setLanguage('en-US');
      final prefs = await SharedPreferences.getInstance();
      final rate = prefs.getDouble('english_master_voice_rate') ?? 0.42;
      await _tts.setSpeechRate(rate.clamp(0.25, 0.65).toDouble());
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      final result = await _tts.speak(text);
      if (result == 0 && mounted) {
        setState(() {
          _isPlayingAudio = false;
          _error = 'The device could not start audio. Check media volume and browser sound permission.';
        });
      }
    } catch (_) {
      if (mounted) setState(() {
        _isPlayingAudio = false;
        _error = 'Audio playback failed. Check device/browser sound permission and try again.';
      });
    } finally {
      if (mounted) setState(() => _isPlayingAudio = false);
    }
  }

  Future<void> _stopLessonAudio() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Keep the lesson usable if the platform cannot stop its speech engine.
    }
    if (mounted) setState(() => _isPlayingAudio = false);
  }

  Future<void> _startSpeaking() async {
    setState(() { _error = null; _spokenWords = ''; });
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted) setState(() => _isListening = status == 'listening');
        },
        onError: (error) {
          if (mounted) setState(() { _isListening = false; _error = 'Speech recognition error: ${error.errorMsg}'; });
        },
      );
      if (!mounted) return;
      if (!available) {
        setState(() => _error = 'Speech recognition is unavailable. Allow microphone access and try Chrome or another supported browser.');
        return;
      }
      setState(() => _isListening = true);
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          if (mounted) setState(() => _spokenWords = result.recognizedWords);
        },
        localeId: 'en_US',
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 4),
      );
    } catch (_) {
      if (mounted) setState(() { _isListening = false; _error = 'Could not start the microphone. Check browser microphone permission.'; });
    }
  }

  Future<void> _stopSpeaking() async {
    await _speech.stop();
    if (mounted) setState(() => _isListening = false);
  }

  @override
  void dispose() {
    _speech.stop();
    if (_isPlayingAudio) _tts.stop();
    _writingController.dispose();
    super.dispose();
  }

  Future<void> _getWritingFeedback(_Lesson lesson) async {
    final text = _writingController.text.trim();
    if (text.isEmpty || _checkingWriting) return;
    setState(() { _checkingWriting = true; _writingFeedback = null; _error = null; });
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'reviewEnglishWriting',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 45)),
      );
      final response = await callable.call(<String, dynamic>{
        'text': text,
        'task': lesson.goal,
      });
      final data = response.data;
      final feedback = data is Map && data['feedback'] is String ? data['feedback'] as String : '';
      if (!mounted) return;
      setState(() => _writingFeedback = feedback.isEmpty ? 'No feedback was returned. Please try again.' : feedback);
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(() => _error = error.code == 'failed-precondition'
          ? 'Writing AI is not configured on the server yet.'
          : error.code == 'unauthenticated'
              ? 'Please sign in again to use AI writing feedback.'
              : 'Could not reach the writing tutor. Please try again.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Something went wrong while checking your writing.');
    } finally {
      if (mounted) setState(() => _checkingWriting = false);
    }
  }

  bool get _isWritingResponseAcceptable {
    final value = _writingController.text.trim();
    final words = value.split(RegExp(r'\s+')).where((word) => word.isNotEmpty).toList();
    // This is a local format check, not AI grammar correction.
    return words.length >= 4 &&
        RegExp(r'^[A-Z]').hasMatch(value) &&
        RegExp(r'[.!?]$').hasMatch(value);
  }

  Future<void> _finish(_Lesson lesson) async {
    if (widget.activityId != 'writing' &&
        widget.activityId != 'speaking' &&
        _answer == null) {
      setState(() => _error = 'Choose an answer before continuing.');
      return;
    }
    if (widget.activityId == 'writing' && !_isWritingResponseAcceptable) {
      setState(() => _error = 'Write at least four words, start with a capital letter, and finish with punctuation.');
      return;
    }
    final isCorrect = widget.activityId == 'speaking'
        ? _spokenWords.trim().isNotEmpty
        : widget.activityId == 'writing'
            ? _isWritingResponseAcceptable
            : _answer == lesson.correct;
    if (!isCorrect) {
      if (widget.activityId == 'speaking') {
        setState(() => _error = 'Please speak first, then complete the practice.');
        return;
      }
      try {
        final repository = widget.progressRepository ?? await LearningProgressStore.open(userKey: widget.userKey);
        await repository.recordWrongAnswer(
          skill: LearningSkill.values.byName(widget.activityId),
          day: widget.day, activityId: widget.activityId, prompt: lesson.prompt,
          selectedAnswer: widget.activityId == 'writing' ? _writingController.text.trim() : lesson.choices[_answer!],
          correctAnswer: widget.activityId == 'writing' ? 'A complete sentence with a capital letter and ending punctuation' : lesson.choices[lesson.correct],
        );
      } catch (_) {
        // A failed review-history write must not hide the incorrect-answer feedback.
      }
      if (widget.useCloudWallet) {
        try {
          final updatedWallet = await FirebaseWalletRepository.open().spendHeart();
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('One heart used. ${updatedWallet.hearts}/5 hearts remain.')),
          );
        } on FirebaseFunctionsException catch (error) {
          if (!mounted) return;
          setState(() => _error = error.code == 'failed-precondition'
              ? 'No hearts left. Visit the Lion’s Reward Shop to restore one.'
              : 'Could not update your cloud hearts. Please try again.');
          return;
        } catch (_) {
          if (!mounted) return;
          setState(() => _error = 'Could not update your cloud hearts. Please try again.');
          return;
        }
      }
      if (!mounted) return;
      setState(() => _error = 'Not quite. Your answer was saved to Mistake review. Try again.');
      return;
    }
    setState(() { _saving = true; _error = null; });
    try {
      final repository = widget.progressRepository ??
          await LearningProgressStore.open(userKey: widget.userKey);
      await repository.markActivityComplete(widget.day, widget.activityId);
      // Progress completion is authoritative; an optional XP-storage issue
      // must not make a successfully saved lesson look incomplete.
      try {
        final game = await GamificationStore.open(userKey: widget.userKey);
        await game.awardActivity(day: widget.day, activityId: widget.activityId);
      } catch (_) {
        // Keep the completed lesson even if the local gamification store fails.
      }
      if (!mounted) return;
      widget.onCompleted?.call();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.activityId == 'speaking' ? '${lesson.title} completed. Your spoken response was recognized.' : '${lesson.title} completed. ${lesson.note}')));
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

/// Public read-only question data shared with the daily test screen.
class DailyLessonQuestion {
  const DailyLessonQuestion({
    required this.category,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.points,
  });
  final String category;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final int points;
}
