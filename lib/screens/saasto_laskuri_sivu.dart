import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';
import '../services/saasto_laskenta_palvelu.dart';
import '../services/kokonaishinta_asetukset_palvelu.dart';

/// Erillinen säästölaskurin sivu.
class SaastoLaskuriSivu extends StatefulWidget {
  const SaastoLaskuriSivu({super.key});

  @override
  State<SaastoLaskuriSivu> createState() => _SaastoLaskuriSivuState();
}

class _SaastoLaskuriSivuState extends State<SaastoLaskuriSivu> {
  final PorssisahkoPalvelu _palvelu = PorssisahkoPalvelu();
  final KokonaishintaAsetuksetPalvelu _asetuksetPalvelu =
      KokonaishintaAsetuksetPalvelu();

  List<PorssisahkoHinta> _hinnat = [];

  KokonaishintaAsetukset _asetukset =
      const KokonaishintaAsetukset();

  bool _ladataan = false;
  String? _virhe;

  double _tehoW = 2000;
  double _tunnit = 1;

  @override
  void initState() {
    super.initState();
    _haeAsetukset();
    _haeHinnat();
  }

  @override
  void dispose() {
    _palvelu.dispose();
    super.dispose();
  }

  Future<void> _haeAsetukset() async {
    final asetukset = await _asetuksetPalvelu.haeAsetukset();

    if (!mounted) return;

    setState(() {
      _asetukset = asetukset;
    });
  }

