import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/learning_rules.dart';
import '../services/learning_progress_store.dart';
import '../services/gamification_store.dart';
import '../services/firebase_wallet_repository.dart';
import '../services/firebase_gamification_repository.dart';
import 'day_one_lesson_screen.dart';
import 'daily_test_screen.dart';
import 'level_final_exam_screen.dart';
import 'story_practice_screen.dart';
import 'conversation_practice_screen.dart';
import 'master_ai_screen.dart';

/// Main English Master AI dashboard UI foundation.
/// Kept separate from main.dart to avoid replacing existing app flows.
class MainDashboard extends StatefulWidget {
  const MainDashboard({super.key, this.userKey, this.onActivitySelected, this.onSignOut, this.progressRepositoryFactory, this.useCloudAssessment = false})
      : assert(!useCloudAssessment || progressRepositoryFactory != null);

  /// Pass a stable authenticated user ID. If omitted, progress remains in demo mode.
  final String? userKey;
  final ValueChanged<String>? onActivitySelected;
  final VoidCallback? onSignOut;
  final LearningProgressRepositoryFactory? progressRepositoryFactory;
  /// Enables callable-based question retrieval and server grading with a cloud repository.
  final bool useCloudAssessment;

  @override
  State<MainDashboard> createState() => _MainDashboardState();
}

class _MainDashboardState extends State<MainDashboard> {
  int _tab = 0;
  LearningProgressRepository? _progressStore;
  double _todayProgress = 0;
  int _completedDays = 0;
  int? _finalExamScore;
  bool _finalExamPassed = false;
  GamificationProfile? _gameProfile;
  GamificationStore? _gameStore;
  CloudGamificationState? _cloudGame;
  CloudWalletBalance? _cloudWallet;
  bool _cloudRewardBusy = false;
  String? _cloudGameError;
  bool _progressLoading = false;
  String? _conversationHistoryError;
  Map<String, Map<String, dynamic>> _conversationHistory = {};
  int get _currentDay => _completedDays < 28 ? _completedDays + 1 : 28;
  bool _darkMode = false;
  double _voiceRate = 0.42;
  static const _blue = Color(0xFFC88918);
  static const _navy = Color(0xFF49351F);

  @override
  void initState() {
    super.initState();
    _loadVoiceRate();
    _loadDarkMode();
    _loadProgress();
  }

