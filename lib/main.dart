import 'dart:convert';
import 'package:flutter/material.dart';
import 'speaking_text_metrics.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'firebase_options.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const EnglishMasterAI());
}

class EnglishMasterAI extends StatelessWidget {
  const EnglishMasterAI({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'English Master Speaking',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF071426),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF4D9BFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF12345A),
        ),
        useMaterial3: true,
      ),
      home: const SpeakingHome(),
    );
  }
}

class SpeakingHome extends StatefulWidget {
  const SpeakingHome({super.key});

  @override
  State<SpeakingHome> createState() => _SpeakingHomeState();
}

class _SpeakingHomeState extends State<SpeakingHome> {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _speech = SpeechToText();
  final TextEditingController _transcriptController = TextEditingController();
  final List<_Prompt> _prompts = const [
    _Prompt('Introduce yourself', 'Beginner', 'Introduce yourself in 3–5 sentences.',
      'Hello! My name is Alex. I live in a small city. I enjoy learning English because it helps me connect with people.',
      'Say your name, where you live, and one thing you enjoy.'),
    _Prompt('Talk about your day', 'Beginner', 'Describe what you usually do during the day.',
      'I usually wake up early. I have breakfast and then start my work. In the evening, I relax and spend time with my family.',
      'Use present simple verbs such as wake up, work, study, and relax.'),
    _Prompt('Describe your favourite place', 'Intermediate', 'Describe a place you enjoy visiting and explain why.',
      'My favourite place is a quiet park near my home. It has tall trees and a beautiful lake. I go there when I need to relax.',
      'Describe what it looks like and how you feel when you are there.'),
    _Prompt('Share an opinion', 'Intermediate', 'Do you think learning a language is easier online? Explain your opinion.',
      'I think online language learning is convenient because students can practise anywhere. However, speaking with other people is also important.',
      'Give your opinion, one reason, and an example.'),
    _Prompt('At a restaurant', 'Beginner', 'You are ordering dinner. Ask about a dish, choose a meal, and request the bill.',
      'Good evening. Could I see the menu, please? What do you recommend? I would like the grilled chicken, please. Could I have the bill?',
      'Practise polite requests: Could I…? I would like… and Can I have…?'),
    _Prompt('At the airport', 'Intermediate', 'You are checking in for a flight. Explain your destination and ask about your gate.',
      'Hello. I am flying to London. Could you tell me where the check-in desk is? Is my flight on time? Which gate should I go to?',
      'Ask clear questions and use polite expressions when speaking to staff.'),
    _Prompt('Job interview', 'Intermediate', 'Answer: Tell me about yourself and why you are interested in this job.',
      'I am a motivated and reliable person. I enjoy learning new skills and working with a team. I am interested in this position because it matches my experience and goals.',
      'Structure your answer: your strengths, a relevant example, and why the role interests you.'),
    _Prompt('Make a phone call', 'Intermediate', 'Call a clinic and ask to make an appointment.',
      'Hello, I would like to make an appointment, please. Do you have any availability on Thursday afternoon? Thank you for your help.',
      'Speak slowly, state your request, and confirm the important details.'),
    _Prompt('Tell a short story', 'Upper-intermediate', 'Describe an unexpected experience and explain what you learned.',
      'Last week, I missed my bus and had to find another way to get to work. At first, I felt stressed, but a kind stranger helped me. I learned to stay calm and ask for help.',
      'Use past-tense verbs and connect events with first, then, and finally.'),
  ];

  int _index = 0;
  bool _speechReady = false;
  bool _listening = false;
  bool _playing = false;
  String _transcript = '';
  String? _message;
  bool _error = false;
  bool _reviewing = false;
  String? _aiFeedback;
  String? _aiError;
  bool _chatBusy = false;
  String? _chatError;
  bool _sessionReviewing = false;
  String? _sessionReport;
  List<Map<String, String>> _savedSessions = [];
  bool _showAllSessions = false;
  bool _historyLoading = true;
  final TextEditingController _historySearchController = TextEditingController();
  String _historyQuery = '';
  bool _favoritesOnly = false;
  String _historySort = 'Newest';

  List<Map<String, String>> get _filteredSessions {
    final query = _historyQuery.trim().toLowerCase();
    final matches = _savedSessions.where((session) {
      final searchable = '${session['topic'] ?? ''} ${session['report'] ?? ''} ${session['date'] ?? ''}'.toLowerCase();
      final matchesQuery = query.isEmpty || searchable.contains(query);
      final matchesFavorite = !_favoritesOnly || session['favorite'] == 'true';
      return matchesQuery && matchesFavorite;
    }).toList();
    matches.sort((a, b) {
      final aPinned = a['favorite'] == 'true';
      final bPinned = b['favorite'] == 'true';
      if (aPinned != bPinned) return aPinned ? -1 : 1;
      if (_historySort == 'Most words') {
        return (int.tryParse(b['words'] ?? '') ?? 0)
            .compareTo(int.tryParse(a['words'] ?? '') ?? 0);
      }
      if (_historySort == 'Topic A–Z') {
        return (a['topic'] ?? '').toLowerCase()
            .compareTo((b['topic'] ?? '').toLowerCase());
      }
      return (DateTime.tryParse(b['date'] ?? '') ?? DateTime(1970))
          .compareTo(DateTime.tryParse(a['date'] ?? '') ?? DateTime(1970));
    });
    return matches;
  }
  final List<String> _conversationHistory = [];
  _Prompt get _prompt => _prompts[_index];

  int get _totalSavedWords => _savedSessions.fold<int>(
        0, (sum, session) => sum + (int.tryParse(session['words'] ?? '') ?? 0));

  int get _sessionsThisWeek {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return _savedSessions.where((session) {
      final date = DateTime.tryParse(session['date'] ?? '');
      return date != null && !date.isBefore(cutoff);
    }).length;
  }

  int get _todayPracticeSeconds {
    final now = DateTime.now();
    final words = _savedSessions.where((session) {
      final date = DateTime.tryParse(session['date'] ?? '');
      return date != null &&
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    }).fold<int>(
      0, (sum, session) => sum + (int.tryParse(session['words'] ?? '') ?? 0));
    return (words / 120 * 60).round();
  }

