
import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SahkolaskuriTesti());
}

class SahkolaskuriTesti extends StatelessWidget {
  const SahkolaskuriTesti({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sähkölaskuri testi',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Sähkölaskuri'),
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.bolt,
                size: 80,
                color: Colors.teal,
              ),
              SizedBox(height: 20),
              Text(
                'Sovellus käynnistyy oikein!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: 8),
              Text('Käynnistystesti onnistui.'),
            ],
          ),
        ),
      ),
    );
  }
}
