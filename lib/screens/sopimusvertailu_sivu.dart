
import 'package:flutter/material.dart';

import '../services/historiallinen_hintapalvelu.dart';

enum Vertailujakso {
  edellinenKuukausi,
  kolmeKuukautta,
  kaksitoistaKuukautta,
  edellinenVuosi,
}

class SopimusvertailuSivu extends StatefulWidget {
  const SopimusvertailuSivu({super.key});

  @override
  State<SopimusvertailuSivu> createState() =>
      _SopimusvertailuSivuState();
}

class _SopimusvertailuSivuState
    extends State<SopimusvertailuSivu> {
  final HistoriallinenHintaPalvelu _palvelu =
      HistoriallinenHintaPalvelu();

  final TextEditingController _kulutusController =
      TextEditingController(text: '15000');

  final TextEditingController _kiinteaHintaController =
      TextEditingController(text: '8,50');

  final TextEditingController _kiinteaPerusmaksuController =
      TextEditingController(text: '4,90');

  final TextEditingController _marginaaliController =
      TextEditingController(text: '0,50');

  final TextEditingController _porssiPerusmaksuController =
      TextEditingController(text: '4,90');

  Vertailujakso _valittuJakso =
      Vertailujakso.edellinenKuukausi;

  List<HistoriallinenPaivahinta> _paivahinnat = [];

  bool _ladataan = false;
  String? _virhe;

  @override
  void initState() {
    super.initState();
    _haeHistoriallisetHinnat();
  }

  @override
  void dispose() {
    _palvelu.dispose();
    _kulutusController.dispose();
    _kiinteaHintaController.dispose();
    _kiinteaPerusmaksuController.dispose();
    _marginaaliController.dispose();
    _porssiPerusmaksuController.dispose();
    super.dispose();
  }

  double _numero(String teksti, {double oletus = 0}) {
    final siisti = teksti
        .replaceAll(',', '.')
        .replaceAll(' ', '')
        .trim();

    return double.tryParse(siisti) ?? oletus;
  }

  DateTime get _alkuPaiva {
    final nyt = DateTime.now();

    switch (_valittuJakso) {
      case Vertailujakso.edellinenKuukausi:
        return DateTime(nyt.year, nyt.month - 1, 1);

      case Vertailujakso.kolmeKuukautta:
        return DateTime(nyt.year, nyt.month - 3, 1);

      case Vertailujakso.kaksitoistaKuukautta:
        return DateTime(nyt.year, nyt.month - 12, 1);

      case Vertailujakso.edellinenVuosi:
        return DateTime(nyt.year - 1, 1, 1);
    }
  }

  DateTime get _loppuPaiva {
    final nyt = DateTime.now();

    switch (_valittuJakso) {
      case Vertailujakso.edellinenKuukausi:
      case Vertailujakso.kolmeKuukautta:
      case Vertailujakso.kaksitoistaKuukautta:
        return DateTime(nyt.year, nyt.month, 0);

      case Vertailujakso.edellinenVuosi:
        return DateTime(nyt.year - 1, 12, 31);
    }
  }

  int get _paivienMaara {
    return _loppuPaiva.difference(_alkuPaiva).inDays + 1;
  }

  int get _kuukausienMaara {
    return (_loppuPaiva.year - _alkuPaiva.year) * 12 +
        _loppuPaiva.month -
        _alkuPaiva.month +
        1;
  }

  String _paivamaara(DateTime paiva) {
    final p = paiva.day.toString().padLeft(2, '0');
    final k = paiva.month.toString().padLeft(2, '0');

    return '$p.$k.${paiva.year}';
  }

  String _euroa(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _hinta(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} c/kWh';
  }

  Future<void> _haeHistoriallisetHinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_ladataan) return;

    setState(() {
      _ladataan = true;
      _virhe = null;
    });

    try {
      if (ohitaValimuisti) {
        _palvelu.tyhjennaValimuisti();
      }

      final hinnat = await _palvelu.haeAjanjakso(
        alku: _alkuPaiva,
        loppu: _loppuPaiva,
      );

      if (!mounted) return;

      setState(() {
        _paivahinnat = hinnat;
        _ladataan = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataan = false;
        _virhe = e.toString();
      });
    }
  }

  /// Laskee koko ajanjakson keskihinnan tuntimäärillä painotettuna.
  double get _porssinKeskihinta {
    if (_paivahinnat.isEmpty) return 0;

    double painotettuSumma = 0;
    double tuntienMaara = 0;

    for (final paiva in _paivahinnat) {
      painotettuSumma +=
          paiva.keskihintaSntKwh * paiva.tuntienMaara;

      tuntienMaara += paiva.tuntienMaara;
    }

    if (tuntienMaara <= 0) return 0;

    return painotettuSumma / tuntienMaara;
  }

  double get _vuosikulutus {
    return _numero(_kulutusController.text);
  }

  double get _jaksonKulutus {
    return _vuosikulutus * _paivienMaara / 365.0;
  }

  double get _kiinteaHinta {
    return _numero(_kiinteaHintaController.text);
  }

  double get _kiinteaPerusmaksu {
    return _numero(_kiinteaPerusmaksuController.text);
  }

  double get _marginaali {
    return _numero(_marginaaliController.text);
  }

  double get _porssiPerusmaksu {
    return _numero(_porssiPerusmaksuController.text);
  }

  // Pörssisähkön kustannuserittely.

  double get _porssiEnergiaKustannus {
    return _jaksonKulutus * _porssinKeskihinta / 100;
  }

  double get _porssiMarginaaliKustannus {
    return _jaksonKulutus * _marginaali / 100;
  }

  double get _porssiPerusmaksut {
    return _kuukausienMaara * _porssiPerusmaksu;
  }

  double get _porssiEnergianKokonaishinta {
    return _porssinKeskihinta + _marginaali;
  }

  double get _porssiKokonaishinta {
    return _porssiEnergiaKustannus +
        _porssiMarginaaliKustannus +
        _porssiPerusmaksut;
  }

  // Kiinteän sopimuksen kustannuserittely.

  double get _kiinteaEnergiaKustannus {
    return _jaksonKulutus * _kiinteaHinta / 100;
  }

  double get _kiinteaPerusmaksut {
    return _kuukausienMaara * _kiinteaPerusmaksu;
  }

  double get _kiinteaKustannus {
    return _kiinteaEnergiaKustannus + _kiinteaPerusmaksut;
  }

  double get _erotus {
    return (_kiinteaKustannus - _porssiKokonaishinta).abs();
  }

  bool get _porssiEdullisempi {
    return _porssiKokonaishinta < _kiinteaKustannus;
  }

  void _paivitaLaskelma() {
    setState(() {});
  }

  Widget _osioOtsikko(
    String otsikko,
    IconData kuvake,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(kuvake),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              otsikko,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _syotekentta({
    required String otsikko,
    required TextEditingController controller,
    required String yksikko,
    required IconData kuvake,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        onChanged: (_) => _paivitaLaskelma(),
        decoration: InputDecoration(
          labelText: otsikko,
          suffixText: yksikko,
          prefixIcon: Icon(kuvake),
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Widget _kortti({
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: child,
      ),
    );
  }

  Widget _vertailurivi(
    String otsikko,
    String arvo, {
    bool korostettu = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              otsikko,
              style: TextStyle(
                fontWeight: korostettu
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            arvo,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontWeight: korostettu
                  ? FontWeight.bold
                  : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _tulosKortti(BuildContext context) {
    final vari = _porssiEdullisempi
        ? Colors.green
        : Colors.orange;

    final edullisempiNimi = _porssiEdullisempi
        ? 'Pörssisähkö olisi ollut edullisempi'
        : 'Kiinteä sopimus olisi ollut edullisempi';

    return _kortti(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _osioOtsikko(
            'VERTAILUN TULOS',
            Icons.compare_arrows,
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: vari.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Icon(
                  _porssiEdullisempi
                      ? Icons.trending_down
                      : Icons.lock_outline,
                  color: vari,
                  size: 34,
                ),
                const SizedBox(height: 8),
                Text(
                  edullisempiNimi,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: vari,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _euroa(_erotus),
                  style: TextStyle(
                    color: vari,
                    fontWeight: FontWeight.bold,
                    fontSize: 30,
                  ),
                ),
                const Text(
                  'Arvioitu ero valitulla ajanjaksolla',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _vertailurivi(
            'Kiinteä sopimus',
            _euroa(_kiinteaKustannus),
          ),
          _vertailurivi(
            'Pörssisähkösopimus',
            _euroa(_porssiKokonaishinta),
            korostettu: true,
          ),
          const Divider(height: 24),
          _vertailurivi(
            'Ajanjakson kulutusarvio',
            '${_jaksonKulutus.toStringAsFixed(0)} kWh',
          ),
          _vertailurivi(
            'Toteutunut pörssin keskihinta',
            _hinta(_porssinKeskihinta),
          ),
          _vertailurivi(
            'Pörssihinta marginaalilla',
            _hinta(_porssiEnergianKokonaishinta),
          ),
        ],
      ),
    );
  }

  // Rinnakkainen pylväskaavio sopimusten kokonaiskustannuksista.

  Widget _vertailukaavioKortti() {
    final suurin = _kiinteaKustannus > _porssiKokonaishinta
        ? _kiinteaKustannus
        : _porssiKokonaishinta;

    final kiinteaKorkeus = suurin > 0
        ? 150 * _kiinteaKustannus / suurin
        : 0.0;

    final porssiKorkeus = suurin > 0
        ? 150 * _porssiKokonaishinta / suurin
        : 0.0;

    final kiinteaVari = Colors.blue;
    final porssiVari = Colors.green;

    return _kortti(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _osioOtsikko(
            'KUSTANNUSTEN PYL VÄSKAAVIO'.replaceAll(' ', ''),
            Icons.bar_chart,
          ),
          const Text(
            'Sopimusten arvioidut kokonaiskulut valitulla '
            'ajanjaksolla.',
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 205,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _euroa(_kiinteaKustannus),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: kiinteaKorkeus,
                        width: 58,
                        decoration: BoxDecoration(
                          color: kiinteaVari,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Kiinteä',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        _euroa(_porssiKokonaishinta),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: porssiKorkeus,
                        width: 58,
                        decoration: BoxDecoration(
                          color: porssiVari,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Pörssisähkö',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(),
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: kiinteaVari,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Kiinteä sopimus'),
              ),
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: porssiVari,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Pörssisähkö'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _porssiEdullisempi
                ? 'Pörssisähkö olisi ollut ${_euroa(_erotus)} edullisempi.'
                : _kiinteaKustannus < _porssiKokonaishinta
                    ? 'Kiinteä sopimus olisi ollut ${_euroa(_erotus)} edullisempi.'
                    : 'Molempien sopimusten kustannus on sama.',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _erittelyKortti() {
    return _kortti(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _osioOtsikko(
            'KUSTANNUSTEN ERITTELY',
            Icons.receipt_long,
          ),
          const Text(
            'PÖRSSISÄHKÖ',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          _vertailurivi(
            'Toteutunut pörssin keskihinta',
            _hinta(_porssinKeskihinta),
          ),
          _vertailurivi(
            'Pörssisähkön energian kustannus',
            _euroa(_porssiEnergiaKustannus),
          ),
          const Divider(height: 18),
          _vertailurivi(
            'Myyjän marginaali',
            _hinta(_marginaali),
          ),
          _vertailurivi(
            'Marginaalin kustannus',
            _euroa(_porssiMarginaaliKustannus),
          ),
          const Divider(height: 18),
          _vertailurivi(
            'Energian kokonaishinta marginaalilla',
            _hinta(_porssiEnergianKokonaishinta),
            korostettu: true,
          ),
          _vertailurivi(
            'Energia yhteensä',
            _euroa(
              _porssiEnergiaKustannus +
                  _porssiMarginaaliKustannus,
            ),
            korostettu: true,
          ),
          const SizedBox(height: 12),
          const Text(
            'PERUSMAKSUT',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          _vertailurivi(
            'Pörssisopimuksen perusmaksu',
            '${_euroa(_porssiPerusmaksu)} / kk',
          ),
          _vertailurivi(
            'Perusmaksut valitulta jaksolta',
            _euroa(_porssiPerusmaksut),
          ),
          const Divider(height: 24),
          _vertailurivi(
            'PÖRSSISÄHKÖ YHTEENSÄ',
            _euroa(_porssiKokonaishinta),
            korostettu: true,
          ),
          const SizedBox(height: 20),
          const Divider(),
          const Text(
            'KIINTEÄ SÄHKÖSOPIMUS',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          _vertailurivi(
            'Kiinteä energian hinta',
            _hinta(_kiinteaHinta),
          ),
          _vertailurivi(
            'Energian kustannus',
            _euroa(_kiinteaEnergiaKustannus),
          ),
          _vertailurivi(
            'Kuukausittainen perusmaksu',
            '${_euroa(_kiinteaPerusmaksu)} / kk',
          ),
          _vertailurivi(
            'Perusmaksut valitulta jaksolta',
            _euroa(_kiinteaPerusmaksut),
          ),
          const Divider(height: 24),
          _vertailurivi(
            'KIINTEÄ SOPIMUS YHTEENSÄ',
            _euroa(_kiinteaKustannus),
            korostettu: true,
          ),
        ],
      ),
    );
  }

  Widget _virheKortti() {
    return _kortti(
      child: Column(
        children: [
          const Icon(
            Icons.cloud_off,
            size: 40,
          ),
          const SizedBox(height: 10),
          const Text(
            'Historiallisten hintojen hakeminen epäonnistui.',
            style: TextStyle(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _virhe ?? 'Tuntematon virhe.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _ladataan
                ? null
                : () => _haeHistoriallisetHinnat(
                      ohitaValimuisti: true,
                    ),
            icon: const Icon(Icons.refresh),
            label: const Text('Yritä uudelleen'),
          ),
        ],
      ),
    );
  }

  Widget _historiaKortti() {
    return _kortti(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _osioOtsikko(
            'TOTEUTUNUT HINTAHISTORIA',
            Icons.history,
          ),
          Text(
            'Ajanjakso: ${_paivamaara(_alkuPaiva)} – '
            '${_paivamaara(_loppuPaiva)}',
          ),
          const SizedBox(height: 8),
          _vertailurivi(
            'Hintapäiviä haettu',
            '${_paivahinnat.length} päivää',
          ),
          _vertailurivi(
            'Toteutunut keskihinta',
            _hinta(_porssinKeskihinta),
            korostettu: true,
          ),
          const SizedBox(height: 8),
          Text(
            'Keskihinta lasketaan toteutuneista tunti- ja '
            'varttihinnoista. Jokainen tunti huomioidaan '
            'laskennassa kestonsa mukaisesti.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tuloksetSaatavilla =
        !_ladataan && _virhe == null && _paivahinnat.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Sopimusvertailu'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Päivitä historiatiedot',
            onPressed: _ladataan
                ? null
                : () => _haeHistoriallisetHinnat(
                      ohitaValimuisti: true,
                    ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _kortti(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _osioOtsikko(
                  'SOPIMUSTEN VERTAILU',
                  Icons.compare_arrows,
                ),
                const Text(
                  'Selvitä, olisiko pörssisähkö vai kiinteä '
                  'sähkösopimus tullut edullisemmaksi '
                  'toteutuneiden hintojen perusteella.',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<Vertailujakso>(
                  value: _valittuJakso,
                  decoration: const InputDecoration(
                    labelText: 'Vertailujakso',
                    prefixIcon: Icon(Icons.calendar_month),
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: Vertailujakso.edellinenKuukausi,
                      child: Text('Edellinen kuukausi'),
                    ),
                    DropdownMenuItem(
                      value: Vertailujakso.kolmeKuukautta,
                      child: Text('Edelliset 3 kuukautta'),
                    ),
                    DropdownMenuItem(
                      value: Vertailujakso.kaksitoistaKuukautta,
                      child: Text('Edelliset 12 kuukautta'),
                    ),
                    DropdownMenuItem(
                      value: Vertailujakso.edellinenVuosi,
                      child: Text('Edellinen kalenterivuosi'),
                    ),
                  ],
                  onChanged: (arvo) {
                    if (arvo == null) return;

                    setState(() {
                      _valittuJakso = arvo;
                      _paivahinnat = [];
                    });

                    _haeHistoriallisetHinnat();
                  },
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _ladataan
                      ? null
                      : () => _haeHistoriallisetHinnat(
                            ohitaValimuisti: true,
                          ),
                  icon: const Icon(Icons.download),
                  label: const Text('Hae toteutuneet hinnat'),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          _kortti(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _osioOtsikko(
                  'KULUTUSTIEDOT',
                  Icons.electric_bolt,
                ),
                _syotekentta(
                  otsikko: 'Vuosikulutus',
                  controller: _kulutusController,
                  yksikko: 'kWh/v',
                  kuvake: Icons.home,
                ),
                Text(
                  'Laskennallinen kulutus valitulla jaksolla: '
                  '${_jaksonKulutus.toStringAsFixed(0)} kWh',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          _kortti(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _osioOtsikko(
                  'KIINTEÄ SÄHKÖSOPIMUS',
                  Icons.lock_outline,
                ),
                _syotekentta(
                  otsikko: 'Energian hinta',
                  controller: _kiinteaHintaController,
                  yksikko: 'c/kWh',
                  kuvake: Icons.bolt,
                ),
                _syotekentta(
                  otsikko: 'Kuukausittainen perusmaksu',
                  controller: _kiinteaPerusmaksuController,
                  yksikko: '€/kk',
                  kuvake: Icons.receipt_long,
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          _kortti(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _osioOtsikko(
                  'PÖRSSISÄHKÖSOPIMUS',
                  Icons.show_chart,
                ),
                _syotekentta(
                  otsikko: 'Sähkönmyyjän marginaali',
                  controller: _marginaaliController,
                  yksikko: 'c/kWh',
                  kuvake: Icons.add_chart,
                ),
                _syotekentta(
                  otsikko: 'Kuukausittainen perusmaksu',
                  controller: _porssiPerusmaksuController,
                  yksikko: '€/kk',
                  kuvake: Icons.receipt_long,
                ),
                if (_paivahinnat.isNotEmpty)
                  Text(
                    'Toteutunut pörssin keskihinta: '
                    '${_hinta(_porssinKeskihinta)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          if (_ladataan)
            _kortti(
              child: const Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Haetaan toteutuneita sähkönhintoja...'),
                ],
              ),
            )
          else if (_virhe != null)
            _virheKortti()
          else if (tuloksetSaatavilla) ...[
            _historiaKortti(),
            const SizedBox(height: 12),
            _tulosKortti(context),
            const SizedBox(height: 12),
            _vertailukaavioKortti(),
            const SizedBox(height: 12),
            _erittelyKortti(),
          ],

          const SizedBox(height: 12),

          _kortti(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _osioOtsikko(
                  'HUOMIOITAVAA',
                  Icons.info_outline,
                ),
                const Text(
                  'Vertailu käyttää toteutuneita historiallisia '
                  'pörssisähkön hintoja. Se ei ole ennuste '
                  'tulevista hinnoista.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kulutus jaetaan tasaisesti vuoden päiville. '
                  'Todellinen lasku voi poiketa tuloksesta, jos '
                  'kulutus painottuu esimerkiksi talveen tai '
                  'vuorokauden kalliisiin tunteihin.',
                ),
                const SizedBox(height: 8),
                const Text(
                  'Laskelma sisältää energian hinnan, marginaalin '
                  'ja kuukausittaiset perusmaksut. Sähkönsiirto '
                  'ja sähkövero eivät sisälly vertailuun.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
