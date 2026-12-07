
import 'package:flutter/material.dart';

import 'screens/laskuri_sivu.dart';

void main() {
  runApp(const SahkolaskuriApp());
}

class SahkolaskuriApp extends StatelessWidget {
  const SahkolaskuriApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sähkölaitelaskuri',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.teal,
        ),
        useMaterial3: true,
      ),
      home: const LaskuriSivu(),
    );
  }
}
