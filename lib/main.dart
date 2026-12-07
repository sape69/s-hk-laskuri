
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'models/tallennettu_laite.dart';
import 'services/laite_varasto.dart';
import 'services/porssisahko_palvelu.dart';
import 'services/hinnan_paivitys_palvelu.dart';
import 'widgets/laite_muokkaus_dialogi.dart';
import 'widgets/tulos_kortti.dart';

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

class LaskuriSivu extends StatefulWidget {
  const LaskuriSivu({super.key});

  @override
  State<LaskuriSivu> createState() => _LaskuriSivuState();
}

class _LaskuriSivuState extends State<LaskuriSivu> {
  final LaiteVarasto _varasto = LaiteVarasto();
  final PorssisahkoPalvelu _porssiPalvelu = PorssisahkoPalvelu();

  late final HinnanPaivitysPalvelu _hinnanPaivitysPalvelu;

  PorssisahkoPaiva? _huomisenHinnat;
  bool _ladataanPorssihintoja = false;
  String? _porssihintaVirhe;

  final List<LaitePreset> _presetit = const [
    LaitePreset('Sauna', 6000, 1.5),
    LaitePreset('Uuni', 2000, 1.0),
    LaitePreset('ILP', 900, 8.0),
    LaitePreset('Pelikone', 450, 3.0),
    LaitePreset('Jääkaappi', 120, 24.0),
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

  @override
  void initState() {
    super.initState();

    _tehoController = TextEditingController(
      text: _tehoW.toStringAsFixed(0),
    );

    _hintaController = TextEditingController(
      text: _hintaSntPerKwh.toStringAsFixed(2),
    );

    _alustaLaitteet();

    // Haetaan huomisen hinnat heti sovelluksen käynnistyessä.
    _haeHuomisenHinnat();

    // Automaattinen tarkistus hoidetaan erillisessä palvelussa.
    _hinnanPaivitysPalvelu = HinnanPaivitysPalvelu(
      paivita: _paivitaAutomaattisesti,
    );

    _hinnanPaivitysPalvelu.kaynnista();
  }

  @override
  void dispose() {
    _hinnanPaivitysPalvelu.dispose();
    _porssiPalvelu.dispose();
    _tehoController.dispose();
    _hintaController.dispose();
    super.dispose();
  }

  Future<void> _haeHuomisenHinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_ladataanPorssihintoja) return;

    setState(() {
      _ladataanPorssihintoja = true;
      _porssihintaVirhe = null;
    });

