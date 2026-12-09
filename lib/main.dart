
import 'package:flutter/material.dart';

import 'screens/laskuri_sivu.dart';
import 'services/hintahalytys_taustapalvelu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Ajastetaan sähkön hintahälytysten taustatarkistus.
  // Sovellus käynnistyy normaalisti myös siinä tapauksessa,
  // että taustatehtävän alustuksessa tapahtuu virhe.
  try {
    await HintahalytysTaustapalvelu.alustaJaAjasta();
  } catch (e, stackTrace) {
    debugPrint('Hintahälytysten taustapalvelun alustus epäonnistui: $e');
    debugPrintStack(stackTrace: stackTrace);
  }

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
