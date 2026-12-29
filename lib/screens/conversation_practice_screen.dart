import 'package:flutter/material.dart';

/// Scripted text role-play. Replies are checked with simple keyword rules;
/// this is not a live AI conversation or a grammar model.
typedef ConversationCompleted = Future<void> Function(String scenario, List<String> replies);

class ConversationPracticeScreen extends StatefulWidget {
  const ConversationPracticeScreen({super.key, this.onCompleted});

  final ConversationCompleted? onCompleted;

  @override
  State<ConversationPracticeScreen> createState() => _ConversationPracticeScreenState();
}

class _ConversationPracticeScreenState extends State<ConversationPracticeScreen> {
  final _controller = TextEditingController();
  static const _cafeTurns = <_Turn>[
    _Turn('Waiter', 'Hello! Welcome to Sunny Café. What would you like to drink?', ['tea', 'coffee', 'water'], 'You ordered a drink politely. Try adding “please” to sound friendlier.', 'A tea, please.'),
    _Turn('Waiter', 'Would you like anything to eat?', ['sandwich', 'cake', 'nothing', 'no'], 'Good response. You can say “No, thank you” or name a food.', 'A sandwich, please.'),
    _Turn('Waiter', 'Certainly. Would you like anything else?', ['no', 'nothing', 'that is all', 'that\'s all'], 'Nice! “That is all, thank you” is a natural way to finish.', 'That is all, thank you.'),
  ];
  static const _airportTurns = <_Turn>[
    _Turn('Check-in agent', 'Good morning. Where are you flying today?', ['london', 'dubai', 'kabul', 'herat', 'istanbul'], 'You told the agent your destination. You can also say “I am flying to…”.', 'I am flying to Dubai.'),
    _Turn('Check-in agent', 'May I see your passport, please?', ['here', 'passport'], 'Good response. “Here you are” is a polite way to hand over a document.', 'Here you are.'),
    _Turn('Check-in agent', 'Do you have any bags to check in?', ['yes', 'one', 'two', 'no', 'bag'], 'You answered the baggage question. Add the number of bags if needed.', 'Yes, I have one bag.'),
  ];
  static const _hotelTurns = <_Turn>[
    _Turn('Receptionist', 'Hello! Do you have a reservation?', ['yes', 'reservation', 'booking', 'no'], 'You answered about your booking. You can say “Yes, I have a reservation.”', 'Yes, I have a reservation.'),
    _Turn('Receptionist', 'Could I have your name, please?', ['my name', 'i am', 'this is'], 'You introduced yourself. Give your first and last name when checking in.', 'My name is Alex Smith.'),
    _Turn('Receptionist', 'Would you prefer a single room or a double room?', ['single', 'double'], 'You chose a room type. You can say “A single room, please.”', 'A single room, please.'),
  ];
  int _scenarioIndex = 0;
  List<_Turn> get _turns => [_cafeTurns, _airportTurns, _hotelTurns][_scenarioIndex];
  String get _scenarioTitle => ['☕  AT SUNNY CAFÉ', '✈️  AT THE AIRPORT', '🏨  AT THE HOTEL'][_scenarioIndex];
  String get _scenarioName => ['café', 'airport', 'hotel'][_scenarioIndex];
  final List<String> _history = [];
  int _step = 0;
  String? _feedback;
  bool _finished = false;
  bool _saving = false;
  String? _saveMessage;