  Future<void> _haeHinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_ladataan) return;

    setState(() {
      _ladataan = true;
      _virhe = null;
    });

    try {
      final hinnat = await _palvelu.haeSeuraavan24hHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _hinnat = hinnat;
        _ladataan = false;

        if (hinnat.isEmpty) {
          _virhe = 'Hintatietoja ei ole tällä hetkellä saatavilla.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataan = false;
        _virhe =
            'Hintojen hakeminen epäonnistui. '
            'Tarkista internetyhteys ja yritä uudelleen.';
      });
    }
  }

  String _euroa(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _hinta(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} c/kWh';
  }

  String _aika(DateTime aika) {
    final paikallinen = aika.toLocal();
    final tunti = paikallinen.hour.toString().padLeft(2, '0');
    final minuutti = paikallinen.minute.toString().padLeft(2, '0');

    return '$tunti:$minuutti';
  }

  String _paivamaara(DateTime aika) {
    final paikallinen = aika.toLocal();
    final paiva = paikallinen.day.toString().padLeft(2, '0');
    final kuukausi = paikallinen.month.toString().padLeft(2, '0');

    return '$paiva.$kuukausi.${paikallinen.year}';
  }

  @override
  Widget build(BuildContext context) {
    final lisatSntKwh = _asetukset.lisatYhteensaSntKwh;

    final tulos = SaastoLaskentaPalvelu.laske(
      hinnat: _hinnat,
      tehoW: _tehoW,
      tunnit: _tunnit,
      lisatSntKwh: lisatSntKwh,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Säästölaskuri'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Päivitä hinnat',
            onPressed: _ladataan
                ? null
                : () => _haeHinnat(ohitaValimuisti: true),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _haeAsetukset();
          await _haeHinnat(ohitaValimuisti: true);
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _esittely(context),
            const SizedBox(height: 16),
            _laiteasetukset(context),
            const SizedBox(height: 16),
            if (_ladataan && _hinnat.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 12),
                      Text('Haetaan pörssisähkön hintoja...'),
                    ],
                  ),
                ),
              )
            else if (_virhe != null && _hinnat.isEmpty)
              _virheKortti(context)
            else if (tulos == null)
              _tyhjaTulos(context)
            else
              _tulosKortti(context, tulos),
            const SizedBox(height: 16),
            _lisatieto(context),
          ],
        ),
      ),
    );
  }

  Widget _esittely(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.savings_outlined,
                  size: 30,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'SÄÄSTÖLASKURI',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Selvitä, milloin sähkölaitteen käyttäminen '
              'on edullisinta. Laskuri etsii seuraavan '
              '24 tunnin halvimmat yhtenäiset käyttöajat.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _laiteasetukset(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LAITTEEN TIEDOT',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Laitteen teho'),
                Text(
                  '${_tehoW.toStringAsFixed(0)} W',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Slider(
              value: _tehoW,
              min: 100,
              max: 10000,
              divisions: 99,
              label: '${_tehoW.toStringAsFixed(0)} W',
              onChanged: (arvo) {
                setState(() {
                  _tehoW = arvo;
                });
              },
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Käyttöaika'),
                Text(
                  '${_tunnit.toStringAsFixed(2).replaceAll('.', ',')} h',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            Slider(
              value: _tunnit,
              min: 0.25,
              max: 12,
              divisions: 47,
              label:
                  '${_tunnit.toStringAsFixed(2).replaceAll('.', ',')} h',
              onChanged: (arvo) {
                setState(() {
                  _tunnit = arvo;
                });
              },
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _pikavalinta('Sauna 6 kW', 6000, 1),
                _pikavalinta('Pesukone 2 kW', 2000, 1),
                _pikavalinta('Astianpesukone 1,8 kW', 1800, 2),
                _pikavalinta('Varaaja 3 kW', 3000, 2),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _pikavalinta(String nimi, double teho, double tunnit) {
    final valittu = _tehoW == teho && _tunnit == tunnit;

    return ChoiceChip(
      label: Text(nimi),
      selected: valittu,
      onSelected: (_) {
        setState(() {
          _tehoW = teho;
          _tunnit = tunnit;
        });
      },
    );
  }

  Widget _tulosKortti(
    BuildContext context,
    SaastoLaskentaTulos tulos,
  ) {
    final saastoPositiivinen = tulos.saastoEuroa >= 0;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'LASKENNAN TULOS',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _tietoLaatikko(
                    context,
                    'Kulutus',
                    '${tulos.kulutusKwh.toStringAsFixed(2).replaceAll('.', ',')} kWh',
                    Icons.bolt,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _tietoLaatikko(
                    context,
                    'Keskihinta',
                    _hinta(tulos.keskihintaSntKwh),
                    Icons.show_chart,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _kustannusrivi(
              'Kustannus keskihinnalla',
              _euroa(tulos.keskimaarainenKustannusEuroa),
            ),
            _kustannusrivi(
              'Kustannus halvimpana aikana',
              _euroa(tulos.halvinKustannusEuroa),
              korostettu: true,
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: saastoPositiivinen
                    ? Colors.green.withValues(alpha: 0.10)
                    : Colors.orange.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    saastoPositiivinen
                        ? 'ARVIOITU SÄÄSTÖ'
                        : 'HALVIN AIKA ON KALLIIMPI',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _euroa(tulos.saastoEuroa.abs()),
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: saastoPositiivinen
                              ? Colors.green.shade700
                              : Colors.orange.shade800,
                        ),
                  ),
                  Text(
                    '${tulos.saastoProsenttia.abs().toStringAsFixed(1).replaceAll('.', ',')} %',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.access_time),
                      SizedBox(width: 8),
                      Text(
                        'HALVIN KÄYTTÖAJANKOHTA',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${_paivamaara(tulos.halvinAlkaa)} '
                    '${_aika(tulos.halvinAlkaa)}–'
                    '${_aika(tulos.halvinPaattyy)}',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Käyttöjakson keskihinta: '
                    '${_hinta(tulos.halvinHintaSntKwh)}',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Laskelma käyttää pörssisähkön hinnan lisäksi '
              'valittuja sähkönsiirron ja marginaalin lisähintoja. '
              'Pörssisähkön hinta sisältää ALV:n.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tietoLaatikko(
    BuildContext context,
    String otsikko,
    String arvo,
    IconData kuvake,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kuvake, size: 20),
          const SizedBox(height: 6),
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
    );
  }

  Widget _kustannusrivi(
    String otsikko,
    String arvo, {
    bool korostettu = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              otsikko,
              style: TextStyle(
                fontWeight:
                    korostettu ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
          Text(
            arvo,
            style: TextStyle(
              fontWeight:
                  korostettu ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _virheKortti(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(
              Icons.cloud_off,
              size: 38,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 10),
            Text(
              _virhe ?? 'Hintojen hakeminen epäonnistui.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _ladataan
                  ? null
                  : () => _haeHinnat(ohitaValimuisti: true),
              icon: const Icon(Icons.refresh),
              label: const Text('Yritä uudelleen'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tyhjaTulos(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.info_outline, size: 36),
            const SizedBox(height: 10),
            Text(
              _virhe ??
                  'Valitulle käyttöajalle ei löytynyt '
                  'sopivaa yhtenäistä hintajaksoa seuraavan '
                  '24 tunnin aikana.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (_hinnat.isEmpty)
              FilledButton.icon(
                onPressed: _ladataan
                    ? null
                    : () => _haeHinnat(ohitaValimuisti: true),
                icon: const Icon(Icons.refresh),
                label: const Text('Yritä uudelleen'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _lisatieto(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Laskelma perustuu saatavilla oleviin seuraavan '
                '24 tunnin pörssisähkön hintoihin ja tasaiseen '
                'tehonkulutukseen. Pörssisähkön hinnat sisältävät '
                'arvonlisäveron. Sähkönsiirto ja marginaali '
                'huomioidaan, jos ne on otettu käyttöön asetuksissa. '
                'Kiinteät maksut eivät sisälly laskelmaan. '
                'Todellinen säästö riippuu laitteen todellisesta '
                'kulutuksesta.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}