  int _dailyGoalMinutes = 10;
  double get _dailyGoalProgress =>
      (_todayPracticeSeconds / (_dailyGoalMinutes * 60)).clamp(0.0, 1.0);

  int get _practiceStreakDays {
    final practicedDays = _savedSessions
        .map((session) => DateTime.tryParse(session['date'] ?? ''))
        .whereType<DateTime>()
        .map((date) => '${date.year}-${date.month}-${date.day}')
        .toSet();
    DateTime cursor = DateTime.now();
    String key(DateTime date) => '${date.year}-${date.month}-${date.day}';
    if (!practicedDays.contains(key(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!practicedDays.contains(key(cursor))) return 0;
    }
    var streak = 0;
    while (practicedDays.contains(key(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int get _nextStreakMilestone {
    for (final milestone in [3, 7, 14, 30]) {
      if (_practiceStreakDays < milestone) return milestone;
    }
    return 30;
  }

  int get _averageWordsPerSession =>
      _savedSessions.isEmpty ? 0 : (_totalSavedWords / _savedSessions.length).round();

  int get _totalEstimatedPracticeMinutes => (_totalSavedWords / 120).round();

  int get _bestSessionWords => _savedSessions.fold<int>(
      0, (best, session) {
        final words = int.tryParse(session['words'] ?? '') ?? 0;
        return words > best ? words : best;
      });

  int get _longestPracticeStreak {
    final dates = _savedSessions
        .map((session) => DateTime.tryParse(session['date'] ?? ''))
        .whereType<DateTime>()
        .map((date) => DateTime(date.year, date.month, date.day))
        .toSet()
        .toList()
      ..sort((a, b) => a.compareTo(b));
    if (dates.isEmpty) return 0;
    var best = 1;
    var current = 1;
    for (var i = 1; i < dates.length; i++) {
      if (dates[i].difference(dates[i - 1]).inDays == 1) {
        current++;
        if (current > best) best = current;
      } else {
        current = 1;
      }
    }
    return best;
  }

  List<int> get _monthlyWordTotals {
    final today = DateTime.now();
    final end = DateTime(today.year, today.month, today.day);
    final start = end.subtract(const Duration(days: 27));
    return List<int>.generate(4, (week) {
      final bucketStart = start.add(Duration(days: week * 7));
      final bucketEnd = bucketStart.add(const Duration(days: 7));
      return _savedSessions.where((session) {
        final date = DateTime.tryParse(session['date'] ?? '');
        if (date == null) return false;
        final day = DateTime(date.year, date.month, date.day);
        return !day.isBefore(bucketStart) && day.isBefore(bucketEnd);
      }).fold<int>(
        0, (sum, session) => sum + (int.tryParse(session['words'] ?? '') ?? 0));
    });
  }

  List<int> get _weeklyWordTotals {
    final today = DateTime.now();
    return List<int>.generate(7, (index) {
      final day = DateTime(today.year, today.month, today.day)
          .subtract(Duration(days: 6 - index));
      return _savedSessions.where((session) {
        final date = DateTime.tryParse(session['date'] ?? '');
        return date != null &&
            date.year == day.year &&
            date.month == day.month &&
            date.day == day.day;
      }).fold<int>(
        0, (sum, session) => sum + (int.tryParse(session['words'] ?? '') ?? 0));
    });
  }

  int get _fillerWordCount {
    return SpeakingTextMetrics.countFillers(_transcript);
  }

  void _resetAttempt() {
    if (_listening) _speech.stop();
    setState(() {
      _transcript = '';
      _listening = false;
      _aiFeedback = null;
      _aiError = null;
      _chatError = null;
      _sessionReport = null;
      _conversationHistory.clear();
      _message = null;
      _error = false;
    });
  }

  Future<void> _continueConversation() async {
    final transcript = _transcript.trim();
    if (transcript.isEmpty || _chatBusy) return;
    setState(() {
      _chatBusy = true;
      _chatError = null;
    });
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      final callable = FirebaseFunctions.instance.httpsCallable('continueSpeakingConversation');
      final result = await callable.call({
        'transcript': transcript,
        'topic': _prompt.title,
        'level': _prompt.level,
        'turnCount': _conversationHistory.length ~/ 2,
        'history': _conversationHistory,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final reply = data['reply'] as String? ?? '';
      if (reply.isEmpty) throw StateError('Empty conversation reply');
      if (!mounted) return;
      setState(() {
        _sessionReport = null;
        _conversationHistory.add(transcript);
        _conversationHistory.add(reply);
        _transcript = '';
        _aiFeedback = null;
        _aiError = null;
      });
      try {
        await _tts.stop();
        await _tts.speak(reply);
      } catch (_) {
        // Text remains visible even if browser speech synthesis is unavailable.
      }
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(() {
        _chatError = error.code == 'failed-precondition'
            ? 'AI conversation is not configured yet. The administrator must deploy the Firebase function and configure Gemini.'
            : error.message ?? 'The conversation could not continue. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _chatError = 'Could not connect to the conversation coach. Please try again.');
    } finally {
      if (mounted) setState(() => _chatBusy = false);
    }
  }

  Future<void> _finishSession() async {
    if (_sessionReviewing || _conversationHistory.isEmpty) return;
    final learnerTurns = <String>[
      for (int i = 0; i < _conversationHistory.length; i += 2)
        _conversationHistory[i],
      if (_transcript.trim().isNotEmpty) _transcript.trim(),
    ];
    final combined = learnerTurns.join('\n');
    final submitted = combined.length > 2500
        ? combined.substring(combined.length - 2500)
        : combined;
    final wordCount = SpeakingTextMetrics.countWords(learnerTurns.join(' '));
    setState(() {
      _sessionReviewing = true;
      _sessionReport = null;
      _chatError = null;
    });
    try {
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      final callable = FirebaseFunctions.instance.httpsCallable('reviewSpeakingResponse');
      final result = await callable.call({
        'transcript': submitted,
        'prompt': 'End-of-session review for: ${_prompt.title}. Review the learner turns together.',
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      final feedback = data['feedback'] as String? ?? 'No feedback was returned.';
      if (!mounted) return;
      final report = 'SESSION SUMMARY\n'
          'Learner turns: ${learnerTurns.length}  ·  Words: $wordCount  ·  Estimated speaking time: ${SpeakingTextMetrics.estimatedSeconds(wordCount)} sec\n\n'
          '$feedback\n\n'
          'Note: This report is based on speech-to-text transcripts, not an audio or pronunciation assessment.';
      await _saveSession({
        'topic': _prompt.title,
        'date': DateTime.now().toIso8601String(),
        'turns': learnerTurns.length.toString(),
        'words': wordCount.toString(),
        'report': report,
      });
      if (!mounted) return;
      setState(() => _sessionReport = report);
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(() => _chatError = error.message ?? 'Could not create the session report.');
    } catch (_) {
      if (!mounted) return;
      setState(() => _chatError = 'Could not create the session report. Please try again.');
    } finally {
      if (mounted) setState(() => _sessionReviewing = false);
    }
  }

  Future<void> _reviewSpeaking() async {
    final transcript = _transcript.trim();
    if (transcript.isEmpty || _reviewing) return;
    setState(() {
      _reviewing = true;
      _aiFeedback = null;
      _aiError = null;
    });
    try {
      // An anonymous Firebase account gives the callable a stable, private UID.
      if (FirebaseAuth.instance.currentUser == null) {
        await FirebaseAuth.instance.signInAnonymously();
      }
      final callable = FirebaseFunctions.instance.httpsCallable('reviewSpeakingResponse');
      final result = await callable.call({
        'transcript': transcript,
        'prompt': _prompt.instruction,
      });
      final data = Map<String, dynamic>.from(result.data as Map);
      if (!mounted) return;
      setState(() => _aiFeedback = data['feedback'] as String? ?? 'No feedback was returned.');
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      setState(() {
        _aiError = error.code == 'unauthenticated'
            ? 'Sign-in is required. Please try again.'
            : error.code == 'failed-precondition'
                ? 'AI feedback is not configured yet. The site administrator must configure the Gemini secret and deploy the function.'
                : error.message ?? 'AI review failed. Please try again.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _aiError = 'Could not connect to the AI coach. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _reviewing = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _prepareSpeech();
    _loadSessionHistory();
  }

  Future<void> _loadSessionHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _dailyGoalMinutes = (prefs.getInt('speaking_daily_goal_minutes') ?? 10).clamp(5, 30).toInt();
      final raw = prefs.getString('speaking_session_history_v1');
      if (raw != null) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _savedSessions = decoded
            .whereType<Map>()
            .map((item) => item.map((key, value) => MapEntry(key.toString(), value.toString())))
            .toList();
      }
    } catch (_) {
      _savedSessions = [];
    }
    if (mounted) setState(() => _historyLoading = false);
  }

  Future<void> _saveDailyGoal(int minutes) async {
    final safeMinutes = minutes.clamp(5, 30).toInt();
    setState(() => _dailyGoalMinutes = safeMinutes);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('speaking_daily_goal_minutes', safeMinutes);
  }

  Future<void> _copySessionReport(String report) async {
    if (report.trim().isEmpty) return;
    await Clipboard.setData(ClipboardData(text: report));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Session report copied to clipboard.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _copyProgressExport() async {
    if (_savedSessions.isEmpty) return;
    String csvCell(String? value) => SpeakingTextMetrics.csvCell(value);

    final rows = <String>[
      'Date,Topic,Turns,Words,Report',
      for (final session in _savedSessions)
        [
          csvCell(session['date']),
          csvCell(session['topic']),
          csvCell(session['turns']),
          csvCell(session['words']),
          csvCell(session['report']),
        ].join(','),
    ];
    await Clipboard.setData(ClipboardData(text: rows.join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_savedSessions.length} session(s) copied as CSV.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _saveSession(Map<String, String> session) async {
    final updated = [session, ..._savedSessions].take(30).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('speaking_session_history_v1', jsonEncode(updated));
    if (mounted) setState(() => _savedSessions = updated);
  }

  Future<void> _clearSessionHistory() async {
    if (_savedSessions.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF10243A),
        title: const Text('Clear all practice history?'),
        content: const Text('All saved sessions, reports and progress based on this history will be removed from this browser. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFFF8F8F)),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('speaking_session_history_v1');
    if (!mounted) return;
    setState(() {
      _savedSessions = [];
      _showAllSessions = false;
      _historyQuery = '';
      _historySearchController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Practice history cleared.')),
    );
  }

  Future<void> _toggleSessionFavorite(Map<String, String> session) async {
    final index = _savedSessions.indexOf(session);
    if (index < 0) return;
    final updated = _savedSessions.map((item) => Map<String, String>.from(item)).toList();
    final current = updated[index]['favorite'] == 'true';
    updated[index]['favorite'] = current ? 'false' : 'true';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('speaking_session_history_v1', jsonEncode(updated));
    if (mounted) setState(() => _savedSessions = updated);
  }

  Future<void> _deleteSession(Map<String, String> session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF10243A),
        title: const Text('Delete this session?'),
        content: const Text('This session and its saved report will be removed from this browser. This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: const Color(0xFFFF8F8F)),
            child: const Text('Delete session'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final updated = List<Map<String, String>>.from(_savedSessions)..remove(session);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('speaking_session_history_v1', jsonEncode(updated));
    if (!mounted) return;
    setState(() {
      _savedSessions = updated;
      if (_savedSessions.length <= 5) _showAllSessions = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Session deleted.'), duration: Duration(seconds: 2)),
    );
  }

  Future<void> _prepareSpeech() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1);
      await _tts.setPitch(1);
    } catch (_) {}
    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() => _listening = status == 'listening');
        },
        onError: (failure) {
          if (!mounted) return;
          setState(() {
            _listening = false;
            _error = true;
            _message = _micError(failure.errorMsg);
          });
        },
      );
      if (mounted) setState(() => _speechReady = available);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = 'Microphone access is unavailable. Allow microphone permission and use this website over HTTPS.';
        });
      }
    }
  }

  String _micError(String value) {
    final error = value.toLowerCase();
    if (error.contains('permission') || error.contains('not-allowed')) {
      return 'Microphone permission was denied. Allow microphone access in your browser settings.';
    }
    if (error.contains('network')) {
      return 'Speech recognition could not connect. Check your internet connection and try again.';
    }
    return 'Speech recognition stopped: $value';
  }

  Future<void> _playSample() async {
    if (_playing) {
      try { await _tts.stop(); } catch (_) {}
      if (mounted) setState(() => _playing = false);
      return;
    }
    setState(() { _playing = true; _message = null; _error = false; });
    try {
      await _tts.stop();
      await _tts.speak(_prompt.sample);
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _message = 'Audio could not play. Check your browser sound settings and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      await _speech.stop();
      if (mounted) setState(() => _listening = false);
      return;
    }
    setState(() { _transcript = ''; _aiFeedback = null; _aiError = null; _chatError = null; _message = null; _error = false; });
    try {
      if (!_speechReady) {
        final available = await _speech.initialize(
          onStatus: (status) {
            if (mounted) setState(() => _listening = status == 'listening');
          },
          onError: (failure) {
            if (mounted) {
              setState(() {
                _listening = false;
                _error = true;
                _message = _micError(failure.errorMsg);
              });
            }
          },
        );
        if (!available) {
          setState(() {
            _error = true;
            _message = 'Speech recognition is not supported or microphone permission is blocked. Try Google Chrome over HTTPS.';
          });
          return;
        }
        _speechReady = true;
      }
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          if (mounted) setState(() {
            _transcript = result.recognizedWords;
            _transcriptController.text = _transcript;
            _transcriptController.selection = TextSelection.collapsed(offset: _transcript.length);
          });
        },
        localeId: 'en_US',
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 5),
      );
      if (mounted) setState(() => _listening = true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _listening = false;
          _error = true;
          _message = 'Could not start the microphone. Check browser permission and try again.';
        });
      }
    }
  }

  void _changePrompt(int delta) {
    if (_listening) _speech.stop();
    if (_playing) _tts.stop();
    setState(() {
      _index = (_index + delta + _prompts.length) % _prompts.length;
      _transcript = '';
      _aiFeedback = null;
      _aiError = null;
      _chatError = null;
      _conversationHistory.clear();
      _sessionReport = null;
      _listening = false;
      _playing = false;
      _message = null;
      _error = false;
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    _transcriptController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 640;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D2A4D), Color(0xFF071426), Color(0xFF050E1B)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: compact ? 18 : 32, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(children: [
                      Container(
                        width: 46, height: 46,
                        decoration: BoxDecoration(color: const Color(0xFF1C4B7D), borderRadius: BorderRadius.circular(15)),
                        child: const Icon(Icons.record_voice_over_rounded, color: Color(0xFFB9DCFF), size: 25),
                      ),
                      const SizedBox(width: 13),
                      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('ENGLISH MASTER', style: TextStyle(fontSize: 12, letterSpacing: 2.2, fontWeight: FontWeight.w800, color: Color(0xFF83BFFF))),
                        SizedBox(height: 3),
                        Text('Speaking Studio', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      ])),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: const Color(0xFF12345A), borderRadius: BorderRadius.circular(30)),
                        child: Text('\${_index + 1} / \${_prompts.length}', style: const TextStyle(color: Color(0xFFB9DCFF), fontWeight: FontWeight.w700)),
                      ),
                    ]),
                    const SizedBox(height: 34),
                    const Text('YOUR DAILY SPEAKING PRACTICE', style: TextStyle(color: Color(0xFF83BFFF), fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Text(_prompt.title, style: TextStyle(fontSize: compact ? 31 : 40, fontWeight: FontWeight.w800, letterSpacing: -1)),
                    const SizedBox(height: 10),
                    Text(_prompt.instruction, style: const TextStyle(color: Color(0xFFB8C9DC), fontSize: 16, height: 1.5)),
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF102B4B),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFF2A527D)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const Icon(Icons.lightbulb_outline_rounded, color: Color(0xFF8BC5FF), size: 20),
                          const SizedBox(width: 8),
                          const Text('SPEAKING TIP', style: TextStyle(color: Color(0xFF8BC5FF), fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.5)),
                          const Spacer(),
                          Text('${_prompt.level.toUpperCase()} · ADAPTIVE', style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 12),
                        Text(_prompt.tip, style: const TextStyle(fontSize: 15, height: 1.55, color: Color(0xFFE1ECF8))),
                        const SizedBox(height: 22),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(color: const Color(0xFF081B31), borderRadius: BorderRadius.circular(17)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('SAMPLE ANSWER', style: TextStyle(color: Color(0xFF80B9F2), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 10),
                            Text(_prompt.sample, style: const TextStyle(fontSize: 16, height: 1.7, color: Color(0xFFF0F6FD))),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _playSample,
                              icon: Icon(_playing ? Icons.stop_rounded : Icons.volume_up_rounded),
                              label: Text(_playing ? 'Stop audio' : 'Listen to sample'),
                              style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB9DCFF), side: const BorderSide(color: Color(0xFF4677A9)), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13)),
                            ),
                          ]),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C213B),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: _listening ? const Color(0xFF4D9BFF) : const Color(0xFF1D3D60), width: _listening ? 1.8 : 1),
                      ),
                      child: Column(children: [
                        Container(
                          width: 66, height: 66,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _listening ? const Color(0xFF1B568B) : const Color(0xFF163A60),
                            boxShadow: _listening ? [const BoxShadow(color: Color(0x554D9BFF), blurRadius: 22, spreadRadius: 3)] : [],
                          ),
                          child: Icon(_listening ? Icons.mic_rounded : Icons.mic_none_rounded, size: 30, color: const Color(0xFFD4E9FF)),
                        ),
                        const SizedBox(height: 13),
                        Text(_listening ? 'Listening to you…' : 'Your turn to speak', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 7),
                        Text(_listening ? 'Speak clearly in English. Tap the button when you finish.' : 'Tap the microphone and answer in your own words.', textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFA9BCD1), height: 1.45)),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: _toggleMic,
                            icon: Icon(_listening ? Icons.stop_circle_outlined : Icons.mic_rounded),
                            label: Text(_listening ? 'Stop recording' : 'Start speaking'),
                            style: FilledButton.styleFrom(
                              backgroundColor: _listening ? const Color(0xFFB84A5A) : const Color(0xFF2877C7),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                        if (_transcript.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          const Align(alignment: Alignment.centerLeft, child: Text('YOUR TRANSCRIPT', style: TextStyle(color: Color(0xFF83BFFF), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800))),
                          const SizedBox(height: 9),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(color: const Color(0xFF07182B), borderRadius: BorderRadius.circular(13)),
                            child: TextField(
                              controller: _transcriptController,
                              onChanged: (value) => setState(() => _transcript = value),
                              maxLines: 5,
                              minLines: 2,
                              keyboardType: TextInputType.multiline,
                              style: const TextStyle(fontSize: 15, height: 1.6, color: Color(0xFFF0F6FD)),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                isDense: true,
                                hintText: 'Your recognised words will appear here. You can edit them before sending.',
                                hintStyle: TextStyle(color: Color(0xFF91A9C2), fontSize: 13),
                              ),
                            ),
                          ),
                        ],
                        if (_transcript.trim().isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFF102B4B),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: const Color(0xFF31577E)),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              const Text('PRACTICE REVIEW', style: TextStyle(color: Color(0xFF83BFFF), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 12),
                              Wrap(spacing: 8, runSpacing: 8, children: [
                                _MetricChip(label: 'Words', value: '${_transcript.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length}'),
                                _MetricChip(label: 'Sentences', value: '${_transcript.split(RegExp(r'[.!?]+')).where((s) => s.trim().isNotEmpty).length}'),
                                _MetricChip(label: 'Est. time', value: '${((_transcript.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length / 120) * 60).round()} sec'),
                                _MetricChip(label: 'Fillers', value: '$_fillerWordCount'),
                              ]),
                              const SizedBox(height: 12),
                              Text(
                                _transcript.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length < 25
                                  ? 'Try to add one more reason or example. Aim for 25–60 words to develop your answer.'
                                  : 'Good practice length. Try again and make your answer clearer, with a specific example and natural pauses.',
                                style: const TextStyle(color: Color(0xFFE1ECF8), fontSize: 13, height: 1.5),
                              ),
                              const SizedBox(height: 7),
                              if (_fillerWordCount > 0) ...[
                                const SizedBox(height: 7),
                                Text('You used $_fillerWordCount filler expression(s) such as “um” or “uh”. Pause silently instead when you need time to think.', style: const TextStyle(color: Color(0xFFE1ECF8), fontSize: 12, height: 1.45)),
                              ],
                              const SizedBox(height: 7),
                              const Text('This is a transcript-based practice guide, not an AI grammar or pronunciation score.', style: TextStyle(color: Color(0xFF91A9C2), fontSize: 11, height: 1.4)),
                            ]),
                          ),
                        ],
                        if (_transcript.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: _reviewing ? null : _reviewSpeaking,
                              icon: _reviewing
                                  ? const SizedBox(width: 17, height: 17, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                  : const Icon(Icons.auto_awesome_rounded),
                              label: Text(_reviewing ? 'AI is reviewing your answer…' : 'Get AI speaking feedback'),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF2467A8),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: _chatBusy ? null : _continueConversation,
                              icon: _chatBusy
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.forum_outlined),
                              label: Text(_chatBusy ? 'Thinking of a reply…' : 'Continue AI conversation'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFB9DCFF),
                                side: const BorderSide(color: Color(0xFF4677A9)),
                                padding: const EdgeInsets.symmetric(vertical: 13),
                              ),
                            ),
                          ),
                          if (_chatError != null) ...[
                            const SizedBox(height: 8),
                            Text(_chatError!, style: const TextStyle(color: Color(0xFFFFA8A8), fontSize: 12)),
                          ],
                          const SizedBox(height: 8),
                          const Text(
                            'Only the transcript is sent to the AI coach for grammar and naturalness feedback; this review does not upload an audio file.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF91A9C2), fontSize: 11, height: 1.4),
                          ),
                          if (_aiError != null) ...[
                            const SizedBox(height: 10),
                            Text(_aiError!, style: const TextStyle(color: Color(0xFFFFA8A8), fontSize: 12, height: 1.4)),
                          ],
                          if (_aiFeedback != null) ...[
                            const SizedBox(height: 14),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [Color(0xFF153B60), Color(0xFF0A2038)],
                                ),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: const Color(0xFF4D9BFF), width: 1.2),
                                boxShadow: const [
                                  BoxShadow(color: Color(0x222D8FE8), blurRadius: 20, offset: Offset(0, 7)),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF2869A5),
                                          borderRadius: BorderRadius.circular(11),
                                        ),
                                        child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFFE7F4FF), size: 19),
                                      ),
                                      const SizedBox(width: 10),
                                      const Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text('YOUR SPEAKING COACH', style: TextStyle(color: Color(0xFFEAF4FF), fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1)),
                                            SizedBox(height: 3),
                                            Text('A little progress, one answer at a time', style: TextStyle(color: Color(0xFF9FC8EE), fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                      const Icon(Icons.stars_rounded, color: Color(0xFFFFD27A), size: 23),
                                    ],
                                  ),
                                  const SizedBox(height: 15),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF07182B),
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: SelectableText(
                                      _aiFeedback!,
                                      style: const TextStyle(color: Color(0xFFEAF4FF), fontSize: 13, height: 1.75),
                                    ),
                                  ),
                                  const SizedBox(height: 11),
                                  Row(
                                    children: [
                                      const Icon(Icons.lightbulb_rounded, color: Color(0xFFFFD27A), size: 16),
                                      const SizedBox(width: 7),
                                      const Expanded(
                                        child: Text(
                                          'Try the mini-challenge out loud before moving on.',
                                          style: TextStyle(color: Color(0xFFB9D9FF), fontSize: 11, height: 1.4),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Listen to feedback',
                                        onPressed: () async {
                                          try {
                                            await _tts.stop();
                                            await _tts.setLanguage('en-US');
                                            await _tts.speak(_aiFeedback!);
                                          } catch (_) {}
                                        },
                                        icon: const Icon(Icons.volume_up_rounded, color: Color(0xFFB9DCFF), size: 19),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                        if (_conversationHistory.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: const Color(0xFF081B31),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFF31577E)),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('SPEAKING CONVERSATION', style: TextStyle(color: Color(0xFF83BFFF), fontSize: 10, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 10),
                                for (int i = 0; i < _conversationHistory.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 9),
                                    child: Align(
                                      alignment: i.isEven ? Alignment.centerRight : Alignment.centerLeft,
                                      child: Container(
                                        constraints: const BoxConstraints(maxWidth: 520),
                                        padding: const EdgeInsets.all(11),
                                        decoration: BoxDecoration(
                                          color: i.isEven ? const Color(0xFF174B7F) : const Color(0xFF15304D),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(_conversationHistory[i], style: const TextStyle(fontSize: 13, height: 1.45)),
                                      ),
                                    ),
                                  ),
                                const Text('Tap the microphone to answer the AI’s last question.', style: TextStyle(color: Color(0xFF91A9C2), fontSize: 11)),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _sessionReviewing ? null : _finishSession,
                                    icon: _sessionReviewing
                                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                                        : const Icon(Icons.summarize_rounded),
                                    label: Text(_sessionReviewing ? 'Preparing session report…' : 'Finish session & get report'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF2467A8),
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 13),
                                    ),
                                  ),
                                ),
                                if (_sessionReport != null) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF102B4B),
                                      borderRadius: BorderRadius.circular(13),
                                      border: Border.all(color: const Color(0xFF4677A9)),
                                    ),
                                    child: SelectableText(
                                      _sessionReport!,
                                      style: const TextStyle(color: Color(0xFFEAF4FF), fontSize: 13, height: 1.6),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: OutlinedButton.icon(
                                      onPressed: () => _copySessionReport(_sessionReport!),
                                      icon: const Icon(Icons.copy_rounded, size: 16),
                                      label: const Text('Copy session report'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(0xFFB9DCFF),
                                        side: const BorderSide(color: Color(0xFF4677A9)),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                        if (_message != null) ...[
                          const SizedBox(height: 14),
                          Text(_message!, textAlign: TextAlign.center, style: TextStyle(color: _error ? const Color(0xFFFFA8A8) : const Color(0xFFB9DCFF), fontSize: 13, height: 1.45)),
                        ],
                        if (!_speechReady && !_listening) ...[
                          const SizedBox(height: 10),
                          const Text('Microphone needs browser permission and a supported browser (Chrome recommended).', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF8199B3), fontSize: 11, height: 1.4)),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 22),
                    if (_transcript.trim().isNotEmpty) ...[
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _resetAttempt,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Try this topic again'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFFB9DCFF),
                            side: const BorderSide(color: Color(0xFF31577E)),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(children: [
                      Expanded(child: OutlinedButton.icon(
                        onPressed: () => _changePrompt(-1),
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text('Previous'),
                        style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFB9DCFF), side: const BorderSide(color: Color(0xFF31577E)), padding: const EdgeInsets.symmetric(vertical: 14)),
                      )),
                      const SizedBox(width: 12),
                      Expanded(child: FilledButton.icon(
                        onPressed: () => _changePrompt(1),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Next topic'),
                        style: FilledButton.styleFrom(backgroundColor: const Color(0xFF174B7F), foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 14)),
                      )),
                    ]),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0C213B),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFF1D3D60)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            const Icon(Icons.history_rounded, color: Color(0xFF83BFFF), size: 19),
                            const SizedBox(width: 9),
                            const Expanded(child: Text('YOUR PRACTICE HISTORY', style: TextStyle(color: Color(0xFF83BFFF), fontSize: 11, letterSpacing: 1.4, fontWeight: FontWeight.w800))),
                            if (_savedSessions.isNotEmpty)
                              IconButton(
                                tooltip: 'Clear all practice history',
                                visualDensity: VisualDensity.compact,
                                onPressed: _clearSessionHistory,
                                icon: const Icon(Icons.delete_sweep_outlined, color: Color(0xFFFFA0A0), size: 19),
                              ),
                            if (_savedSessions.isNotEmpty)
                              IconButton(
                                tooltip: 'Copy all progress as CSV',
                                visualDensity: VisualDensity.compact,
                                onPressed: _copyProgressExport,
                                icon: const Icon(Icons.file_download_outlined, color: Color(0xFFB9DCFF), size: 19),
                              ),
                            Text('${_savedSessions.length}/30', style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 11)),
                          ]),
                          const SizedBox(height: 14),
                          if (!_historyLoading && _savedSessions.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _MetricChip(label: 'SESSIONS', value: '${_savedSessions.length}'),
                                _MetricChip(label: 'LAST 7 DAYS', value: '$_sessionsThisWeek'),
                                _MetricChip(label: 'DAY STREAK', value: '$_practiceStreakDays'),
                                _MetricChip(label: 'TOTAL WORDS', value: '$_totalSavedWords'),
                                _MetricChip(label: 'AVG. WORDS', value: '$_averageWordsPerSession'),
                                _MetricChip(label: 'BEST STREAK', value: '$_longestPracticeStreak days'),
                                _MetricChip(label: 'EST. MINUTES', value: '$_totalEstimatedPracticeMinutes'),
                                _MetricChip(label: 'BEST SESSION', value: '$_bestSessionWords words'),
                              ],
                            ),
                          if (!_historyLoading) ...[
                            const SizedBox(height: 16),
                            const Text('STREAK MILESTONES',
                                style: TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 9),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                _StreakMilestone(days: 3, current: _practiceStreakDays),
                                _StreakMilestone(days: 7, current: _practiceStreakDays),
                                _StreakMilestone(days: 14, current: _practiceStreakDays),
                                _StreakMilestone(days: 30, current: _practiceStreakDays),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _practiceStreakDays >= 30
                                  ? 'Amazing consistency — you reached the 30-day milestone!'
                                  : _practiceStreakDays == 0
                                      ? 'Complete a speaking session today to start your streak.'
                                      : '${_nextStreakMilestone - _practiceStreakDays} more day(s) to your next milestone.',
                              style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10),
                            ),
                          ],
                          if (!_historyLoading) ...[
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('DAILY SPEAKING GOAL',
                                    style: TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                                Text('${(_todayPracticeSeconds / 60).floor()} / $_dailyGoalMinutes min',
                                    style: const TextStyle(color: Color(0xFF83BFFF), fontSize: 11, fontWeight: FontWeight.w700)),
                              ],
                            ),
                            Slider(
                              value: _dailyGoalMinutes.toDouble(),
                              min: 5,
                              max: 30,
                              divisions: 25,
                              label: '$_dailyGoalMinutes min',
                              activeColor: const Color(0xFF4D9BFF),
                              onChanged: (value) => setState(() => _dailyGoalMinutes = value.round()),
                              onChangeEnd: (value) => _saveDailyGoal(value.round()),
                            ),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: const [
                                Text('5 min', style: TextStyle(color: Color(0xFF7289A2), fontSize: 9)),
                                Text('30 min', style: TextStyle(color: Color(0xFF7289A2), fontSize: 9)),
                              ],
                            ),
                            const SizedBox(height: 9),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _dailyGoalProgress,
                                minHeight: 8,
                                backgroundColor: const Color(0xFF1B3550),
                                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF4D9BFF)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _dailyGoalProgress >= 1
                                  ? 'Daily goal completed. Great work!'
                                  : 'Keep practising to reach your $_dailyGoalMinutes-minute daily goal.',
                              style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10),
                            ),
                          ],
                          if (!_historyLoading && _savedSessions.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text('MONTHLY TREND · LAST 28 DAYS',
                                style: TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 10),
                            _MonthlyProgressChart(values: _monthlyWordTotals),
                          ],
                          if (!_historyLoading && _savedSessions.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text('TOPIC PRACTICE BREAKDOWN',
                                style: TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 10),
                            _TopicProgressList(sessions: _savedSessions),
                          ],
                          if (!_historyLoading && _savedSessions.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            const Text('WORDS PRACTISED · LAST 7 DAYS',
                                style: TextStyle(color: Color(0xFF91A9C2), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 10),
                            _WeeklyProgressChart(values: _weeklyWordTotals),
                          ],
                          const SizedBox(height: 10),
                          if (_historyLoading)
                            const LinearProgressIndicator()
                          else if (_savedSessions.isEmpty)
                            const Text('Your completed session reports will appear here.', style: TextStyle(color: Color(0xFF91A9C2), fontSize: 12))
                          else ...[
                            TextField(
                              controller: _historySearchController,
                              onChanged: (value) => setState(() => _historyQuery = value),
                              decoration: InputDecoration(
                                hintText: 'Search topics or session reports...',
                                hintStyle: const TextStyle(color: Color(0xFF7289A2), fontSize: 12),
                                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF83BFFF), size: 19),
                                suffixIcon: _historyQuery.isEmpty ? null : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: () {
                                    _historySearchController.clear();
                                    setState(() => _historyQuery = '');
                                  },
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                ),
                                filled: true,
                                fillColor: const Color(0xFF081B31),
                                contentPadding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFF29415B))),
                                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFF29415B))),
                                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(11), borderSide: const BorderSide(color: Color(0xFF4D9BFF))),
                              ),
                              style: const TextStyle(color: Color(0xFFE1ECF8), fontSize: 13),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: FilterChip(
                                selected: _favoritesOnly,
                                onSelected: (selected) => setState(() {
                                  _favoritesOnly = selected;
                                  _showAllSessions = false;
                                }),
                                avatar: Icon(
                                  _favoritesOnly ? Icons.star_rounded : Icons.star_border_rounded,
                                  size: 16,
                                  color: const Color(0xFFFFD27A),
                                ),
                                label: Text(_favoritesOnly ? 'Showing favourites' : 'Favourites only'),
                                selectedColor: const Color(0xFF24466A),
                                backgroundColor: const Color(0xFF081B31),
                                side: const BorderSide(color: Color(0xFF31577E)),
                                labelStyle: const TextStyle(color: Color(0xFFB9D9FF), fontSize: 11),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Text('SORT BY', style: TextStyle(color: Color(0xFF7289A2), fontSize: 9, fontWeight: FontWeight.w700, letterSpacing: 0.8)),
                                const SizedBox(width: 10),
                                DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: _historySort,
                                    dropdownColor: const Color(0xFF10243A),
                                    style: const TextStyle(color: Color(0xFFB9D9FF), fontSize: 11),
                                    iconEnabledColor: const Color(0xFF83BFFF),
                                    items: const [
                                      DropdownMenuItem(value: 'Newest', child: Text('Newest')),
                                      DropdownMenuItem(value: 'Most words', child: Text('Most words')),
                                      DropdownMenuItem(value: 'Topic A–Z', child: Text('Topic A–Z')),
                                    ],
                                    onChanged: (value) {
                                      if (value != null) setState(() => _historySort = value);
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('${_filteredSessions.length} matching session(s)', style: const TextStyle(color: Color(0xFF7289A2), fontSize: 10)),
                            if (_filteredSessions.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Text('No sessions match this search.', style: TextStyle(color: Color(0xFF91A9C2), fontSize: 12)),
                              ),
                            for (final session in _filteredSessions.take(_showAllSessions ? _filteredSessions.length : 5))
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: ExpansionTile(
                                  tilePadding: EdgeInsets.zero,
                                  childrenPadding: const EdgeInsets.only(bottom: 10),
                                  iconColor: const Color(0xFF83BFFF),
                                  collapsedIconColor: const Color(0xFF91A9C2),
                                  title: Text(session['topic'] ?? 'Speaking session', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                  subtitle: Text('${session['words'] ?? '0'} words · ${session['turns'] ?? '0'} turns · ${(session['date'] ?? '').replaceFirst('T', ' ').split('.').first}', style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10)),
                                  children: [
                                    Align(alignment: Alignment.centerLeft, child: SelectableText(session['report'] ?? '', style: const TextStyle(color: Color(0xFFE1ECF8), fontSize: 12, height: 1.5))),
                                    const SizedBox(height: 8),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton.icon(
                                        onPressed: () => _toggleSessionFavorite(session),
                                        icon: Icon(
                                          session['favorite'] == 'true' ? Icons.star_rounded : Icons.star_border_rounded,
                                          size: 17,
                                        ),
                                        label: Text(session['favorite'] == 'true' ? 'Remove from favourites' : 'Save as favourite'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFFFFD27A),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: OutlinedButton.icon(
                                        onPressed: () => _copySessionReport(session['report'] ?? ''),
                                        icon: const Icon(Icons.copy_rounded, size: 16),
                                        label: const Text('Copy session report'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: const Color(0xFFB9DCFF),
                                          side: const BorderSide(color: Color(0xFF31577E)),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                    ),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: TextButton.icon(
                                        onPressed: () => _deleteSession(session),
                                        icon: const Icon(Icons.delete_outline_rounded, size: 16),
                                        label: const Text('Delete session'),
                                        style: TextButton.styleFrom(
                                          foregroundColor: const Color(0xFFFF8F8F),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            if (_filteredSessions.length > 5)
                              Align(
                              alignment: Alignment.center,
                              child: TextButton.icon(
                                onPressed: () => setState(() => _showAllSessions = !_showAllSessions),
                                icon: Icon(_showAllSessions
                                    ? Icons.expand_less_rounded
                                    : Icons.expand_more_rounded),
                                label: Text(_showAllSessions
                                    ? 'Show fewer sessions'
                                    : 'Show all ${_filteredSessions.length} sessions'),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFFB9DCFF),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('Practise a little every day. Confidence grows with every sentence.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF7289A2), fontSize: 12)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StreakMilestone extends StatelessWidget {
  const _StreakMilestone({required this.days, required this.current});

  final int days;
  final int current;

  @override
  Widget build(BuildContext context) {
    final achieved = current >= days;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: achieved ? const Color(0xFF153D56) : const Color(0xFF10243A),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(
          color: achieved ? const Color(0xFF4D9BFF) : const Color(0xFF29415B),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            achieved ? Icons.verified_rounded : Icons.lock_outline_rounded,
            size: 13,
            color: achieved ? const Color(0xFF83BFFF) : const Color(0xFF7289A2),
          ),
          const SizedBox(width: 5),
          Text(
            '$days DAYS',
            style: TextStyle(
              color: achieved ? const Color(0xFFB9D9FF) : const Color(0xFF91A9C2),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicProgressList extends StatelessWidget {
  const _TopicProgressList({required this.sessions});

  final List<Map<String, String>> sessions;

  @override
  Widget build(BuildContext context) {
    final totals = <String, int>{};
    final counts = <String, int>{};
    for (final session in sessions) {
      final topic = (session['topic'] ?? 'Other').trim();
      if (topic.isEmpty) continue;
      totals[topic] = (totals[topic] ?? 0) +
          (int.tryParse(session['words'] ?? '') ?? 0);
      counts[topic] = (counts[topic] ?? 0) + 1;
    }
    final topics = totals.keys.toList()
      ..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    final topTopics = topics.take(4).toList();
    final maxWords = topTopics.isEmpty
        ? 1
        : topTopics.map((topic) => totals[topic]!).reduce((a, b) => a > b ? a : b);
    return Column(
      children: [
        for (final topic in topTopics)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(topic,
                          style: const TextStyle(
                              color: Color(0xFFE1ECF8),
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    Text(
                      '${totals[topic]} words · ${counts[topic]} session(s)',
                      style: const TextStyle(
                          color: Color(0xFF91A9C2), fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: totals[topic]! / maxWords,
                    minHeight: 7,
                    backgroundColor: const Color(0xFF1B3550),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF63B5FF)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _MonthlyProgressChart extends StatelessWidget {
  const _MonthlyProgressChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    const labels = ['4w ago', '3w ago', '2w ago', 'This week'];
    final maxValue = values.fold<int>(0, (max, value) => value > max ? value : max);
    return SizedBox(
      height: 126,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(values[i].toString(),
                        style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10)),
                    const SizedBox(height: 6),
                    Container(
                      height: maxValue == 0 ? 4 : 62 * values[i] / maxValue + 4,
                      decoration: BoxDecoration(
                        color: values[i] == 0
                            ? const Color(0xFF1B3550)
                            : const Color(0xFF63B5FF),
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(labels[i],
                        style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 9)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WeeklyProgressChart extends StatelessWidget {
  const _WeeklyProgressChart({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final firstDay = DateTime.now().subtract(const Duration(days: 6));
    final maxValue = values.fold<int>(0, (max, value) => value > max ? value : max);
    return SizedBox(
      height: 116,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < values.length; i++)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(values[i].toString(),
                        style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 9)),
                    const SizedBox(height: 5),
                    Container(
                      height: maxValue == 0 ? 4 : 48 * values[i] / maxValue + 4,
                      decoration: BoxDecoration(
                        color: values[i] == 0
                            ? const Color(0xFF1B3550)
                            : const Color(0xFF4D9BFF),
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(days[(firstDay.weekday - 1 + i) % 7],
                        style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF081B31),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Color(0xFF91A9C2), fontSize: 10)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(color: Color(0xFFEAF4FF), fontSize: 14, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _Prompt {
  const _Prompt(this.title, this.level, this.instruction, this.sample, this.tip);
  final String title;
  final String level;
  final String instruction;
  final String sample;
  final String tip;
}
