import 'package:flutter/material.dart';

import 'placement_assessment_screen.dart';

/// First learning choice shown after a successful sign-in.
///
/// The callbacks are intentionally injected so this screen can be connected
/// to the existing lesson flow and a real placement engine without replacing
/// the app's current entry point.
class LearningStartScreen extends StatelessWidget {
  const LearningStartScreen({
    super.key,
    this.onStartFromZero,
    this.onTakePlacementTest,
    this.onPlacementCompleted,
  });

  final VoidCallback? onStartFromZero;
  final VoidCallback? onTakePlacementTest;
  final ValueChanged<PlacementResult>? onPlacementCompleted;

  void _openPlacementTest(BuildContext context) {
    if (onTakePlacementTest != null) {
      onTakePlacementTest!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlacementAssessmentScreen(
          onCompleted: onPlacementCompleted,
        ),
      ),
    );
  }

  static const _blue = Color(0xFF3478E5);
  static const _navy = Color(0xFF142B52);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FD),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.center,
                    child: Container(
                      width: 62,
                      height: 62,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(21),
                        gradient: const LinearGradient(
                          colors: [Color(0xFF67A5FF), Color(0xFF245CCB)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _blue.withValues(alpha: .22),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.school_rounded,
                          color: Colors.white, size: 31),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'Let’s begin your English journey',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _navy,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'یک مسیر یادگیری مناسب خودت انتخاب کن',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF7787A2),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 28),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final startCard = _ChoiceCard(
                        icon: Icons.rocket_launch_rounded,
                        title: 'Start from zero',
                        description:
                            'Build your English step by step with the 28-day learning plan.',
                        tag: 'Best for complete beginners',
                        primary: true,
                        onTap: onStartFromZero,
                      );
                      final placementCard = _ChoiceCard(
                        icon: Icons.assignment_turned_in_rounded,
                        title: 'Take a placement test',
                        description:
                            'Answer a short set of questions to estimate your current level.',
                        tag: 'Find your starting level',
                        primary: false,
                        onTap: () => _openPlacementTest(context),
                      );
                      if (constraints.maxWidth >= 620) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: startCard),
                            const SizedBox(width: 16),
                            Expanded(child: placementCard),
                          ],
                        );
                      }
                      return Column(
                        children: [
                          startCard,
                          const SizedBox(height: 14),
                          placementCard,
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 20),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.lock_outline_rounded,
                          size: 15, color: Color(0xFF8A98AD)),
                      SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Your learning progress will be saved as you go.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Color(0xFF8A98AD), fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.tag,
    required this.primary,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String tag;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = primary ? Colors.white : const Color(0xFF142B52);
    final muted = primary ? Colors.white70 : const Color(0xFF74839B);
    return Material(
      color: primary ? const Color(0xFF2869DA) : Colors.white,
      borderRadius: BorderRadius.circular(22),
      elevation: primary ? 5 : 0,
      shadowColor: const Color(0xFF2869DA).withValues(alpha: .2),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(19),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: primary
                ? null
                : Border.all(color: const Color(0xFFE3EAF5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 43,
                    width: 43,
                    decoration: BoxDecoration(
                      color: primary
                          ? Colors.white.withValues(alpha: .16)
                          : const Color(0xFFEAF2FF),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon,
                        color: primary ? Colors.white : const Color(0xFF3478E5),
                        size: 23),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded,
                      color: primary ? Colors.white : const Color(0xFF3478E5)),
                ],
              ),
              const SizedBox(height: 15),
              Text(title,
                  style: TextStyle(
                      color: foreground,
                      fontSize: 17,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(description,
                  style: TextStyle(color: muted, fontSize: 12, height: 1.45)),
              const SizedBox(height: 13),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: primary
                      ? Colors.white.withValues(alpha: .15)
                      : const Color(0xFFF0F5FD),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(tag,
                    style: TextStyle(
                        color: primary ? Colors.white : const Color(0xFF4F6F9E),
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