    try {
      final paiva = await _porssiPalvelu.haeHuomisenHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _huomisenHinnat = paiva;
        _ladataanPorssihintoja = false;

        if (paiva == null) {
          _porssihintaVirhe =
              'Huomisen hinnat eivät ole vielä julkaistu.';
        } else {
          _porssihintaVirhe = null;
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataanPorssihintoja = false;
        _porssihintaVirhe =
            'Hintojen hakeminen epäonnistui. Tarkista internetyhteys '
            'tai yritä myöhemmin uudelleen.';
      });
    }
  }

  Future<bool> _paivitaAutomaattisesti() async {
    if (!mounted) return false;

    // Jos hinnat löytyivät jo manuaalisella päivityksellä,
    // automaattista tarkistusta ei enää tarvita.
    if (_huomisenHinnat != null) return true;

    await _haeHuomisenHinnat(
      ohitaValimuisti: true,
    );

    return mounted && _huomisenHinnat != null;
  }

  String _muotoileHinta(double hinta) {
    return '${hinta.toStringAsFixed(2).replaceAll('.', ',')} snt/kWh';
  }

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();
    final tunnit = paikallinen.hour.toString().padLeft(2, '0');
    final minuutit = paikallinen.minute.toString().padLeft(2, '0');

    return '$tunnit:$minuutit';
  }

  String _muotoilePaivamaara(String paivamaara) {
    try {
      final pvm = DateTime.parse(paivamaara);
      final paiva = pvm.day.toString().padLeft(2, '0');
      final kuukausi = pvm.month.toString().padLeft(2, '0');

      return '$paiva.$kuukausi.${pvm.year}';
    } catch (_) {
      return paivamaara;
    }
  }

  Future<void> _avaaHintalahde(String url) async {
    final uri = Uri.tryParse(url);

    if (uri == null) return;

    try {
      final avattu = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!avattu && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Hintalähteen avaaminen epäonnistui.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hintalähteen avaaminen epäonnistui.'),
        ),
      );
    }
  }

  Widget _rakennaHintatieto(
    String otsikko,
    String arvo,
    IconData kuvake, {
    Color? vari,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              kuvake,
              color: vari ?? Theme.of(context).colorScheme.primary,
              size: 21,
            ),
            const SizedBox(height: 8),
            Text(
              otsikko,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 4),
            Text(
              arvo,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rakennaPorssisahkoKortti() {
    final paiva = _huomisenHinnat;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  Icons.bolt,
                  color: Theme.of(context).colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Huomisen pörssisähkö',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      if (paiva != null)
                        Text(
                          _muotoilePaivamaara(paiva.paivamaara),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _ladataanPorssihintoja
                      ? null
                      : () => _haeHuomisenHinnat(
                            ohitaValimuisti: true,
                          ),
                  tooltip: 'Päivitä hinnat',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_ladataanPorssihintoja && paiva == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (paiva == null)
              Column(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 38,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _porssihintaVirhe ??
                        'Huomisen hintoja odotetaan.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Tarkistamme uusia hintoja automaattisesti '
                    '5 minuutin välein klo 13.00 alkaen.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _ladataanPorssihintoja
                        ? null
                        : () => _haeHuomisenHinnat(
                              ohitaValimuisti: true,
                            ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Hae hinnat uudelleen'),
                  ),
                ],
              )
            else ...[
              Row(
                children: [
                  _rakennaHintatieto(
                    'Keskihinta',
                    _muotoileHinta(paiva.keskihintaSntKwh),
                    Icons.show_chart,
                  ),
                  const SizedBox(width: 8),
                  _rakennaHintatieto(
                    'Halvin vartti',
                    paiva.halvin == null
                        ? '–'
                        : _muotoileHinta(
                            paiva.halvin!.hintaSntKwh,
                          ),
                    Icons.trending_down,
                    vari: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _rakennaHintatieto(
                    'Kallein vartti',
                    paiva.kallein == null
                        ? '–'
                        : _muotoileHinta(
                            paiva.kallein!.hintaSntKwh,
                          ),
                    Icons.trending_up,
                    vari: Colors.red,
                  ),
                  const SizedBox(width: 8),
                  _rakennaHintatieto(
                    'Hintajaksoja',
                    '${paiva.hinnat.length}',
                    Icons.access_time,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                'Huomisen halvimmat vartit',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              ...(() {
                final halvimmat = [...paiva.hinnat]
                  ..sort(
                    (a, b) => a.hintaSntKwh.compareTo(b.hintaSntKwh),
                  );

                return halvimmat.take(4).map((hinta) {
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.check_circle_outline,
                      color: Colors.green,
                    ),
                    title: Text(
                      '${_muotoileAika(hinta.alkaa)}–'
                      '${_muotoileAika(hinta.paattyy)}',
                    ),
                    trailing: Text(
                      _muotoileHinta(hinta.hintaSntKwh),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  );
                }).toList();
              })(),
              const Divider(height: 24),
              Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: const Text(
                    'Näytä kaikki huomisen hinnat',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    '${paiva.hinnat.length} hintajaksoa, 15 minuutin välein',
                  ),
                  children: [
                    ...paiva.hinnat.map((hinta) {
                      final onHalpa = paiva.halvin != null &&
                          hinta.hintaSntKwh ==
                              paiva.halvin!.hintaSntKwh;

                      return ListTile(
                        dense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 4,
                        ),
                        leading: Icon(
                          onHalpa
                              ? Icons.star
                              : Icons.access_time,
                          color: onHalpa ? Colors.green : null,
                          size: 20,
                        ),
                        title: Text(
                          '${_muotoileAika(hinta.alkaa)}–'
                          '${_muotoileAika(hinta.paattyy)}',
                        ),
                        trailing: Text(
                          _muotoileHinta(hinta.hintaSntKwh),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: onHalpa ? Colors.green : null,
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
              if (_ladataanPorssihintoja)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
            const Divider(height: 24),
            Center(
              child: TextButton.icon(
                onPressed: () => _avaaHintalahde(
                  paiva?.lahdeUrl ?? 'https://spotwatts.com/fi/fi',
                ),
                icon: const Icon(Icons.open_in_new, size: 16),
                label: const Text('Prices: Spotwatts'),
              ),
            ),
            const Text(
              'Pörssihinta sisältää ALV:n. Siirto, sähkövero ja '
              'sähköyhtiön marginaali eivät sisälly hintaan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _alustaLaitteet() async {
    final laitteet = await _varasto.lataaLaitteet();
    if (!mounted) return;

    setState(() {
      _tallennetutLaitteet = laitteet;
      _ladataan = false;
    });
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
          !_presetit.any(
            (p) => p.nimi == _valittuLaite && p.tehoW == rajattu,
          )) {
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
          !_presetit.any(
            (p) => p.nimi == _valittuLaite && p.tehoW == rajattu,
          )) {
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

  void _valitsePreset(LaitePreset preset) {
    setState(() {
      _valittuLaite = preset.nimi;
      _tehoW = preset.tehoW;
      _tunnitPaivassa = preset.tunnitPaivassa;
    });

    _synkronoiTehoKentta(preset.tehoW);
  }

  Future<void> _lisaaUusiLaite() async {
    final uusiLaite = await naytaUusiLaiteDialogi(
      context,
      oletusHinta: _hintaSntPerKwh,
    );

    if (uusiLaite == null || !mounted) return;

    setState(() {
      _tallennetutLaitteet.add(uusiLaite);
      _valittuLaite = uusiLaite.nimi;
      _tehoW = uusiLaite.tehoW;
      _tunnitPaivassa = uusiLaite.tunnitPaivassa;
      _hintaSntPerKwh = uusiLaite.hintaSntPerKwh;
    });

    _synkronoiTehoKentta(uusiLaite.tehoW);
    _synkronoiHintaKentta(uusiLaite.hintaSntPerKwh);

    await _varasto.tallennaLaitteet(_tallennetutLaitteet);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${uusiLaite.nimi} lisätty laitelistaan.'),
      ),
    );
  }

  Future<void> _muokkaaLaitetta(TallennettuLaite laite) async {
    final paivitetty = await naytaMuokkaaLaiteDialogi(
      context,
      laite: laite,
    );

    if (paivitetty == null || !mounted) return;

    setState(() {
      final index = _tallennetutLaitteet.indexWhere(
        (item) => item.id == laite.id,
      );

      if (index != -1) {
        _tallennetutLaitteet[index] = paivitetty;
      }
    });

    await _varasto.tallennaLaitteet(_tallennetutLaitteet);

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
            'Poistetaanko varmasti kaikki '
            '${_tallennetutLaitteet.length} tallennettua laitetta?',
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

    await _varasto.tallennaLaitteet(_tallennetutLaitteet);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tallennetut laitteet tyhjennetty.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _palautaOletuslaitteet() async {
    final palautetut = List<TallennettuLaite>.from(
      LaiteVarasto.oletusLaitteet,
    );

    setState(() {
      _tallennetutLaitteet = palautetut;
    });

    await _varasto.tallennaLaitteet(_tallennetutLaitteet);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Oletuslaitteet palautettu.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _poistaLaite(String id) async {
    setState(() {
      _tallennetutLaitteet.removeWhere(
        (laite) => laite.id == id,
      );
    });

    await _varasto.tallennaLaitteet(_tallennetutLaitteet);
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
            TulosKortti(
              aikavaliTeksti: _aikavaliTeksti,
              valittuLaite: _valittuLaite,
              tehoW: _tehoW,
              tunnitPaivassa: _tunnitPaivassa,
              hintaSntPerKwh: _hintaSntPerKwh,
              nykyinenKulutusKwh: _nykyinenKulutusKwh,
              nykyinenKustannusEuroa: _nykyinenKustannusEuroa,
              laitteidenMaara: _tallennetutLaitteet.length,
              yhteisKulutusKwh: _yhteisKulutusKwh,
              yhteisKustannusEuroa: _yhteisKustannusEuroa,
            ),
            const SizedBox(height: 16),

            _rakennaPorssisahkoKortti(),

            const SizedBox(height: 16),
            SegmentedButton<Aikavali>(
              segments: const [
                ButtonSegment(
                  value: Aikavali.paiva,
                  label: Text('Päivä'),
                ),
                ButtonSegment(
                  value: Aikavali.kuukausi,
                  label: Text('Kuukausi'),
                ),
                ButtonSegment(
                  value: Aikavali.vuosi,
                  label: Text('Vuosi'),
                ),
              ],
              selected: {_aikavali},
              onSelectionChanged: (set) {
                setState(() => _aikavali = set.first);
              },
            ),
            const SizedBox(height: 18),

            // Pieni pikavalinta valmiille laitteille.
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _presetit.any((p) => p.nimi == _valittuLaite)
                        ? _valittuLaite
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pikavalinta',
                      prefixIcon: Icon(Icons.electrical_services),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    hint: const Text('Valitse valmis laite'),
                    items: _presetit.map((preset) {
                      return DropdownMenuItem<String>(
                        value: preset.nimi,
                        child: Text(
                          '${preset.nimi} (${preset.tehoW.toInt()} W)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (nimi) {
                      if (nimi == null) return;

                      final preset = _presetit.firstWhere(
                        (p) => p.nimi == nimi,
                      );

                      _valitsePreset(preset);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Lisää uusi laite omilla tiedoilla',
                  onPressed: _lisaaUusiLaite,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _lisaaUusiLaite,
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Lisää uusi laite omilla tiedoilla'),
              ),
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
            Text(
              'Käyttöaika: '
              '${_tunnitPaivassa.toStringAsFixed(1)} h / päivä',
            ),
            Slider(
              min: 0.1,
              max: 24.0,
              divisions: 239,
              value: _tunnitPaivassa.clamp(0.1, 24.0),
              onChanged: (val) {
                setState(() => _tunnitPaivassa = val);
              },
            ),
            Text(
              'Sähkön hinta: '
              '${_hintaSntPerKwh.toStringAsFixed(2)} snt / kWh',
            ),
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
                        const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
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
                    icon: const Icon(
                      Icons.delete_sweep_outlined,
                      size: 18,
                    ),
                    label: const Text('Tyhjennä lista'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_ladataan)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_tallennetutLaitteet.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Ei tallennettuja laitteita. Lisää laite yllä '
                        'olevalla painikkeella tai palauta oletuslaitteet.',
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _palautaOletuslaitteet,
                        icon: const Icon(Icons.restore, size: 18),
                        label: const Text('Palauta oletuslaitteet'),
                      ),
                    ],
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
                      '${laite.nimi} '
                      '(${laite.tehoW.toStringAsFixed(0)} W)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${laite.tunnitPaivassa.toStringAsFixed(1)} h/pv '
                      '• ${laite.hintaSntPerKwh.toStringAsFixed(2)} snt/kWh '
                      '• ${kulutus.toStringAsFixed(2)} kWh',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${hinta.toStringAsFixed(2)} €',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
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
