import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';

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
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF3478E5)),
        useMaterial3: true,
      ),
      home: const AuthScreen(),
    );
  }
}
