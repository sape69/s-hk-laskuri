import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class TallennettuLaite {
  final String id;
  final String nimi;
  final double tehoW;
  final double tunnitPaivassa;
  final double hintaSntPerKwh;

  const TallennettuLaite({
    required this.id,
    required this.nimi,
    required this.tehoW,
    required this.tunnitPaivassa,
    required this.hintaSntPerKwh,
  });

  TallennettuLaite copyWith({
    String? id,
    String? nimi,
    double? tehoW,
    double? tunnitPaivassa,
    double? hintaSntPerKwh,
  }) {
    return TallennettuLaite(
      id: id ?? this.id,
      nimi: nimi ?? this.nimi,
      tehoW: tehoW ?? this.tehoW,
      tunnitPaivassa: tunnitPaivassa ?? this.tunnitPaivassa,
      hintaSntPerKwh: hintaSntPerKwh ?? this.hintaSntPerKwh,
    );
  }

  double kulutusKwh(int kerroin) => (tehoW / 1000.0) * tunnitPaivassa * kerroin;

  double kustannusEuroa(int kerroin) =>
      kulutusKwh(kerroin) * (hintaSntPerKwh / 100.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'nimi': nimi,
        'tehoW': tehoW,
        'tunnitPaivassa': tunnitPaivassa,
        'hintaSntPerKwh': hintaSntPerKwh,
      };

  factory TallennettuLaite.fromJson(Map<String, dynamic> json) =>
      TallennettuLaite(
        id: json['id'] as String,
        nimi: json['nimi'] as String,
        tehoW: (json['tehoW'] as num).toDouble(),
        tunnitPaivassa: (json['tunnitPaivassa'] as num).toDouble(),
        hintaSntPerKwh: (json['hintaSntPerKwh'] as num).toDouble(),
      );
}

enum Aikavali { paiva, kuukausi, vuosi }

class LaskuriSivu extends StatefulWidget {
  const LaskuriSivu({super.key});

  @override
  State<LaskuriSivu> createState() => _LaskuriSivuState();
}

class _LaskuriSivuState extends State<LaskuriSivu> {
  static const String _storageKey = 'tallennetut_laitteet_v1';

  final List<LaitePreset> _presetit = const [
    LaitePreset('Sauna', 6000, 1.5),
    LaitePreset('Uuni', 2000, 1.0),
    LaitePreset('ILP', 900, 8.0),
    LaitePreset('Pelikone', 450, 3.0),
    LaitePreset('Jääkaappi', 120, 24.0),
  ];

  final List<TallennettuLaite> _oletusLaitteet = const [
    TallennettuLaite(
      id: 'init-1',
      nimi: 'Jääkaappi',
      tehoW: 120,
      tunnitPaivassa: 24.0,
      hintaSntPerKwh: 12.0,
    ),
    TallennettuLaite(
      id: 'init-2',
      nimi: 'Pelikone',
      tehoW: 450,
      tunnitPaivassa: 3.0,
      hintaSntPerKwh: 12.0,
    ),
  ];

  late final TextEditingController _tehoController;
  late final TextEditingController _hintaController;

  List<TallennettuLaite> _tallennetutLaitteet = [];
  bool _ladataan = true;

  String _valittuLaite = 'Sauna';
  double _tehoW = 6000;
  double _tunnitPaivassa = 1.5;
  double _hintaSntPerKwh = 12.0;
  Aikavali _aikavali = Aikavali.kuukausi;
  int _laskuriId = 100;

  @override
  void initState() {
    super.initState();
    _tehoController = TextEditingController(text: _tehoW.toStringAsFixed(0));
    _hintaController =
        TextEditingController(text: _hintaSntPerKwh.toStringAsFixed(2));
    _lataaLaitteet();
  }

  @override
  void dispose() {
    _tehoController.dispose();
    _hintaController.dispose();
    super.dispose();
  }

  double? _parseNumero(String syote) {
    final siisti = syote.replaceAll(',', '.').trim();
    return double.tryParse(siisti);
  }