  Future<void> _saveCompletedConversation() async {
    final callback = widget.onCompleted;
    if (callback == null || _saving) return;
    setState(() {
      _saving = true;
      _saveMessage = null;
    });
    try {
      final replies = _history
          .where((entry) => entry.startsWith('You: '))
          .map((entry) => entry.substring(5))
          .toList(growable: false);
      await callback(['cafe', 'airport', 'hotel'][_scenarioIndex], replies);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveMessage = 'Saved to your account.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _saveMessage = 'Could not sync this conversation. Try again later.';
      });
    }
  }

  void _submit() {
    final answer = _controller.text.trim();
    if (answer.isEmpty || _feedback != null) return;
    final normalized = answer.toLowerCase();
    final accepted = _turns[_step].keywords.any((keyword) => RegExp('\\b${RegExp.escape(keyword)}\\b').hasMatch(normalized));
    setState(() {
      _history.add('You: $answer');
      _feedback = accepted
          ? 'Good job! ${_turns[_step].tip}'
          : 'Keep going. One possible answer is: “${_turns[_step].example}”';
      _controller.clear();
    });
  }

  void _continue() {
    if (_feedback == null) return;
    final completes = _step == _turns.length - 1;
    setState(() {
      _feedback = null;
      if (completes) {
        _finished = true;
      } else {
        _step++;
      }
    });
    if (completes) _saveCompletedConversation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const brown = Color(0xFF49351F);
    const gold = Color(0xFFC88918);
    final turn = _turns[_step];
    return Scaffold(
      backgroundColor: const Color(0xFFFFF8E8),
      appBar: AppBar(title: const Text('Conversation practice'), backgroundColor: const Color(0xFFFFF8E8), foregroundColor: brown),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('CHOOSE A SCENARIO', style: TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: .8)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              ChoiceChip(label: const Text('Café'), selected: _scenarioIndex == 0, onSelected: _finished || _step != 0 || _history.isNotEmpty ? null : (_) => setState(() { _scenarioIndex = 0; _feedback = null; _controller.clear(); })),
              ChoiceChip(label: const Text('Airport'), selected: _scenarioIndex == 1, onSelected: _finished || _step != 0 || _history.isNotEmpty ? null : (_) => setState(() { _scenarioIndex = 1; _feedback = null; _controller.clear(); })),
              ChoiceChip(label: const Text('Hotel'), selected: _scenarioIndex == 2, onSelected: _finished || _step != 0 || _history.isNotEmpty ? null : (_) => setState(() { _scenarioIndex = 2; _feedback = null; _controller.clear(); })),
            ]),
            const SizedBox(height: 14),
            Text(_scenarioTitle, style: const TextStyle(color: gold, fontWeight: FontWeight.w900, letterSpacing: .8)),
            const SizedBox(height: 8),
            Text(_finished ? 'Conversation complete!' : 'Turn ${_step + 1} of ${_turns.length}', style: const TextStyle(color: brown, fontSize: 23, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            for (final item in _history)
              Align(alignment: Alignment.centerRight, child: Container(margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFFFE8B0), borderRadius: BorderRadius.circular(14)), child: Text(item, style: const TextStyle(color: brown)))),
            if (!_finished) ...[
              Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: gold.withValues(alpha: .25))), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(turn.speaker, style: const TextStyle(color: gold, fontWeight: FontWeight.w900)),
                const SizedBox(height: 6),
                Text(turn.prompt, style: const TextStyle(color: brown, fontSize: 18, height: 1.4)),
              ])),
              const SizedBox(height: 16),
              TextField(controller: _controller, enabled: _feedback == null, textCapitalization: TextCapitalization.sentences, decoration: InputDecoration(hintText: 'Write your reply in English…', filled: true, fillColor: Colors.white, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)))),
              const SizedBox(height: 10),
              if (_feedback != null) Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFFFFF0CE), borderRadius: BorderRadius.circular(14)), child: Text(_feedback!, style: const TextStyle(color: brown, fontWeight: FontWeight.w700))),
              FilledButton(onPressed: _feedback == null ? _submit : _continue, child: Text(_feedback == null ? 'Send reply' : 'Continue')),
            ] else ...[
              const Text('🦁', textAlign: TextAlign.center, style: TextStyle(fontSize: 58)),
              const Text('You completed the $_scenarioName role-play. Practise again to make your replies more natural.', textAlign: TextAlign.center, style: TextStyle(color: brown, height: 1.5)),
              const SizedBox(height: 12),
              if (_saving) const Center(child: CircularProgressIndicator()),
              if (_saveMessage != null)
                Text(_saveMessage!, textAlign: TextAlign.center,
                    style: const TextStyle(color: brown, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : () => setState(() {
                  _step = 0;
                  _history.clear();
                  _feedback = null;
                  _finished = false;
                  _saving = false;
                  _saveMessage = null;
                  _controller.clear();
                }),
                child: const Text('Practise again'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Back to learning')),
            ],
            const SizedBox(height: 12),
            const Text('Practice mode uses scripted prompts and keyword feedback. It does not use live AI or grade full grammar.', style: TextStyle(color: Color(0xFF8B765B), fontSize: 11)),
          ],
        ),
      ),
    );
  }
}

class _Turn {
  const _Turn(this.speaker, this.prompt, this.keywords, this.tip, this.example);
  final String speaker;
  final String prompt;
  final List<String> keywords;
  final String tip;
  final String example;
}
