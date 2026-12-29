import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';

class MasterAiScreen extends StatefulWidget {
  const MasterAiScreen({super.key});

  @override
  State<MasterAiScreen> createState() => _MasterAiScreenState();
}

class _MasterAiScreenState extends State<MasterAiScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      text: 'Hi! I am your English coach. Write a sentence, ask a question, or tell me what you want to practise.',
      fromUser: false,
    ),
  ];
  bool _sending = false;

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty || _sending) return;
    _controller.clear();
    setState(() {
      _messages.add(_ChatMessage(text: message, fromUser: true));
      _sending = true;
    });
    _scrollToBottom();
    try {
      final callable = FirebaseFunctions.instance.httpsCallable(
        'askMasterAI',
        options: HttpsCallableOptions(timeout: const Duration(seconds: 45)),
      );
      final response = await callable.call(<String, dynamic>{'message': message});
      final data = response.data;
      final answer = data is Map && data['answer'] is String
          ? data['answer'] as String
          : 'I could not read the tutor response. Please try again.';
      if (!mounted) return;
      setState(() => _messages.add(_ChatMessage(text: answer, fromUser: false)));
    } on FirebaseFunctionsException catch (error) {
      if (!mounted) return;
      final message = error.code == 'failed-precondition'
          ? 'Master AI needs its secure Gemini key configured in Firebase before it can answer.'
          : error.code == 'unauthenticated'
              ? 'Please sign in again to use Master AI.'
              : 'I could not connect to the AI tutor. Please try again in a moment.';
      setState(() => _messages.add(_ChatMessage(text: message, fromUser: false, isError: true)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _messages.add(const _ChatMessage(
        text: 'Something went wrong while contacting the tutor. Please try again.',
        fromUser: false,
        isError: true,
      )));
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Text('🦁', style: TextStyle(fontSize: 25)),
            SizedBox(width: 9),
            Text('Master AI Coach'),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
                itemCount: _messages.length + (_sending ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _messages.length) {
                    return const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: Text('Master AI is thinking…'),
                      ),
                    );
                  }
                  final message = _messages[index];
                  return Align(
                    alignment: message.fromUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                      decoration: BoxDecoration(
                        color: message.fromUser
                            ? const Color(0xFFE2A52B)
                            : message.isError
                                ? const Color(0xFFFFE8E5)
                                : const Color(0xFFF2F4F7),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: SelectableText(
                        message.text,
                        style: TextStyle(
                          height: 1.5,
                          color: message.fromUser ? Colors.white : const Color(0xFF26364A),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Ask or practise English…',
                        filled: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _sending ? null : _send,
                    icon: const Icon(Icons.send_rounded),
                    tooltip: 'Send',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.fromUser, this.isError = false});
  final String text;
  final bool fromUser;
  final bool isError;
}
