
import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';
import '../services/saasto_laskenta_palvelu.dart';

/// Seuraavan 24 tunnin pörssisähkön hintakalenteri.
class Hintakalenteri24h extends StatelessWidget {
  final List<PorssisahkoHinta> hinnat;
  final bool ladataan;
  final VoidCallback? onPaivita;
  final double tehoW;
  final double tunnit;

  const Hintakalenteri24h({
    super.key,
    required this.hinnat,
    this.ladataan = false,
    this.onPaivita,
    this.tehoW = 0,
    this.tunnit = 0,
  });

  String _muotoileHinta(double hinta) =>
      '${hinta.toStringAsFixed(2).replaceAll('.', ',')} c/kWh';

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();
    return '${paikallinen.hour.toString().padLeft(2, '0')}:'
        '${paikallinen.minute.toString().padLeft(2, '0')}';
  }

  String _muotoilePaivamaara(DateTime aika) {
    final paikallinen = aika.toLocal();
    return '${paikallinen.day.toString().padLeft(2, '0')}.'
        '${paikallinen.month.toString().padLeft(2, '0')}.'
        '${paikallinen.year}';
  }

  String _muotoileJakso(PorssisahkoHinta hinta) {
    final nyt = DateTime.now();
    final alku = hinta.alkaa.isBefore(nyt) && hinta.paattyy.isAfter(nyt)
        ? 'Nyt'
        : _muotoileAika(hinta.alkaa);
    return '$alku–${_muotoileAika(hinta.paattyy)}';
  }

  bool get _huomisenHinnatSaatavilla {
    final nyt = DateTime.now();
    final huomenna = DateTime(nyt.year, nyt.month, nyt.day + 1);

    return hinnat.any((hinta) {
      final alku = hinta.alkaa.toLocal();
      return alku.year == huomenna.year &&
          alku.month == huomenna.month &&
          alku.day == huomenna.day;
    });
  }

  double get _keskihinta {
    if (hinnat.isEmpty) return 0;
    return hinnat.fold<double>(
          0,
          (summa, hinta) => summa + hinta.hintaSntKwh,
        ) /
        hinnat.length;
  }

  List<PorssisahkoHinta> get _halvimmat {
    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.hintaSntKwh.compareTo(b.hintaSntKwh));
    return jarjestetyt.take(3).toList();
  }

  SaastoLaskentaTulos? get _parasKayttojakso {
    if (tehoW <= 0 || tunnit <= 0 || hinnat.isEmpty) return null;

    return SaastoLaskentaPalvelu.laske(
      hinnat: hinnat,
      tehoW: tehoW,
      tunnit: tunnit,
    );
  }

  bool _onParasKayttojakso(PorssisahkoHinta hinta) {
    final paras = _parasKayttojakso;
    if (paras == null) return false;

    return hinta.alkaa.isBefore(paras.halvinPaattyy) &&
        hinta.paattyy.isAfter(paras.halvinAlkaa);
  }

  bool _onKolmenHalvimmanJoukossa(PorssisahkoHinta hinta) {
    return _halvimmat.any(
      (halvin) =>
          halvin.alkaa == hinta.alkaa &&
          halvin.paattyy == hinta.paattyy,
    );
  }

  Color _jaksonVari(BuildContext context, PorssisahkoHinta hinta) {
    if (_onKolmenHalvimmanJoukossa(hinta) ||
        hinta.hintaSntKwh < _keskihinta * 0.9) {
      return Colors.green;
    }

    if (hinta.hintaSntKwh > _keskihinta * 1.1) {
      return Colors.deepOrange;
    }

    return Colors.amber.shade700;
  }

  Widget _rakennaHuomisenHintojenIlmoitus(BuildContext context) {
    if (_huomisenHinnatSaatavilla) return const SizedBox.shrink();

    final vari = Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: vari.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: vari.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule, color: vari, size: 23),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Huomisen hinnat eivät ole vielä julkaistu',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rakennaYhteenveto(
    BuildContext context,
    String otsikko,
    String arvo,
    IconData kuvake,
    Color vari,
  ) {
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
            Icon(kuvake, color: vari, size: 21),
            const SizedBox(height: 7),
            Text(otsikko, style: Theme.of(context).textTheme.bodySmall),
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

  Widget _rakennaVariSelite() {
    Widget kohta(Color vari, String teksti) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: vari,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 5),
          Text(teksti, style: const TextStyle(fontSize: 11)),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 8,
      children: [
        kohta(Colors.green, 'Halpa'),
        kohta(Colors.amber.shade700, 'Keskihinta'),
        kohta(Colors.deepOrange, 'Kallis'),
      ],
    );
  }

  /// Muodostaa hintatiedoista paikallisen kellonajan mukaiset tuntikeskiarvot.
  Map<DateTime, double> _laskeTuntihinnat() {
    final ryhmat = <DateTime, List<double>>{};

    for (final hinta in hinnat) {
      final paikallinen = hinta.alkaa.toLocal();
      final tunti = DateTime(
        paikallinen.year,
        paikallinen.month,
        paikallinen.day,
        paikallinen.hour,
      );

      ryhmat.putIfAbsent(tunti, () => []);
      ryhmat[tunti]!.add(hinta.hintaSntKwh);
    }

    final tulos = <DateTime, double>{};

    for (final entry in ryhmat.entries) {
      final summa = entry.value.fold<double>(0, (a, b) => a + b);
      tulos[entry.key] = summa / entry.value.length;
    }

    return tulos;
  }

  Widget _rakennaVariKartta(BuildContext context) {
    final tuntihinnat = _laskeTuntihinnat();
    if (tuntihinnat.isEmpty) return const SizedBox.shrink();

    final jarjestetyt = tuntihinnat.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final suurin = jarjestetyt.fold<double>(
      0,
      (suurin, entry) => entry.value > suurin ? entry.value : suurin,
    );

    final pienin = jarjestetyt.fold<double>(
      double.infinity,
      (pienin, entry) => entry.value < pienin ? entry.value : pienin,
    );

    final asteikonMaksimi = suurin <= 5
        ? 5.0
        : ((suurin / 5).ceil() * 5).toDouble();

    final asteikkoArvot = <double>[
      0, 1, 2, 3, 4, 5,
      for (double arvo = 10; arvo <= asteikonMaksimi; arvo += 5) arvo,
    ];

    final tekstivari = Theme.of(context).colorScheme.onSurface;
    final taustavari = Theme.of(context).colorScheme.surfaceContainerHighest;
    final viivavari = tekstivari.withValues(alpha: 0.22);

    return _PainettavaHintakaavio(
      tunnit: jarjestetyt,
      pienin: pienin,
      suurin: suurin,
      asteikonMaksimi: asteikonMaksimi,
      asteikkoArvot: asteikkoArvot,
      tekstivari: tekstivari,
      taustavari: taustavari,
      viivavari: viivavari,
      keskihinta: _keskihinta,
      muotoileHinta: _muotoileHinta,
      muotoileAika: _muotoileAika,
      muotoilePaivamaara: _muotoilePaivamaara,
    );
  }

  Widget _rakennaParasKayttojakso() {
    final paras = _parasKayttojakso;
    if (paras == null) return const SizedBox.shrink();

    return Theme(
      data: ThemeData(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: const EdgeInsets.only(bottom: 12),
        leading: Icon(Icons.bolt, color: Colors.green.shade700),
        title: const Text(
          'Paras käyttöaika valitulle laitteelle',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${_muotoileAika(paras.halvinAlkaa)}–'
          '${_muotoileAika(paras.halvinPaattyy)}',
        ),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.green.shade700),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keskihinta ${_muotoileHinta(paras.halvinHintaSntKwh)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Vihreällä reunuksella merkityt hintajaksot '
                  'kuuluvat tähän käyttöaikaan.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rakennaHintarivi(
    BuildContext context,
    PorssisahkoHinta hinta,
  ) {
    final paras = _onParasKayttojakso(hinta);
    final halpa = _onKolmenHalvimmanJoukossa(hinta);
    final vari = _jaksonVari(context, hinta);

    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(
        paras
            ? Icons.bolt
            : halpa
                ? Icons.star
                : Icons.access_time,
        color: paras ? Colors.green.shade900 : vari,
        size: 21,
      ),
      title: Text(_muotoileJakso(hinta)),
      subtitle: paras
          ? const Text(
              'Valitun laitteen suositeltu käyttöjakso',
              style: TextStyle(color: Colors.green),
            )
          : halpa
              ? const Text(
                  'Yksi kolmesta halvimmasta jaksosta',
                  style: TextStyle(color: Colors.green),
                )
              : null,
      trailing: Text(
        _muotoileHinta(hinta.hintaSntKwh),
        style: TextStyle(fontWeight: FontWeight.bold, color: vari),
      ),
    );
  }

  Widget _rakennaHintajaksot(BuildContext context) {
    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        leading: const Icon(Icons.view_list),
        title: const Text(
          'Kaikki hintajaksot',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text('${hinnat.length} saatavilla olevaa hintajaksoa'),
        children: [
          ...jarjestetyt.map((hinta) => _rakennaHintarivi(context, hinta)),
        ],
      ),
    );
  }

  Widget _rakennaKolmeHalvinta(BuildContext context) {
    final halvimmat = _halvimmat;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        leading: const Icon(Icons.trending_down, color: Colors.green),
        title: const Text(
          'Kolme halvinta hintajaksoa',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: const Text('Avaa nähdäksesi edullisimmat ajat'),
        children: [
          ...halvimmat.map((hinta) => _rakennaHintarivi(context, hinta)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final halvin = hinnat.isEmpty
        ? null
        : hinnat.reduce(
            (a, b) => a.hintaSntKwh <= b.hintaSntKwh ? a : b,
          );

    final kallein = hinnat.isEmpty
        ? null
        : hinnat.reduce(
            (a, b) => a.hintaSntKwh >= b.hintaSntKwh ? a : b,
          );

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
                  Icons.calendar_view_day,
                  color: Theme.of(context).colorScheme.primary,
                  size: 27,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Seuraavat 24 tuntia',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'Saatavilla olevat pörssisähkön hinnat',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: ladataan ? null : onPaivita,
                  tooltip: 'Päivitä hinnat',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _rakennaHuomisenHintojenIlmoitus(context),
            if (ladataan && hinnat.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (hinnat.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 18),
                child: Column(
                  children: [
                    Icon(Icons.schedule, size: 38),
                    SizedBox(height: 8),
                    Text(
                      'Seuraavan 24 tunnin hintoja ei ole vielä saatavilla.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else ...[
              Row(
                children: [
                  _rakennaYhteenveto(
                    context,
                    'Keskihinta',
                    _muotoileHinta(_keskihinta),
                    Icons.show_chart,
                    Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  _rakennaYhteenveto(
                    context,
                    'Halvin jakso',
                    _muotoileHinta(halvin!.hintaSntKwh),
                    Icons.trending_down,
                    Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _rakennaYhteenveto(
                    context,
                    'Kallein jakso',
                    _muotoileHinta(kallein!.hintaSntKwh),
                    Icons.trending_up,
                    Colors.deepOrange,
                  ),
                  const SizedBox(width: 8),
                  _rakennaYhteenveto(
                    context,
                    'Hintajaksoja',
                    '${hinnat.length}',
                    Icons.access_time,
                    Theme.of(context).colorScheme.primary,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _rakennaVariKartta(context),
              const SizedBox(height: 12),
              const Divider(height: 12),
              _rakennaParasKayttojakso(),
              _rakennaKolmeHalvinta(context),
              _rakennaHintajaksot(context),
              if (ladataan)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
            const Divider(height: 24),
            const Text(
              'Prices: Spotwatts',
              style: TextStyle(fontSize: 11),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Vaakasuunnassa vieritettävä kaavio, jossa hintatieto näkyy painalluksen ajan.
class _PainettavaHintakaavio extends StatefulWidget {
  final List<MapEntry<DateTime, double>> tunnit;
  final double pienin;
  final double suurin;
  final double asteikonMaksimi;
  final List<double> asteikkoArvot;
  final Color tekstivari;
  final Color taustavari;
  final Color viivavari;
  final double keskihinta;
  final String Function(double) muotoileHinta;
  final String Function(DateTime) muotoileAika;
  final String Function(DateTime) muotoilePaivamaara;

  const _PainettavaHintakaavio({
    required this.tunnit,
    required this.pienin,
    required this.suurin,
    required this.asteikonMaksimi,
    required this.asteikkoArvot,
    required this.tekstivari,
    required this.taustavari,
    required this.viivavari,
    required this.keskihinta,
    required this.muotoileHinta,
    required this.muotoileAika,
    required this.muotoilePaivamaara,
  });

  @override
  State<_PainettavaHintakaavio> createState() =>
      _PainettavaHintakaavioState();
}

class _PainettavaHintakaavioState extends State<_PainettavaHintakaavio> {
  int? _painettuTunti;

  Color _hinnanVari(double hinta) {
    if (hinta < widget.keskihinta * 0.9) return Colors.green;
    if (hinta > widget.keskihinta * 1.1) return Colors.deepOrange;
    return Colors.amber.shade700;
  }

  void _aloitaPainallus(int indeksi) {
    setState(() {
      _painettuTunti = indeksi;
    });
  }

  void _lopetaPainallus() {
    if (_painettuTunti == null) return;

    setState(() {
      _painettuTunti = null;
    });
  }

  Widget _rakennaPainalluksenTiedot() {
    final indeksi = _painettuTunti;

    if (indeksi == null) {
      return const SizedBox(height: 42);
    }

    final tunti = widget.tunnit[indeksi];
    final alku = tunti.key;
    final loppu = alku.add(const Duration(hours: 1));

    return Container(
      height: 42,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.blue),
      ),
      child: Row(
        children: [
          const Icon(Icons.touch_app, color: Colors.blue, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${widget.muotoilePaivamaara(alku)}  '
              '${widget.muotoileAika(alku)}–${widget.muotoileAika(loppu)}',
              style: TextStyle(
                color: widget.tekstivari,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            widget.muotoileHinta(tunti.value),
            style: const TextStyle(
              color: Colors.blue,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const kaavionKorkeus = 150.0;
    const palkinLeveys = 42.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      decoration: BoxDecoration(
        color: widget.taustavari,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'c/kWh',
                style: TextStyle(
                  color: widget.tekstivari,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Text(
                'Tuntihinnat',
                style: TextStyle(
                  color: widget.tekstivari,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Hintatieto näkyy vain niin kauan kuin sormi painaa palkkia.
          _rakennaPainalluksenTiedot(),

          SizedBox(
            height: kaavionKorkeus + 30,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Vasen hinta-asteikko pysyy paikallaan.
                SizedBox(
                  width: 36,
                  height: kaavionKorkeus,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final arvo in widget.asteikkoArvot)
                        Positioned(
                          top: kaavionKorkeus *
                                  (1 - arvo / widget.asteikonMaksimi) -
                              8,
                          left: 0,
                          right: 0,
                          height: 16,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: Text(
                              arvo.toStringAsFixed(0),
                              style: TextStyle(
                                color: widget.tekstivari,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),

                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tarvittavaLeveys =
                          widget.tunnit.length * palkinLeveys;
                      final kaavionLeveys =
                          tarvittavaLeveys > constraints.maxWidth
                              ? tarvittavaLeveys
                              : constraints.maxWidth;

                      return SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: SizedBox(
                          width: kaavionLeveys,
                          child: Column(
                            children: [
                              SizedBox(
                                height: kaavionKorkeus,
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: CustomPaint(
                                        painter: _HintaruudukkoPainter(
                                          asteikkoArvot:
                                              widget.asteikkoArvot,
                                          asteikonMaksimi:
                                              widget.asteikonMaksimi,
                                          vari: widget.viivavari,
                                        ),
                                      ),
                                    ),
                                    Positioned.fill(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          for (int i = 0;
                                              i < widget.tunnit.length;
                                              i++)
                                            SizedBox(
                                              width: palkinLeveys,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 3,
                                                ),
                                                child: GestureDetector(
                                                  behavior:
                                                      HitTestBehavior.opaque,
                                                  onTapDown: (_) =>
                                                      _aloitaPainallus(i),
                                                  onTapUp: (_) =>
                                                      _lopetaPainallus(),
                                                  onTapCancel:
                                                      _lopetaPainallus,
                                                  child: SizedBox.expand(
                                                    child: Align(
                                                      alignment: Alignment
                                                          .bottomCenter,
                                                      child: Container(
                                                        width: double.infinity,
                                                        height: (widget
                                                                        .tunnit[
                                                                            i]
                                                                        .value /
                                                                    widget
                                                                        .asteikonMaksimi *
                                                                    kaavionKorkeus)
                                                                .clamp(
                                                          0.0,
                                                          kaavionKorkeus,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              _painettuTunti ==
                                                                      i
                                                                  ? Colors.blue
                                                                  : _hinnanVari(
                                                                      widget
                                                                          .tunnit[
                                                                              i]
                                                                          .value,
                                                                    ),
                                                          borderRadius:
                                                              const BorderRadius
                                                                  .vertical(
                                                            top: Radius
                                                                .circular(4),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 7),

                              // Kaikki tuntinumerot samalla rivillä 0–23.
                              // Jokainen numero on oman palkkinsa kohdalla.
                              Row(
                                children: [
                                  for (int i = 0;
                                      i < widget.tunnit.length;
                                      i++)
                                    SizedBox(
                                      width: palkinLeveys,
                                      child: Text(
                                        widget.tunnit[i].key.hour.toString(),
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        softWrap: false,
                                        style: TextStyle(
                                          color: widget.tekstivari,
                                          fontSize: 10,
                                          height: 1,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Halvin ${widget.muotoileHinta(widget.pienin)}',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                'Kallein ${widget.muotoileHinta(widget.suurin)}',
                style: const TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _rakennaVariSelite(),
        ],
      ),
    );
  }

  Widget _rakennaVariSelite() {
    Widget kohta(Color vari, String teksti) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: vari,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 5),
          Text(teksti, style: const TextStyle(fontSize: 11)),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 14,
      runSpacing: 8,
      children: [
        kohta(Colors.green, 'Halpa'),
        kohta(Colors.amber.shade700, 'Keskihinta'),
        kohta(Colors.deepOrange, 'Kallis'),
      ],
    );
  }
}

/// Piirtää kaavion taustalle vaakasuuntaiset hintaviivat.
class _HintaruudukkoPainter extends CustomPainter {
  final List<double> asteikkoArvot;
  final double asteikonMaksimi;
  final Color vari;

  const _HintaruudukkoPainter({
    required this.asteikkoArvot,
    required this.asteikonMaksimi,
    required this.vari,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final maali = Paint()
      ..color = vari
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    for (final arvo in asteikkoArvot) {
      final y = size.height - (size.height * arvo / asteikonMaksimi);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), maali);
    }
  }

  @override
  bool shouldRepaint(covariant _HintaruudukkoPainter oldDelegate) {
    return oldDelegate.asteikonMaksimi != asteikonMaksimi ||
        oldDelegate.vari != vari ||
        oldDelegate.asteikkoArvot.length != asteikkoArvot.length;
  }
}
