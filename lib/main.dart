import 'package:flutter/material.dart';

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
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const LaskuriSivu(),
    );
  }
}

class LaitePreset {
  final String nimi;
  final double tehoW;
  final double tunnitPaivassa;

  const LaitePreset(this.nimi, this.tehoW, this.tunnitPaivassa);
}

enum Aikavali { paiva, kuukausi, vuosi }

class LaskuriSivu extends StatefulWidget {
  const LaskuriSivu({super.key});

  @override
  State<LaskuriSivu> createState() => _LaskuriSivuState();
}

class _LaskuriSivuState extends State<LaskuriSivu> {
  final List<LaitePreset> _presetit = const [
    LaitePreset('Sauna', 6000, 1.5),
    LaitePreset('Uuni', 2000, 1.0),
    LaitePreset('ILP', 900, 8.0),
    LaitePreset('Pelikone', 450, 3.0),
    LaitePreset('Jääkaappi', 120, 24.0),
  ];

  String _valittuLaite = 'Sauna';
  double _tehoW = 6000;
  double _tunnitPaivassa = 1.5;
  double _hintaSntPerKwh = 12.0; // snt / kWh
  Aikavali _aikavali = Aikavali.kuukausi;

  int get _kerroin {
    switch (_aikavali) {
      case Aikavali.paiva:
        return 1;
      case Aikavali.kuukausi:
        return 30;
      case Aikavali.vuosi:
        return 365;
    }
  }

  String get _aikavaliTeksti {
    switch (_aikavali) {
      case Aikavali.paiva:
        return 'päivässä';
      case Aikavali.kuukausi:
        return 'kuukaudessa (30 pv)';
      case Aikavali.vuosi:
        return 'vuodessa (365 pv)';
    }
  }

  double get _kulutusKwh => (_tehoW / 1000.0) * _tunnitPaivassa * _kerroin;

  double get _kustannusEuroa => _kulutusKwh * (_hintaSntPerKwh / 100.0);

  void _valitsePreset(LaitePreset preset) {
    setState(() {
      _valittuLaite = preset.nimi;
      _tehoW = preset.tehoW;
      _tunnitPaivassa = preset.tunnitPaivassa;
    });
  }

  void _naytaYhteenveto() {
    final viesti =
        '$_valittuLaite (${_tehoW.toStringAsFixed(0)} W, ${_tunnitPaivassa.toStringAsFixed(1)} h/pv): '
        '${_kulutusKwh.toStringAsFixed(2)} kWh / $_aikavaliTeksti = '
        '${_kustannusEuroa.toStringAsFixed(2)} € (hinta ${_hintaSntPerKwh.toStringAsFixed(1)} snt/kWh).';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Yhteenveto: $viesti')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sähkölaitelaskuri'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Text(
                      'Arvioitu kustannus ($_aikavaliTeksti)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_kustannusEuroa.toStringAsFixed(2)} €',
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Kulutus: ${_kulutusKwh.toStringAsFixed(2)} kWh',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<Aikavali>(
              segments: const [
                ButtonSegment(value: Aikavali.paiva, label: Text('Päivä')),
                ButtonSegment(value: Aikavali.kuukausi, label: Text('Kuukausi')),
                ButtonSegment(value: Aikavali.vuosi, label: Text('Vuosi')),
              ],
              selected: {_aikavali},
              onSelectionChanged: (set) {
                setState(() => _aikavali = set.first);
              },
            ),
            const SizedBox(height: 20),
            const Text('Pikavalinnat:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _presetit.map((preset) {
                final valittu = _valittuLaite == preset.nimi;
                return ChoiceChip(
                  label: Text('${preset.nimi} (${preset.tehoW.toInt()} W)'),
                  selected: valittu,
                  onSelected: (_) => _valitsePreset(preset),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text('Teho: ${_tehoW.toStringAsFixed(0)} W'),
            Slider(
              min: 5,
              max: 8000,
              divisions: 1599,
              value: _tehoW.clamp(5, 8000),
              onChanged: (val) => setState(() {
                _tehoW = val;
                _valittuLaite = 'Oma laite';
              }),
            ),
            const SizedBox(height: 8),
            Text('Käyttöaika: ${_tunnitPaivassa.toStringAsFixed(1)} h / päivä'),
            Slider(
              min: 0.1,
              max: 24.0,
              divisions: 239,
              value: _tunnitPaivassa.clamp(0.1, 24.0),
              onChanged: (val) => setState(() => _tunnitPaivassa = val),
            ),
            const SizedBox(height: 8),
            Text('Sähkön hinta: ${_hintaSntPerKwh.toStringAsFixed(1)} snt / kWh'),
            Slider(
              min: 0.0,
              max: 50.0,
              divisions: 500,
              value: _hintaSntPerKwh.clamp(0.0, 50.0),
              onChanged: (val) => setState(() => _hintaSntPerKwh = val),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _naytaYhteenveto,
              icon: const Icon(Icons.share),
              label: const Text('Muodosta yhteenveto'),
            ),
          ],
        ),
      ),
    );
  }
}