  void _synkronoiTehoKentta(double uusiTeho) {
    final teksti = uusiTeho.toStringAsFixed(0);
    if (_tehoController.text != teksti) {
      _tehoController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(offset: teksti.length),
      );
    }
  }

  void _synkronoiHintaKentta(double uusiHinta) {
    final teksti = uusiHinta.toStringAsFixed(2);
    if (_hintaController.text != teksti) {
      _hintaController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(offset: teksti.length),
      );
    }
  }

  void _asetaTeho(double arvo, {bool merkitseOmaksi = true}) {
    final rajattu = arvo.clamp(1.0, 50000.0);
    setState(() {
      _tehoW = rajattu;
      if (merkitseOmaksi &&
          _valittuLaite != 'Oma laite' &&
          !_presetit.any((p) => p.nimi == _valittuLaite && p.tehoW == rajattu)) {
        _valittuLaite = 'Oma laite';
      }
    });
    _synkronoiTehoKentta(rajattu);
  }

  void _asetaHinta(double arvo) {
    final rajattu = arvo.clamp(0.0, 200.0);
    setState(() {
      _hintaSntPerKwh = rajattu;
    });
    _synkronoiHintaKentta(rajattu);
  }

  void _kasitteleTehoSyote(String syote) {
    final parsed = _parseNumero(syote);
    if (parsed == null) return;
    final rajattu = parsed.clamp(1.0, 50000.0);
    setState(() {
      _tehoW = rajattu;
      if (_valittuLaite != 'Oma laite' &&
          !_presetit.any((p) => p.nimi == _valittuLaite && p.tehoW == rajattu)) {
        _valittuLaite = 'Oma laite';
      }
    });
  }

  void _kasitteleHintaSyote(String syote) {
    final parsed = _parseNumero(syote);
    if (parsed == null) return;
    final rajattu = parsed.clamp(0.0, 200.0);
    setState(() {
      _hintaSntPerKwh = rajattu;
    });
  }

  Future<void> _lataaLaitteet() async {
    final prefs = await SharedPreferences.getInstance();
    final tallennettuJson = prefs.getString(_storageKey);

    if (!mounted) return;

    if (tallennettuJson == null) {
      setState(() {
        _tallennetutLaitteet = List<TallennettuLaite>.from(_oletusLaitteet);
        _ladataan = false;
      });
      await _tallennaLaitteetLevylle();
      return;
    }

    try {
      final List<dynamic> decoded = jsonDecode(tallennettuJson) as List<dynamic>;
      final laitteet = decoded
          .map((item) => TallennettuLaite.fromJson(item as Map<String, dynamic>))
          .toList();

      setState(() {
        _tallennetutLaitteet = laitteet;
        _ladataan = false;
      });
    } catch (_) {
      setState(() {
        _tallennetutLaitteet = List<TallennettuLaite>.from(_oletusLaitteet);
        _ladataan = false;
      });
    }
  }

  Future<void> _tallennaLaitteetLevylle() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      _tallennetutLaitteet.map((laite) => laite.toJson()).toList(),
    );
    await prefs.setString(_storageKey, encoded);
  }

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

  double get _nykyinenKulutusKwh =>
      (_tehoW / 1000.0) * _tunnitPaivassa * _kerroin;

  double get _nykyinenKustannusEuroa =>
      _nykyinenKulutusKwh * (_hintaSntPerKwh / 100.0);

  double get _yhteisKulutusKwh => _tallennetutLaitteet.fold(
        0.0,
        (summa, laite) => summa + laite.kulutusKwh(_kerroin),
      );

  double get _yhteisKustannusEuroa => _tallennetutLaitteet.fold(
        0.0,
        (summa, laite) => summa + laite.kustannusEuroa(_kerroin),
      );

  String _muodostaYhteenvetoTeksti() {
    final buffer = StringBuffer()
      ..writeln('Sähkölaitelaskuri – yhteenveto ($_aikavaliTeksti):')
      ..writeln(
        '• Tämä laskelma ($_valittuLaite, ${_tehoW.toStringAsFixed(0)} W, ${_tunnitPaivassa.toStringAsFixed(1)} h/pv, ${_hintaSntPerKwh.toStringAsFixed(2)} snt/kWh): '
        '${_nykyinenKulutusKwh.toStringAsFixed(2)} kWh / ${_nykyinenKustannusEuroa.toStringAsFixed(2)} €',
      )
      ..writeln(
        '• Tallennetut laitteet yhteensä (${_tallennetutLaitteet.length} kpl): '
        '${_yhteisKulutusKwh.toStringAsFixed(2)} kWh / ${_yhteisKustannusEuroa.toStringAsFixed(2)} €',
      );
    return buffer.toString().trimRight();
  }

  Future<void> _kopioiYhteenveto() async {
    final teksti = _muodostaYhteenvetoTeksti();
    await Clipboard.setData(ClipboardData(text: teksti));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Yhteenveto kopioitu leikepöydälle.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _valitsePreset(LaitePreset preset) {
    setState(() {
      _valittuLaite = preset.nimi;
      _tehoW = preset.tehoW;
      _tunnitPaivassa = preset.tunnitPaivassa;
    });
    _synkronoiTehoKentta(preset.tehoW);
  }

  Future<String?> _kysyLaitteenNimi() async {
    final controller = TextEditingController(text: _valittuLaite);
    final tulos = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Nimeä laite'),
          content: TextField(
            controller: controller,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Laitteen nimi',
              hintText: 'esim. Lattialämmitys',
              border: OutlineInputBorder(),
            ),
            onSubmitted: (value) {
              final siisti = value.trim();
              Navigator.of(dialogContext).pop(
                siisti.isEmpty ? 'Oma laite' : siisti,
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(null),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () {
                final siisti = controller.text.trim();
                Navigator.of(dialogContext).pop(
                  siisti.isEmpty ? 'Oma laite' : siisti,
                );
              },
              child: const Text('Tallenna'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    return tulos;
  }

  Future<void> _tallennaLaiteListaan() async {
    final nimi = await _kysyLaitteenNimi();
    if (nimi == null || !mounted) return;

    setState(() {
      _laskuriId += 1;
      _valittuLaite = nimi;
      _tallennetutLaitteet.add(
        TallennettuLaite(
          id: 'laite-${DateTime.now().millisecondsSinceEpoch}-$_laskuriId',
          nimi: nimi,
          tehoW: _tehoW,
          tunnitPaivassa: _tunnitPaivassa,
          hintaSntPerKwh: _hintaSntPerKwh,
        ),
      );
    });

    await _tallennaLaitteetLevylle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$nimi tallennettu pysyvästi.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _muokkaaLaitetta(TallennettuLaite laite) async {
    final nimiController = TextEditingController(text: laite.nimi);
    final tehoController =
        TextEditingController(text: laite.tehoW.toStringAsFixed(0));
    final tunnitController =
        TextEditingController(text: laite.tunnitPaivassa.toStringAsFixed(1));
    final hintaController =
        TextEditingController(text: laite.hintaSntPerKwh.toStringAsFixed(2));
    String? virheTeksti;

    final paivitetty = await showDialog<TallennettuLaite>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Muokkaa laitetta'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nimiController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Nimi',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tehoController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Teho (W)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: tunnitController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Käyttöaika (h / päivä)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: hintaController,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Sähkön hinta (snt / kWh)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    if (virheTeksti != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        virheTeksti!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(null),
                  child: const Text('Peruuta'),
                ),
                FilledButton(
                  onPressed: () {
                    final teho = _parseNumero(tehoController.text);
                    final tunnit = _parseNumero(tunnitController.text);
                    final hinta = _parseNumero(hintaController.text);

                    if (teho == null || teho <= 0 || teho > 50000) {
                      setDialogState(() {
                        virheTeksti = 'Syötä kelvollinen teho (1–50000 W).';
                      });
                      return;
                    }
                    if (tunnit == null || tunnit < 0 || tunnit > 24) {
                      setDialogState(() {
                        virheTeksti =
                            'Syötä kelvollinen käyttöaika (0–24 h/pv).';
                      });
                      return;
                    }
                    if (hinta == null || hinta < 0 || hinta > 200) {
                      setDialogState(() {
                        virheTeksti =
                            'Syötä kelvollinen hinta (0–200 snt/kWh).';
                      });
                      return;
                    }

                    final siistiNimi = nimiController.text.trim();
                    Navigator.of(dialogContext).pop(
                      laite.copyWith(
                        nimi: siistiNimi.isEmpty ? 'Oma laite' : siistiNimi,
                        tehoW: teho,
                        tunnitPaivassa: tunnit,
                        hintaSntPerKwh: hinta,
                      ),
                    );
                  },
                  child: const Text('Tallenna'),
                ),
              ],
            );
          },
        );
      },
    );

    nimiController.dispose();
    tehoController.dispose();
    tunnitController.dispose();
    hintaController.dispose();

    if (paivitetty == null || !mounted) return;

    setState(() {
      final index = _tallennetutLaitteet.indexWhere((item) => item.id == laite.id);
      if (index != -1) {
        _tallennetutLaitteet[index] = paivitetty;
      }
    });

    await _tallennaLaitteetLevylle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${paivitetty.nimi} päivitetty.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _tyhjennaListaVarmistuksella() async {
    if (_tallennetutLaitteet.isEmpty) return;

    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tyhjennä lista'),
          content: Text(
            'Poistetaanko varmasti kaikki ${_tallennetutLaitteet.length} tallennettua laitetta?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tyhjennä'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _tallennetutLaitteet.clear();
    });

    await _tallennaLaitteetLevylle();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tallennetut laitteet tyhjennetty.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _poistaLaite(String id) async {
    setState(() {
      _tallennetutLaitteet.removeWhere((laite) => laite.id == id);
    });
    await _tallennaLaitteetLevylle();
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
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Text(
                      'Tämä laskelma ($_aikavaliTeksti)',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_nykyinenKustannusEuroa.toStringAsFixed(2)} €',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      '${_nykyinenKulutusKwh.toStringAsFixed(2)} kWh',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const Divider(height: 20),
                    Text(
                      'Tallennetut laitteet yhteensä (${_tallennetutLaitteet.length} kpl)',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_yhteisKustannusEuroa.toStringAsFixed(2)} €  •  ${_yhteisKulutusKwh.toStringAsFixed(2)} kWh',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _kopioiYhteenveto,
                      icon: const Icon(Icons.copy, size: 18),
                      label: const Text('Kopioi yhteenveto'),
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
            const SizedBox(height: 18),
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
            const SizedBox(height: 18),
            Text('Teho: ${_tehoW.toStringAsFixed(0)} W'),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _asetaTeho(_tehoW - 50),
                  icon: const Icon(Icons.remove),
                  tooltip: '-50 W',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _tehoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Teho (W)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _kasitteleTehoSyote,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => _asetaTeho(_tehoW + 50),
                  icon: const Icon(Icons.add),
                  tooltip: '+50 W',
                ),
              ],
            ),
            Slider(
              min: 5,
              max: 8000,
              divisions: 1599,
              value: _tehoW.clamp(5, 8000),
              onChanged: (val) => _asetaTeho(val),
            ),
            Text('Käyttöaika: ${_tunnitPaivassa.toStringAsFixed(1)} h / päivä'),
            Slider(
              min: 0.1,
              max: 24.0,
              divisions: 239,
              value: _tunnitPaivassa.clamp(0.1, 24.0),
              onChanged: (val) => setState(() => _tunnitPaivassa = val),
            ),
            Text('Sähkön hinta: ${_hintaSntPerKwh.toStringAsFixed(2)} snt / kWh'),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  onPressed: () => _asetaHinta(_hintaSntPerKwh - 0.5),
                  icon: const Icon(Icons.remove),
                  tooltip: '-0,5 snt/kWh',
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _hintaController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Hinta (snt/kWh)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onChanged: _kasitteleHintaSyote,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => _asetaHinta(_hintaSntPerKwh + 0.5),
                  icon: const Icon(Icons.add),
                  tooltip: '+0,5 snt/kWh',
                ),
              ],
            ),
            Slider(
              min: 0.0,
              max: 50.0,
              divisions: 500,
              value: _hintaSntPerKwh.clamp(0.0, 50.0),
              onChanged: (val) => _asetaHinta(val),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _tallennaLaiteListaan,
              icon: const Icon(Icons.add),
              label: const Text('Tallenna laite listaan'),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Tallennetut laitteet',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                if (_tallennetutLaitteet.isNotEmpty)
                  TextButton.icon(
                    onPressed: _tyhjennaListaVarmistuksella,
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                    label: const Text('Tyhjennä lista'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_ladataan)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_tallennetutLaitteet.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Ei tallennettuja laitteita. Lisää laite yllä olevalla napilla.',
                  ),
                ),
              )
            else
              ..._tallennetutLaitteet.map((laite) {
                final kulutus = laite.kulutusKwh(_kerroin);
                final hinta = laite.kustannusEuroa(_kerroin);
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      '${laite.nimi} (${laite.tehoW.toStringAsFixed(0)} W)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      '${laite.tunnitPaivassa.toStringAsFixed(1)} h/pv • ${laite.hintaSntPerKwh.toStringAsFixed(2)} snt/kWh • ${kulutus.toStringAsFixed(2)} kWh',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${hinta.toStringAsFixed(2)} €',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _muokkaaLaitetta(laite),
                          tooltip: 'Muokkaa',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _poistaLaite(laite.id),
                          tooltip: 'Poista',
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
