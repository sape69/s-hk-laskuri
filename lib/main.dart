import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SahkolaskuriTesti());
}

class SahkolaskuriTesti extends StatefulWidget {
  const SahkolaskuriTesti({super.key});

  @override
  State<SahkolaskuriTesti> createState() => _SahkolaskuriTestiState();
}

class _SahkolaskuriTestiState extends State<SahkolaskuriTesti> {
  String _tila = 'Testi käynnissä...';

  @override
  void initState() {
    super.initState();
    _testaaTallennus();
  }

  Future<void> _testaaTallennus() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString('sahkolaskuri_testi', 'toimii');

      final tulos = prefs.getString('sahkolaskuri_testi');

      if (!mounted) return;

      setState(() {
        _tila = tulos == 'toimii'
            ? 'Tallennus toimii oikein!'
            : 'Tallennuksen lukeminen epäonnistui.';
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _tila = 'Tallennusvirhe: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Sähkölaskurin testi'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.bolt,
                  size: 75,
                  color: Colors.teal,
                ),
                const SizedBox(height: 20),
                Text(
                  _tila,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}