  Future<void> _loadDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool('english_master_dark_mode');
    if (!mounted || saved == null) return;
    setState(() => _darkMode = saved);
  }

  Future<void> _setDarkMode(bool value) async {
    setState(() => _darkMode = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('english_master_dark_mode', value);
  }

  Future<void> _loadVoiceRate() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble('english_master_voice_rate');
    if (!mounted || saved == null) return;
    setState(() => _voiceRate = saved.clamp(0.25, 0.65));
  }

  Future<void> _chooseVoiceSpeed() async {
    var selected = _voiceRate;
    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refresh) => AlertDialog(
          title: const Text('Lesson audio speed'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${selected.toStringAsFixed(2)}×', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Slider(
                min: 0.25,
                max: 0.65,
                divisions: 8,
                value: selected,
                label: '${selected.toStringAsFixed(2)}×',
                onChanged: (value) => refresh(() => selected = value),
              ),
              const Text('This controls the spoken lesson audio.', style: TextStyle(fontSize: 12)),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Save')),
          ],
        ),
      ),
    );
    if (saved != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('english_master_voice_rate', selected);
    if (mounted) setState(() => _voiceRate = selected);
  }

  Future<void> _loadProgress() async {
    final key = widget.userKey;
    if (key == null || key.trim().isEmpty) return;
    setState(() => _progressLoading = true);
    try {
      if (widget.useCloudAssessment && widget.progressRepositoryFactory == null) {
        throw StateError('Cloud assessment requires a cloud progress repository.');
      }
      final store = await (widget.progressRepositoryFactory?.call(key) ??
          LearningProgressStore.open(userKey: key));
      if (!mounted) return;
      final game = await GamificationStore.open(userKey: key);
      final gameProfile = game.profile;
      CloudGamificationState? cloudGame;
      CloudWalletBalance? cloudWallet;
      String? cloudGameError;
      if (widget.useCloudAssessment) {
        try {
          cloudGame = await FirebaseGamificationRepository.open().getState();
        } catch (_) {
          cloudGameError = 'Cloud learning statistics are unavailable. Displayed local statistics are device-only.';
        }
        try {
          cloudWallet = await FirebaseWalletRepository.open().getBalance();
        } catch (_) {
          cloudGameError = cloudGameError == null
              ? 'Cloud wallet is unavailable. Displayed gem and heart balances are device-only.'
              : '$cloudGameError Cloud wallet is also unavailable.';
        }
      }
      Map<String, Map<String, dynamic>> conversationHistory = {};
      String? conversationHistoryError;
      if (widget.useCloudAssessment) {
        try {
          final response = await FirebaseFunctions.instance
              .httpsCallable('getMyProgress')
              .call();
          final payload = response.data;
          if (payload is Map && payload['conversations'] is Map) {
            final raw = payload['conversations'] as Map;
            for (final scenario in ['cafe', 'airport', 'hotel']) {
              final record = raw[scenario];
              if (record is Map) {
                conversationHistory[scenario] = {
                  'completedCount': record['completedCount'] is int
                      ? record['completedCount'] as int : 0,
                  'lastReplies': record['lastReplies'] is List
                      ? (record['lastReplies'] as List).whereType<String>().toList()
                      : <String>[],
                  'updatedAt': record['updatedAt'] is String
                      ? record['updatedAt'] as String : null,
                };
              }
            }
          }
        } catch (_) {
          conversationHistoryError = 'Could not load cloud conversation history.';
        }
      }
      final completed = store.completedDays;
      final currentDay = completed < 28 ? completed + 1 : 28;
      setState(() {
        _progressStore = store;
        _gameProfile = gameProfile;
        _gameStore = game;
        _cloudGame = cloudGame;
        _cloudWallet = cloudWallet;
        _cloudGameError = cloudGameError;
        _completedDays = completed;
        _finalExamScore = store.finalExamScore;
        _finalExamPassed = store.finalExamPassed;
        _todayProgress = store.dailyCompletion(currentDay);
        _conversationHistory = conversationHistory;
        _conversationHistoryError = conversationHistoryError;
        _progressLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _progressLoading = false);
      _showInfo('Progress unavailable', 'Could not load learning progress.');
    }
  }

  String _activityId(String label) => label.toLowerCase();

  Future<void> _selectActivity(String label) async {
    final id = _activityId(label);
    final callback = widget.onActivitySelected;
    if (callback != null) {
      callback(id);
      return;
    }
    final key = widget.userKey;
    if (key == null || key.trim().isEmpty) {
      _showInfo(label, 'Sign in with an account to save lesson progress on this device.');
      return;
    }
    if (_currentDay > 28) {
      _showInfo(label, 'You have completed all 28 days. Take the level exam to continue.');
      return;
    }
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DayOneLessonScreen(
          userKey: key,
          activityId: id,
          day: _currentDay,
          progressRepository: _progressStore,
          useCloudWallet: widget.useCloudAssessment,
        ),
      ),
    );
    if (completed == true) await _loadProgress();
  }

  Future<void> _reviewMistake(LearningMistake mistake) async {
    final key = widget.userKey;
    if (key == null || key.trim().isEmpty) return;
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DayOneLessonScreen(
          userKey: key,
          activityId: mistake.activityId,
          day: mistake.day,
          progressRepository: _progressStore,
          useCloudWallet: widget.useCloudAssessment,
        ),
      ),
    );
    if (completed == true) await _loadProgress();
  }
  @override
  Widget build(BuildContext context) {
    final background = _darkMode ? const Color(0xFF211A12) : const Color(0xFFFFF8E8);
    final surface = _darkMode ? const Color(0xFF332719) : const Color(0xFFFFFEFA);
    final foreground = _darkMode ? Colors.white : _navy;
    final muted = _darkMode ? Colors.white70 : const Color(0xFF8B765B);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final pages = IndexedStack(index: _tab, children: [
      _home(surface, foreground, muted),
      _learning(surface, foreground, muted),
      _settings(surface, foreground, muted),
      _community(surface, foreground, muted),
    ]);

    return Theme(
      data: ThemeData(
        brightness: _darkMode ? Brightness.dark : Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE2A52B),
          primary: _blue,
          secondary: const Color(0xFF80552B),
          surface: surface,
          brightness: _darkMode ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: background,
        body: SafeArea(
          child: isWide
              ? Row(children: [
                  NavigationRail(
                    extended: MediaQuery.sizeOf(context).width >= 1180,
                    minExtendedWidth: 220,
                    backgroundColor: surface,
                    selectedIndex: _tab,
                    onDestinationSelected: (index) => setState(() => _tab = index),
                    leading: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 22),
                      child: const Text('🦁', style: TextStyle(fontSize: 34)),
                    ),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.home_outlined),
                        selectedIcon: Icon(Icons.home_rounded),
                        label: Text('Home'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.menu_book_outlined),
                        selectedIcon: Icon(Icons.menu_book_rounded),
                        label: Text('Learning'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.settings_outlined),
                        selectedIcon: Icon(Icons.settings_rounded),
                        label: Text('Settings'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.people_outline_rounded),
                        selectedIcon: Icon(Icons.people_alt_rounded),
                        label: Text('Community'),
                      ),
                    ],
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1240),
                        child: pages,
                      ),
                    ),
                  ),
                ])
              : pages,
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: isWide
            ? FloatingActionButton.extended(
                heroTag: 'master-ai-voice',
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                onPressed: _openMasterAi,
                icon: const Icon(Icons.graphic_eq_rounded),
                label: const Text('Master AI'),
              )
            : FloatingActionButton.large(
                heroTag: 'master-ai-voice',
                backgroundColor: _blue,
                foregroundColor: Colors.white,
                onPressed: _openMasterAi,
                child: const Icon(Icons.graphic_eq_rounded, size: 32),
              ),
        bottomNavigationBar: isWide
            ? null
            : BottomAppBar(
                color: surface,
                elevation: 14,
                shape: null,
                child: SizedBox(
                  height: 68,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _navItem(Icons.menu_book_rounded, 'Learning', 1),
                      _navItem(Icons.people_alt_rounded, 'Community', 3),
                      const SizedBox(width: 52),
                      _navItem(Icons.settings_rounded, 'Setting', 2),
                      _navItem(Icons.home_rounded, 'Home', 0),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  void _openMasterAi() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MasterAiScreen()),
    );
  }

  Widget _navItem(IconData icon, String label, int index) {
    final selected = _tab == index;
    return Expanded(child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => setState(() => _tab = index),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: selected ? _blue : Colors.grey, size: 22),
          const SizedBox(height: 3),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: selected ? FontWeight.w700 : FontWeight.w500, color: selected ? _blue : Colors.grey)),
        ]),
      ),
    ));
  }

  Widget _home(Color surface, Color foreground, Color muted) {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 18, 20, 100), children: [
      Row(children: [
        Container(height: 46, width: 46, decoration: BoxDecoration(color: _blue.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)), child: const Center(child: Text('🦁', style: TextStyle(fontSize: 27)))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('English Master AI', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: foreground)),
          Text('Your daily English journey', style: TextStyle(color: muted, fontSize: 12)),
        ])),
        IconButton(onPressed: () => setState(() => _tab = 2), icon: Icon(Icons.settings_outlined, color: foreground)),
      ]),
      const SizedBox(height: 24),
      _progressCard(),
      const SizedBox(height: 24),
      _sectionTitle('Your learning skills', 'Choose a skill and make today count', foreground, muted),
      const SizedBox(height: 13),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820 ? 4 : constraints.maxWidth >= 520 ? 3 : 2;
        return GridView.count(
          crossAxisCount: columns,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 13,
          crossAxisSpacing: 13,
          childAspectRatio: constraints.maxWidth >= 820 ? 1.15 : 1.32,
          children: [
            _skillCard(surface, foreground, muted, 'Speaking', 'Talk with confidence', Icons.record_voice_over_rounded, const Color(0xFF7C5CFA)),
            _skillCard(surface, foreground, muted, 'Listening', 'Train your ears', Icons.headphones_rounded, const Color(0xFF16A38A)),
            _skillCard(surface, foreground, muted, 'Writing', 'Write more clearly', Icons.edit_note_rounded, const Color(0xFFED9B42)),
            _skillCard(surface, foreground, muted, 'Reading', 'Understand more', Icons.auto_stories_rounded, const Color(0xFF3986D8)),
          ],
        );
      }),
      const SizedBox(height: 24),
      _sectionTitle('Today’s activity', 'Your six daily learning areas', foreground, muted),
      const SizedBox(height: 12),
      _dailyList(surface, foreground, muted),
      const SizedBox(height: 24),
      _sectionTitle('Keep your momentum', 'Small wins add up every day', foreground, muted),
      const SizedBox(height: 12),
      _gameCard(surface, foreground, muted),
      const SizedBox(height: 12),
      _dailyQuestCard(surface, foreground, muted),
      const SizedBox(height: 12),
      _achievementsCard(surface, foreground, muted),
      const SizedBox(height: 12),
      _storyCard(surface, foreground, muted),
      const SizedBox(height: 12),
      _conversationCard(surface, foreground, muted),
      if (widget.useCloudAssessment) ...[
        const SizedBox(height: 12),
        _conversationHistoryCard(surface, foreground, muted),
      ],
      _sectionTitle('Improve your skills', 'Practice one skill at a time', foreground, muted),
      const SizedBox(height: 13),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth >= 820
            ? 4
            : constraints.maxWidth >= 520
                ? 3
                : 2;
        return GridView.count(
        crossAxisCount: columns, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 13, crossAxisSpacing: 13, childAspectRatio: constraints.maxWidth >= 820 ? 1.15 : 1.32,
        children: [
          _skillCard(surface, foreground, muted, 'Speaking', 'Talk with confidence', Icons.record_voice_over_rounded, const Color(0xFFB87927)),
          _skillCard(surface, foreground, muted, 'Listening', 'Train your ears', Icons.headphones_rounded, const Color(0xFF71834A)),
          _skillCard(surface, foreground, muted, 'Writing', 'Write more clearly', Icons.edit_note_rounded, const Color(0xFFE2A52B)),
          _skillCard(surface, foreground, muted, 'Reading', 'Understand more', Icons.auto_stories_rounded, const Color(0xFF9A6845)),
        ],
      );
      }),
      const SizedBox(height: 23),
      _sectionTitle('Today’s activity', 'Your six daily learning areas', foreground, muted),
      const SizedBox(height: 12),
      _dailyList(surface, foreground, muted),
      if (_completedDays < 28 &&
          _progressStore?.completedActivities(_currentDay).length == LearningProgressStore.dailyActivities.length) ...[
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () async {
            final key = widget.userKey;
            if (key == null) return;
            final result = await Navigator.of(context).push<bool>(MaterialPageRoute(
              builder: (_) => DailyTestScreen(
                userKey: key,
                day: _currentDay,
                useCloudAssessment: widget.useCloudAssessment,
              ),
            ));
            if (result == true) await _loadProgress();
          },
          icon: const Icon(Icons.assignment_turned_in_rounded),
          label: const Text('Take daily test'),
        ),
      ],
      if (_completedDays == 28) ...[
        const SizedBox(height: 16),
        if (_finalExamPassed)
          Card(
            child: ListTile(
              leading: const Icon(Icons.workspace_premium_rounded, color: _blue),
              title: const Text('Level exam passed'),
              subtitle: Text('Your saved score: ${_finalExamScore ?? 0}/100'),
            ),
          )
        else ...[
          if (_finalExamScore != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.refresh_rounded, color: _blue),
                title: const Text('Previous level exam'),
                subtitle: Text('Your last score was $_finalExamScore/100. You need 60/100 to pass.'),
              ),
            ),
          FilledButton.icon(
            onPressed: () async {
              final key = widget.userKey;
              if (key == null) return;
              await Navigator.of(context).push<int>(MaterialPageRoute(
                builder: (_) => LevelFinalExamScreen(
                  userKey: key,
                  useCloudExam: widget.useCloudAssessment,
                ),
              ));
              await _loadProgress();
            },
            icon: const Icon(Icons.school_rounded),
            label: Text(_finalExamScore == null ? 'Take 28-day level exam' : 'Retake level exam'),
          ),
        ],
      ],
    ]);
  }

  Widget _gameCard(Color surface, Color foreground, Color muted) {
    final game = _gameProfile;
    final cloud = widget.useCloudAssessment ? _cloudGame : null;
    final wallet = widget.useCloudAssessment ? _cloudWallet : null;
    final xp = cloud?.xp ?? game?.xp ?? 0;
    final level = cloud?.level ?? game?.level ?? 1;
    final intoLevel = cloud?.xpIntoLevel ?? game?.xpIntoLevel ?? 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _blue.withValues(alpha: .14)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.bolt_rounded, color: Color(0xFFE5A323), size: 25),
          const SizedBox(width: 8),
          Expanded(child: Text('Your learning game', style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: 15))),
          Text('LEVEL $level', style: const TextStyle(color: _blue, fontWeight: FontWeight.w800, fontSize: 12)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: Text('$xp XP earned', style: TextStyle(color: foreground, fontWeight: FontWeight.w700))),
          Icon(Icons.local_fire_department_rounded, color: Colors.deepOrange.shade400, size: 19),
          Text('${cloud?.streakDays ?? game?.streakDays ?? 0} day streak', style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 9),
        Row(children: [
          const Icon(Icons.favorite_rounded, color: Color(0xFFE35D6A), size: 18),
          const SizedBox(width: 5),
          Text('${wallet?.hearts ?? game?.hearts ?? 5}/5 hearts', style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(width: 18),
          const Icon(Icons.diamond_rounded, color: Color(0xFF65A9C8), size: 18),
          const SizedBox(width: 5),
          Text('${wallet?.gems ?? game?.gems ?? 0} gems', style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: intoLevel / 100,
            minHeight: 7,
            backgroundColor: _blue.withValues(alpha: .10),
            valueColor: const AlwaysStoppedAnimation<Color>(_blue),
          ),
        ),
        const SizedBox(height: 6),
        Text('$intoLevel/100 XP to next level • 10 XP per lesson', style: TextStyle(color: muted, fontSize: 11)),
        if (_cloudGameError != null) ...[
          const SizedBox(height: 8),
          Text(_cloudGameError!, style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 11)),
        ],
      ]),
    );
  }

  Widget _dailyQuestCard(Color surface, Color foreground, Color muted) {
    const goal = 3;
    final cloud = widget.useCloudAssessment ? _cloudGame : null;
    final completed = (cloud?.dailyActivities ?? _gameProfile?.dailyActivities ?? 0).clamp(0, goal);
    final claimed = cloud?.dailyQuestClaimed ?? _gameProfile?.dailyQuestClaimed ?? false;
    final progress = completed / goal;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue.withValues(alpha: .18))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.flag_rounded, color: _blue), const SizedBox(width: 8), Expanded(child: Text('Daily quest', style: TextStyle(color: foreground, fontWeight: FontWeight.w800))), Text('$completed/$goal lessons', style: const TextStyle(color: _blue, fontWeight: FontWeight.w800, fontSize: 12))]),
        const SizedBox(height: 8),
        Text('Complete 3 learning activities today', style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 10),
        ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: progress, minHeight: 8, backgroundColor: _blue.withValues(alpha: .12), valueColor: const AlwaysStoppedAnimation<Color>(_blue))),
        const SizedBox(height: 8),
        Text(completed == goal ? 'Quest completed! Great work, champion.' : 'Finish ${goal - completed} more ${goal - completed == 1 ? 'lesson' : 'lessons'} to complete your quest.', style: TextStyle(color: muted, fontSize: 11)),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: completed < goal || claimed || _cloudRewardBusy
                ? null
                : () async {
                    if (widget.useCloudAssessment) {
                      setState(() => _cloudRewardBusy = true);
                      try {
                        final didClaim = await FirebaseGamificationRepository.open().claimDailyQuest();
                        final game = await FirebaseGamificationRepository.open().getState();
                        final wallet = await FirebaseWalletRepository.open().getBalance();
                        if (!mounted) return;
                        setState(() { _cloudGame = game; _cloudWallet = wallet; _cloudRewardBusy = false; });
                        _showInfo(didClaim ? 'Reward claimed' : 'Already claimed', didClaim ? 'You earned 10 gems for today’s quest!' : 'Today’s reward has already been claimed.');
                      } catch (_) {
                        if (!mounted) return;
                        setState(() => _cloudRewardBusy = false);
                        _showInfo('Reward unavailable', 'Could not claim the cloud reward. Please try again.');
                      }
                    } else {
                      final didClaim = await _gameStore?.claimDailyQuestReward();
                      if (!mounted) return;
                      if (didClaim == true) { setState(() => _gameProfile = _gameStore?.profile); _showInfo('Reward claimed', 'You earned 10 gems for today’s quest!'); }
                    }
                  },
            icon: Icon(claimed ? Icons.check_circle_rounded : Icons.diamond_rounded),
            label: Text(_cloudRewardBusy ? 'Claiming…' : claimed ? 'Reward claimed' : 'Claim 10 gems'),
          ),
        ),
      ]),
    );
  }
  Widget _conversationCard(Color surface, Color foreground, Color muted) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          await Navigator.of(context).push<void>(MaterialPageRoute(
            builder: (_) => ConversationPracticeScreen(
              onCompleted: widget.useCloudAssessment
                  ? (scenario, replies) async {
                      await FirebaseFunctions.instance
                          .httpsCallable('saveMyConversation')
                          .call({'scenario': scenario, 'replies': replies});
                    }
                  : null,
            ),
          ));
          if (mounted && widget.useCloudAssessment) await _loadProgress();
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _blue.withValues(alpha: .18)),
          ),
          child: Row(children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: _blue.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)),
              child: const Center(child: Icon(Icons.chat_bubble_outline_rounded, color: _blue, size: 25)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Conversation practice', style: TextStyle(color: foreground, fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 3),
              Text('Role-play at a café · Write your own replies', style: TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 5),
              Text('Scripted practice · No live AI yet', style: TextStyle(color: _blue, fontWeight: FontWeight.w800, fontSize: 10)),
            ])),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: muted),
          ]),
        ),
      ),
    );
  }

  Widget _conversationHistoryCard(Color surface, Color foreground, Color muted) {
    const names = {'cafe': 'Café', 'airport': 'Airport', 'hotel': 'Hotel'};
    final total = _conversationHistory.values.fold<int>(
      0, (sum, item) => sum + ((item['completedCount'] as int?) ?? 0));
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _blue.withValues(alpha: .16)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.cloud_done_outlined, color: _blue),
          const SizedBox(width: 8),
          Expanded(child: Text('Your conversation history',
              style: TextStyle(color: foreground, fontWeight: FontWeight.w800))),
          Text('$total completed', style: TextStyle(color: _blue, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 8),
        if (_conversationHistoryError != null)
          Text(_conversationHistoryError!, style: TextStyle(color: muted))
        else if (_conversationHistory.isEmpty)
          Text('Complete a café, airport or hotel role-play to see it saved here.',
              style: TextStyle(color: muted, fontSize: 12))
        else
          ..._conversationHistory.entries.map((entry) {
            final replies = entry.value['lastReplies'] as List<String>;
            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(names[entry.key] ?? entry.key,
                      style: TextStyle(color: foreground, fontWeight: FontWeight.w700))),
                  Text('×${entry.value['completedCount']}',
                      style: TextStyle(color: muted, fontSize: 12)),
                ]),
                if (replies.isNotEmpty)
                  Text('Last reply: ${replies.last}',
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: muted, fontSize: 12)),
              ]),
            );
          }),
      ]),
    );
  }

  Widget _storyCard(Color surface, Color foreground, Color muted) {
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () async {
          final key = widget.userKey;
          if (key == null || key.trim().isEmpty) {
            _showInfo('Story time', 'Sign in to save your story progress and rewards.');
            return;
          }
          final completed = await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => StoryPracticeScreen(userKey: key, useCloudRewards: widget.useCloudAssessment),
          ));
          if (completed == true) {
            if (widget.useCloudAssessment) {
              await _loadProgress();
            } else {
              final game = await GamificationStore.open(userKey: key);
              if (!mounted) return;
              setState(() => _gameProfile = game.profile);
            }
          }
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue.withValues(alpha: .18))),
          child: Row(children: [
            Container(width: 48, height: 48, decoration: BoxDecoration(color: _blue.withValues(alpha: .12), borderRadius: BorderRadius.circular(15)), child: const Center(child: Text('📚', style: TextStyle(fontSize: 25)))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Story time', style: TextStyle(color: foreground, fontWeight: FontWeight.w900, fontSize: 15)),
              const SizedBox(height: 3),
              Text('Visit a bookshop · Read, choose and learn', style: TextStyle(color: muted, fontSize: 11)),
              const SizedBox(height: 5),
              Text('First completion reward: 5 gems', style: TextStyle(color: _blue, fontWeight: FontWeight.w800, fontSize: 10)),
            ])),
            Icon(Icons.arrow_forward_ios_rounded, size: 16, color: muted),
          ]),
        ),
      ),
    );
  }
  Widget _achievementsCard(Color surface, Color foreground, Color muted) {
    final profile = _gameProfile;
    final cloud = widget.useCloudAssessment ? _cloudGame : null;
    final wallet = widget.useCloudAssessment ? _cloudWallet : null;
    final xp = cloud?.xp ?? profile?.xp ?? 0;
    final streak = cloud?.streakDays ?? profile?.streakDays ?? 0;
    final gems = wallet?.gems ?? profile?.gems ?? 0;
    final achievements = <({String title, String detail, IconData icon, bool earned})>[
      (title: 'First steps', detail: 'Earn 10 XP', icon: Icons.flag_rounded, earned: xp >= 10),
      (title: 'Committed learner', detail: 'Earn 100 XP', icon: Icons.workspace_premium_rounded, earned: xp >= 100),
      (title: 'Three-day flame', detail: 'Build a 3-day streak', icon: Icons.local_fire_department_rounded, earned: streak >= 3),
      (title: 'Gem saver', detail: 'Collect 20 gems', icon: Icons.diamond_rounded, earned: gems >= 20),
    ];
    final earned = achievements.where((item) => item.earned).length;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: _blue.withValues(alpha: .14))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.emoji_events_rounded, color: _blue),
          const SizedBox(width: 8),
          Expanded(child: Text('Lion achievements', style: TextStyle(color: foreground, fontWeight: FontWeight.w800))),
          Text('$earned/${achievements.length}', style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 9, runSpacing: 9, children: achievements.map((item) => Container(
          width: 145,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: item.earned ? _blue.withValues(alpha: .12) : muted.withValues(alpha: .07), borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(item.icon, color: item.earned ? _blue : muted, size: 21),
            const SizedBox(width: 7),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: foreground, fontSize: 11, fontWeight: FontWeight.w800)),
              Text(item.detail, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: muted, fontSize: 9)),
            ])),
            if (item.earned) Icon(Icons.check_circle_rounded, color: _blue, size: 15),
          ]),
        )).toList()),
      ]),
    );
  }
  Widget _progressCard() => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFE9B943), Color(0xFFC88918)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(23),
      boxShadow: [BoxShadow(color: _blue.withValues(alpha: .22), blurRadius: 18, offset: const Offset(0, 8))],
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Expanded(child: Text('Daily Activity', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w700))), Icon(Icons.calendar_today_rounded, color: Colors.white70, size: 19)]),
      const SizedBox(height: 17),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${(_todayProgress * 100).round()}%', style: TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800)),
        SizedBox(width: 8),
        Padding(padding: EdgeInsets.only(bottom: 6), child: Text('completed today', style: TextStyle(color: Colors.white70, fontSize: 12))),
      ]),
      const SizedBox(height: 10),
      ClipRRect(borderRadius: BorderRadius.circular(20), child: LinearProgressIndicator(value: _todayProgress, minHeight: 8, backgroundColor: const Color(0x66FFF1C9), valueColor: const AlwaysStoppedAnimation<Color>(Colors.white))),
      const SizedBox(height: 12),
      Text(_progressLoading ? 'Loading your progress…' : '$_completedDays of 28 days completed', style: const TextStyle(color: Colors.white, fontSize: 12)),
    ]),
  );

  Widget _sectionTitle(String title, String subtitle, Color foreground, Color muted) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Text(title, style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.w800)),
    const SizedBox(height: 3),
    Text(subtitle, style: TextStyle(color: muted, fontSize: 12)),
  ]);

  Widget _skillCard(Color surface, Color foreground, Color muted, String title, String subtitle, IconData icon, Color accent) {
    return InkWell(
      borderRadius: BorderRadius.circular(19),
      onTap: () => _selectActivity(title),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(19), border: Border.all(color: accent.withValues(alpha: .13))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
          Container(height: 37, width: 37, decoration: BoxDecoration(color: accent.withValues(alpha: .13), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: accent, size: 21)),
          const SizedBox(height: 9),
          Text(title, style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: muted, fontSize: 10)),
        ]),
      ),
    );
  }

  Widget _dailyList(Color surface, Color foreground, Color muted) {
    const items = [
      ('Vocabulary', Icons.translate_rounded), ('Grammar', Icons.spellcheck_rounded),
      ('Listening', Icons.headphones_rounded), ('Writing', Icons.edit_rounded),
      ('Reading', Icons.menu_book_rounded), ('Speaking', Icons.mic_none_rounded),
    ];
    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(19),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        for (var i = 0; i < items.length; i++) ...[
          ListTile(
            dense: true, leading: Icon(items[i].$2, color: _blue),
            title: Text(items[i].$1, style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: 13)),
            subtitle: Text(_progressStore?.completedActivities(_currentDay).contains(_activityId(items[i].$1)) == true ? 'Completed' : 'Not started', style: TextStyle(color: muted, fontSize: 11)),
            trailing: Icon(Icons.chevron_right_rounded, color: muted),
            onTap: () => _selectActivity(items[i].$1),
          ),
          if (i != items.length - 1) const Divider(height: 1, indent: 55),
        ],
      ]),
    );
  }

  Widget _learning(Color surface, Color foreground, Color muted) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
    children: [
      Text('Learning path', style: TextStyle(color: foreground, fontSize: 23, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      Text('Complete each unit to unlock the next one.', style: TextStyle(color: muted)),
      const SizedBox(height: 16),
      _coursePath(surface, foreground, muted),
      const SizedBox(height: 24),
      _mistakeReviewCard(surface, foreground, muted),
      const SizedBox(height: 24),
      Text('Learning overview', style: TextStyle(color: foreground, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 12),
      _progressCard(),
      const SizedBox(height: 18),
      _statTile(surface, foreground, muted, 'Days completed', '$_completedDays of 28', Icons.calendar_month_rounded),
      for (final skill in LearningSkillLabel.values)
        _statTile(surface, foreground, muted, '${skill.name} mistakes', '${_progressStore?.mistakesFor(skill.learningSkill) ?? 0}', skill.icon),
    ],
  );

  Widget _mistakeReviewCard(Color surface, Color foreground, Color muted) {
    final store = _progressStore;
    final skills = LearningSkillLabel.values
        .where((skill) => (store?.mistakesFor(skill.learningSkill) ?? 0) > 0)
        .toList();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE2A52B).withValues(alpha: .35))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.replay_circle_filled_rounded, color: Color(0xFFE2A52B)), const SizedBox(width: 8), Expanded(child: Text('Mistake review', style: TextStyle(color: foreground, fontWeight: FontWeight.w800)))]),
        const SizedBox(height: 6),
        Text('Revisit the skills where you have made mistakes.', style: TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 10),
        if (skills.isEmpty)
          Text('No recorded mistakes yet. Keep practicing!', style: TextStyle(color: muted, fontSize: 12))
        else
          for (final skill in skills)
            Material(
              color: surface,
              borderRadius: BorderRadius.circular(12),
              child: ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(skill.icon, color: _blue),
              title: Text(skill.name[0].toUpperCase() + skill.name.substring(1), style: TextStyle(color: foreground, fontWeight: FontWeight.w700)),
              subtitle: Text('${store!.mistakesFor(skill.learningSkill)} recorded mistakes', style: TextStyle(color: muted, fontSize: 11)),
              trailing: const Icon(Icons.arrow_forward_rounded, color: _blue),
              onTap: () => _selectActivity(skill.name[0].toUpperCase() + skill.name.substring(1)),
            ),
            ),
        if ((store?.recentMistakes ?? const <LearningMistake>[]).isNotEmpty) ...[
          const Divider(height: 22),
          Text('Recent incorrect answers', style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: 13)),
          const SizedBox(height: 8),
          for (final mistake in (store!.recentMistakes.take(3)))
            Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(color: muted.withValues(alpha: .06), borderRadius: BorderRadius.circular(13)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Day ${mistake.day} · ${mistake.skill}', style: TextStyle(color: _blue, fontSize: 10, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                Text(mistake.prompt, style: TextStyle(color: foreground, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 5),
                Text('Your answer: ${mistake.selectedAnswer}', style: TextStyle(color: Colors.red.shade700, fontSize: 11)),
                Text('Correct answer: ${mistake.correctAnswer}', style: TextStyle(color: Colors.green.shade700, fontSize: 11, fontWeight: FontWeight.w700)),
                Align(alignment: Alignment.centerRight, child: TextButton.icon(
                  onPressed: () => _reviewMistake(mistake),
                  icon: const Icon(Icons.replay_rounded, size: 16),
                  label: const Text('Practice this skill again'),
                )),
              ]),
            ),
        ],
      ]),
    );
  }
  Widget _coursePath(Color surface, Color foreground, Color muted) {
    const unitNames = [
      'First words', 'Everyday routines', 'People and places', 'Food and ordering',
      'At home', 'Around town', 'Travel basics', 'Daily conversations',
      'Past experiences', 'Plans and invitations', 'Work and study', 'Shopping',
      'Health and wellbeing', 'Getting directions', 'Stories and memories',
      'Making comparisons', 'Technology', 'Nature and weather',
      'Opinions and reasons', 'Social situations', 'Future possibilities',
      'Problem solving', 'Culture and traditions', 'News and media',
      'Advanced conversations', 'Expressing ideas', 'Fluent interactions',
      'Level review',
    ];
    return Column(
      children: [
        for (var day = 1; day <= 28; day++)
          _courseDayTile(
            day: day,
            name: unitNames[day - 1],
            surface: surface,
            foreground: foreground,
            muted: muted,
          ),
      ],
    );
  }

  Widget _courseDayTile({
    required int day,
    required String name,
    required Color surface,
    required Color foreground,
    required Color muted,
  }) {
    final completed = day <= _completedDays;
    final unlocked = day == _currentDay && day <= 28;
    final locked = !completed && !unlocked;
    final color = completed
        ? const Color(0xFF71834A)
        : unlocked
            ? _blue
            : muted.withValues(alpha: .55);
    final status = completed
        ? 'Unit completed'
        : unlocked
            ? 'Ready to learn'
            : 'Complete the previous unit to unlock';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: locked
              ? () => _showInfo('Unit $day locked', status)
              : completed
                  ? () => _showInfo('Unit completed', 'You have already passed this unit.')
                  : () => _selectActivity('Vocabulary'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    shape: BoxShape.circle,
                    border: Border.all(color: color, width: 2),
                  ),
                  child: Icon(
                    completed
                        ? Icons.check_rounded
                        : locked
                            ? Icons.lock_rounded
                            : Icons.play_arrow_rounded,
                    color: color,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('UNIT $day · $name',
                          style: TextStyle(color: foreground, fontWeight: FontWeight.w800, fontSize: 13)),
                      const SizedBox(height: 4),
                      Text(status, style: TextStyle(color: muted, fontSize: 11)),
                    ],
                  ),
                ),
                if (unlocked)
                  const Icon(Icons.arrow_forward_ios_rounded, size: 15, color: _blue)
                else if (completed)
                  const Icon(Icons.stars_rounded, color: Color(0xFFE2A52B))
                else
                  Icon(Icons.lock_outline_rounded, size: 18, color: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statTile(Color surface, Color foreground, Color muted, String title, String value, IconData icon) => Card(
    color: surface, elevation: 0, margin: const EdgeInsets.only(bottom: 9),
    child: ListTile(leading: Icon(icon, color: _blue), title: Text(title, style: TextStyle(color: foreground, fontWeight: FontWeight.w600)), trailing: Text(value, style: TextStyle(color: muted, fontWeight: FontWeight.w700))),
  );

  Widget _settings(Color surface, Color foreground, Color muted) => ListView(padding: const EdgeInsets.all(20), children: [
    Text('Settings', style: TextStyle(color: foreground, fontSize: 23, fontWeight: FontWeight.w800)),
    const SizedBox(height: 16),
    SwitchListTile(
      tileColor: surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text('Dark mode', style: TextStyle(color: foreground)),
      subtitle: Text('Choose your preferred appearance', style: TextStyle(color: muted)),
      value: _darkMode, onChanged: _setDarkMode,
    ),
    const SizedBox(height: 10),
    _settingsTile(surface, foreground, 'Shop', 'Spend gems to restore hearts', Icons.storefront_rounded, onTap: _openShop),
    if (widget.useCloudAssessment)
      _settingsTile(surface, foreground, 'Import device progress', 'One-time transfer to your cloud account', Icons.cloud_upload_rounded, onTap: _importLegacyProgress),
    if (widget.useCloudAssessment)
      _settingsTile(surface, foreground, 'Import mistake history', 'One-time transfer of up to 100 recent mistakes', Icons.history_rounded, onTap: _importLegacyMistakes),
    _settingsTile(surface, foreground, 'Lesson audio speed', '${_voiceRate.toStringAsFixed(2)}×', Icons.speed_rounded, onTap: _chooseVoiceSpeed),
    _settingsTile(surface, foreground, 'Sign out', 'Account options', Icons.logout_rounded, onTap: widget.onSignOut),
  ]);

  Widget _settingsTile(Color surface, Color foreground, String title, String subtitle, IconData icon, {VoidCallback? onTap}) => Card(
    color: surface, elevation: 0,
    child: ListTile(
      leading: Icon(icon, color: _blue),
      title: Text(title, style: TextStyle(color: foreground)),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap ?? () => _showInfo(title, 'This setting will be connected to account preferences.'),
    ),
  );

  Widget _community(Color surface, Color foreground, Color muted) => ListView(padding: const EdgeInsets.all(20), children: [
    Text('Community', style: TextStyle(color: foreground, fontSize: 23, fontWeight: FontWeight.w800)),
    const SizedBox(height: 8),
    Text('Learn together, encourage each other and practice speaking.', style: TextStyle(color: muted)),
    const SizedBox(height: 18),
    _communityTile(surface, foreground, 'Friends', 'Connect with other learners', Icons.people_alt_rounded),
    _communityTile(surface, foreground, 'Speaking groups', 'Practice English with peers', Icons.forum_rounded),
    _communityTile(surface, foreground, 'Weekly leaderboard', 'Celebrate learning progress', Icons.emoji_events_rounded),
    _communityTile(surface, foreground, 'Sharing privacy', 'Choose private or public sharing', Icons.privacy_tip_rounded),
  ]);

  Widget _communityTile(Color surface, Color foreground, String title, String subtitle, IconData icon) => Card(
    color: surface, elevation: 0, margin: const EdgeInsets.only(bottom: 10),
    child: ListTile(leading: Icon(icon, color: _blue), title: Text(title, style: TextStyle(color: foreground, fontWeight: FontWeight.w700)), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right_rounded), onTap: () => _showInfo(title, 'The feature needs its community backend and moderation rules.')),
  );


  Future<void> _importLegacyProgress() async {
    final game = _gameStore;
    if (game == null) {
      _showInfo('Import unavailable', 'Load your local learner profile before importing.');
      return;
    }
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import device progress?'),
        content: const Text(
          'This sends your current device XP, completed activity count, hearts, gems and study streak to your signed-in cloud account. It can only initialize an empty cloud wallet and progress record, and can be attempted only once. Since device data cannot be independently verified, imported rewards are capped (5,000 XP, 500 gems and 3,650 streak days).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Import once')),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    try {
      final profile = game.profile;
      final imported = await FirebaseGamificationRepository.open().importLegacyProgress(
        xp: profile.xp,
        completedActivityCount: profile.completedActivities,
        hearts: profile.hearts,
        gems: profile.gems,
        streakDays: profile.streakDays,
        lastStudyDate: profile.lastStudyDate ?? '',
      );
      if (!mounted) return;
      if (imported) {
        await _loadProgress();
        if (!mounted) return;
        _showInfo('Import complete', 'Your capped device progress was imported to your cloud account.');
      }
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      _showInfo(
        'Import not available',
        error.code == 'already-exists'
            ? 'Cloud progress already exists. Your local data was not changed or added again.'
            : 'The import could not be completed. Your local data remains available on this device.',
      );
    } catch (_) {
      if (!mounted) return;
      _showInfo('Import failed', 'Your local data remains available on this device. Please try again later.');
    }
  }

  Future<void> _importLegacyMistakes() async {
    final key = widget.userKey;
    if (key == null || key.trim().isEmpty) return;
    final local = await LearningProgressStore.open(userKey: key);
    final mistakes = local.recentMistakes.take(100).map((mistake) => mistake.toJson()).toList();
    if (!mounted) return;
    if (mistakes.isEmpty) {
      _showInfo('Nothing to import', 'There are no saved device mistakes to transfer.');
      return;
    }
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Import mistake history?'),
        content: Text('Transfer ${mistakes.length} recent incorrect answers from this device to your signed-in cloud account? This import can only be completed once. Your local history will not be deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Import once')),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    try {
      final response = await FirebaseFunctions.instance.httpsCallable('importMyLegacyMistakes').call({'mistakes': mistakes});
      final count = response.data is Map && response.data['count'] is int ? response.data['count'] as int : mistakes.length;
      await _loadProgress();
      if (!mounted) return;
      _showInfo('Import complete', '$count mistakes were transferred. Device history remains unchanged.');
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      _showInfo('Import not available', error.code == 'already-exists' ? 'Mistake history has already been imported to this cloud account.' : 'The import could not be completed. Your device history remains unchanged.');
    } catch (_) {
      if (!mounted) return;
      _showInfo('Import failed', 'Your device history remains unchanged. Please try again later.');
    }
  }

  Future<void> _openShop() async {
    final game = _gameStore;
    if (game == null) {
      _showInfo('Shop unavailable', 'Sign in and load your learner profile before using the shop.');
      return;
    }
    var buying = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, refreshDialog) {
          final cloudMode = widget.useCloudAssessment;
          final hearts = cloudMode ? _cloudWallet?.hearts : game.profile.hearts;
          final gems = cloudMode ? _cloudWallet?.gems : game.profile.gems;
          final canBuy = hearts != null && gems != null && hearts < 5 && gems >= 20 && !buying;
          return AlertDialog(
            title: const Text('Lion’s Reward Shop'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gems == null || hearts == null
                    ? 'Cloud wallet is unavailable.'
                    : 'Gems: $gems  ·  Hearts: $hearts/5'),
                const SizedBox(height: 12),
                const Text('Restore one heart for 20 gems.'),
                if (cloudMode) ...[
                  const SizedBox(height: 8),
                  const Text('Purchase is securely processed by Firebase.'),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: buying ? null : () => Navigator.pop(dialogContext),
                child: const Text('Close'),
              ),
              FilledButton.icon(
                onPressed: canBuy
                    ? () async {
                        refreshDialog(() => buying = true);
                        try {
                          if (cloudMode) {
                            final updated = await FirebaseWalletRepository.open().buyHeart();
                            if (!mounted) return;
                            setState(() => _cloudWallet = updated);
                          } else {
                            final paid = await game.spendGems(20);
                            if (!paid) {
                              refreshDialog(() => buying = false);
                              return;
                            }
                            await game.restoreHearts();
                            if (!mounted) return;
                            setState(() => _gameProfile = game.profile);
                          }
                          if (!mounted) return;
                          refreshDialog(() => buying = false);
                        } catch (_) {
                          if (!mounted) return;
                          refreshDialog(() => buying = false);
                          _showInfo('Purchase unavailable', 'The purchase could not be completed. Check your balance and try again.');
                        }
                      }
                    : null,
                icon: const Icon(Icons.favorite_rounded),
                label: Text(buying ? 'Processing…' : 'Buy heart · 20 gems'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showInfo(String title, String message) {
    if (!mounted) return;
    showDialog<void>(context: context, builder: (context) => AlertDialog(
      title: Text(title), content: Text(message),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
    ));
  }
}

enum LearningSkillLabel {
  grammar(Icons.spellcheck_rounded),
  vocabulary(Icons.translate_rounded),
  listening(Icons.headphones_rounded),
  reading(Icons.menu_book_rounded),
  speaking(Icons.record_voice_over_rounded),
  writing(Icons.edit_note_rounded);

  const LearningSkillLabel(this.icon);
  final IconData icon;

  LearningSkill get learningSkill => LearningSkill.values.byName(name);
}
