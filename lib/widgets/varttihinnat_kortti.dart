import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../services/hintahalytys_palvelu.dart';
import '../services/porssisahko_palvelu.dart';
import '../services/kokonaishinta_asetukset_palvelu.dart';

class VarttihinnatKortti extends StatefulWidget {
  final PorssisahkoPaiva? eilen;
  final PorssisahkoPaiva? tanaan;
  final PorssisahkoPaiva? huominen;
  final bool ladataan;
  final VoidCallback onPaivita;

  const VarttihinnatKortti({
    super.key,
    required this.eilen,
    required this.tanaan,
    required this.huominen,
    required this.ladataan,
    required this.onPaivita,
  });

  @override
  State<VarttihinnatKortti> createState() =>
      _VarttihinnatKorttiState();
}

class _VarttihinnatKorttiState extends State<VarttihinnatKortti> {
  int _valittuPaiva = 1;
  int? _valittuVartti;
  bool _kosketusAktiivinen = false;

  Timer? _kellonPaivitys;

  final HintahalytysPalvelu _hintahalytysPalvelu =
      HintahalytysPalvelu();

  final KokonaishintaAsetuksetPalvelu _kokonaishintaPalvelu =
      KokonaishintaAsetuksetPalvelu();

  HintahalytysAsetukset _hintahalytysAsetukset =
      const HintahalytysAsetukset();

  KokonaishintaAsetukset _kokonaishintaAsetukset =
      const KokonaishintaAsetukset();

  double get _lisatSntKwh =>
      _kokonaishintaAsetukset.lisatYhteensaSntKwh;

  @override
  void initState() {
    super.initState();

    _lataaAsetukset();

    _kellonPaivitys = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (!mounted) return;

        _lataaAsetukset();

        if (_valittuPaiva == 1) {
          setState(() {});
        }
      },
    );
  }

  Future<void> _lataaAsetukset() async {
    try {
      final tulokset = await Future.wait([
        _hintahalytysPalvelu.haeAsetukset(),
        _kokonaishintaPalvelu.haeAsetukset(),
      ]);

      if (!mounted) return;

      final hintahalytys = tulokset[0] as HintahalytysAsetukset;
      final kokonaishinta = tulokset[1] as KokonaishintaAsetukset;

      final muuttunut =
          hintahalytys.alleRaja != _hintahalytysAsetukset.alleRaja ||
          hintahalytys.yliRaja != _hintahalytysAsetukset.yliRaja ||
          hintahalytys.alleKaytossa !=
              _hintahalytysAsetukset.alleKaytossa ||
          hintahalytys.yliKaytossa !=
              _hintahalytysAsetukset.yliKaytossa ||
          kokonaishinta.siirtoKaytossa !=
              _kokonaishintaAsetukset.siirtoKaytossa ||
          kokonaishinta.siirtoSntKwh !=
              _kokonaishintaAsetukset.siirtoSntKwh ||
          kokonaishinta.marginaaliKaytossa !=
              _kokonaishintaAsetukset.marginaaliKaytossa ||
          kokonaishinta.marginaaliSntKwh !=
              _kokonaishintaAsetukset.marginaaliSntKwh;

      if (muuttunut) {
        setState(() {
          _hintahalytysAsetukset = hintahalytys;
          _kokonaishintaAsetukset = kokonaishinta;
        });
      }
    } catch (e) {
      debugPrint('Hintojen asetusten lataaminen epäonnistui: $e');
    }
  }

  @override
  void dispose() {
    _kellonPaivitys?.cancel();
    super.dispose();
  }

  PorssisahkoPaiva? get _valittuPaivaData {
    switch (_valittuPaiva) {
      case 0:
        return widget.eilen;
      case 2:
        return widget.huominen;
      default:
        return widget.tanaan;
    }
  }

  List<PorssisahkoHinta> get _hinnat {
    final paiva = _valittuPaivaData;

    if (paiva == null) return [];

    final tulos = [...paiva.hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    return tulos;
  }

  double _kokonaishinta(double porssihinta) {
    return _kokonaishintaAsetukset.lisaaHintaan(porssihinta);
  }

  int? get _nykyinenVarttiIndeksi {
    if (_valittuPaiva != 1) return null;

    final hinnat = _hinnat;
    if (hinnat.isEmpty) return null;

    final nyt = DateTime.now();

    for (int i = 0; i < hinnat.length; i++) {
      final alku = hinnat[i].alkaa.toLocal();
      final loppu = hinnat[i].paattyy.toLocal();

      if (!nyt.isBefore(alku) && nyt.isBefore(loppu)) {
        return i;
      }
    }

    return null;
  }

  double get _keskihinta {
    final hinnat = _hinnat;
    if (hinnat.isEmpty) return 0;

    return hinnat.fold<double>(
          0,
          (summa, hinta) =>
              summa + _kokonaishinta(hinta.hintaSntKwh),
        ) /
        hinnat.length;
  }

  double get _pieninHinta {
    final hinnat = _hinnat;
    if (hinnat.isEmpty) return 0;

    return hinnat
        .map((hinta) => _kokonaishinta(hinta.hintaSntKwh))
        .reduce(math.min);
  }

  double get _suurinHinta {
    final hinnat = _hinnat;
    if (hinnat.isEmpty) return 0;

    return hinnat
        .map((hinta) => _kokonaishinta(hinta.hintaSntKwh))
        .reduce(math.max);
  }

  Color _hinnanVari(double hinta) {
    if (hinta < _hintahalytysAsetukset.alleRaja) {
      return Colors.green;
    }

    if (hinta > _hintahalytysAsetukset.yliRaja) {
      return Colors.redAccent;
    }

    return Colors.amber.shade700;
  }

  String _hinnanLuokka(double hinta) {
    if (hinta < _hintahalytysAsetukset.alleRaja) {
      return 'Halpa';
    }

    if (hinta > _hintahalytysAsetukset.yliRaja) {
      return 'Kallis';
    }

    return 'Keskihintainen';
  }

  String _muotoileHinta(double hinta) {
    return '${hinta.toStringAsFixed(2).replaceAll('.', ',')} c/kWh';
  }

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();

    return '${paikallinen.hour.toString().padLeft(2, '0')}:'
        '${paikallinen.minute.toString().padLeft(2, '0')}';
  }

  String _muotoilePaivamaara(String paivamaara) {
    try {
      final pvm = DateTime.parse(paivamaara);

      return '${pvm.day.toString().padLeft(2, '0')}.'
          '${pvm.month.toString().padLeft(2, '0')}.'
          '${pvm.year}';
    } catch (_) {
      return paivamaara;
    }
  }

  double get _asteikonMaksimi {
    final suurin = _suurinHinta;

    if (suurin <= 5) return 5;

    return (suurin / 5).ceil() * 5.0;
  }

  void _valitsePaiva(int paiva) {
    if (paiva == 0 &&
        (widget.eilen == null || widget.eilen!.hinnat.isEmpty)) {
      return;
    }

    if (paiva == 2 &&
        (widget.huominen == null ||
            widget.huominen!.hinnat.isEmpty)) {
      return;
    }

    setState(() {
      _valittuPaiva = paiva;
      _valittuVartti = null;
      _kosketusAktiivinen = false;
    });
  }

  void _valitseVartti(double paikallinenX, double leveys) {
    final hinnat = _hinnat;

    if (hinnat.isEmpty || leveys <= 0) return;

    final indeksi =
        (paikallinenX / leveys * hinnat.length).floor();

    final rajattu = indeksi.clamp(0, hinnat.length - 1);

    if (_valittuVartti == rajattu && _kosketusAktiivinen) {
      return;
    }

    setState(() {
      _valittuVartti = rajattu;
      _kosketusAktiivinen = true;
    });
  }

  void _lopetaKosketus() {
    if (!_kosketusAktiivinen && _valittuVartti == null) {
      return;
    }

    setState(() {
      _kosketusAktiivinen = false;
      _valittuVartti = null;
    });
  }

  // Korjattu: painikkeiden tekstit eivät enää jakaudu kahdelle riville.
  Widget _paivaPainike({
    required String teksti,
    required int paiva,
    required bool saatavilla,
  }) {
    final valittu = _valittuPaiva == paiva;

    final lapsi = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        teksti,
        maxLines: 1,
        softWrap: false,
      ),
    );

    if (!saatavilla) {
      return Expanded(
        child: OutlinedButton(
          onPressed: null,
          child: lapsi,
        ),
      );
    }

    return Expanded(
      child: valittu
          ? FilledButton(
              onPressed: () => _valitsePaiva(paiva),
              child: lapsi,
            )
          : OutlinedButton(
              onPressed: () => _valitsePaiva(paiva),
              child: lapsi,
            ),
    );
  }

  Widget _rakennaPaivavalinta(BuildContext context) {
    final eilenSaatavilla =
        widget.eilen != null && widget.eilen!.hinnat.isNotEmpty;

    final tanaanSaatavilla =
        widget.tanaan != null && widget.tanaan!.hinnat.isNotEmpty;

    final huominenSaatavilla =
        widget.huominen != null && widget.huominen!.hinnat.isNotEmpty;

    return Row(
      children: [
        _paivaPainike(
          teksti: 'Eilen',
          paiva: 0,
          saatavilla: eilenSaatavilla,
        ),
        const SizedBox(width: 6),
        _paivaPainike(
          teksti: 'Tänään',
          paiva: 1,
          saatavilla: tanaanSaatavilla,
        ),
        const SizedBox(width: 6),
        _paivaPainike(
          teksti: 'Huomenna',
          paiva: 2,
          saatavilla: huominenSaatavilla,
        ),
      ],
    );
  }

  Widget _rakennaValittuHintatieto() {
    final hinnat = _hinnat;
    final indeksi = _valittuVartti;

    if (!_kosketusAktiivinen ||
        indeksi == null ||
        indeksi < 0 ||
        indeksi >= hinnat.length) {
      return const SizedBox.shrink();
    }

    final hinta = hinnat[indeksi];
    final alku = hinta.alkaa.toLocal();
    final loppu = hinta.paattyy.toLocal();

    final kokonaisHinta = _kokonaishinta(hinta.hintaSntKwh);
    final vari = _hinnanVari(hinta.hintaSntKwh);

    final paivamaara =
        '${alku.day.toString().padLeft(2, '0')}.'
        '${alku.month.toString().padLeft(2, '0')}.'
        '${alku.year}';

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 11,
      ),
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.blue,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.touch_app,
            color: Colors.blue,
            size: 23,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paivamaara,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${_muotoileAika(alku)}–'
                  '${_muotoileAika(loppu)}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                _muotoileHinta(kokonaisHinta),
                style: TextStyle(
                  color: vari,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _hinnanLuokka(hinta.hintaSntKwh),
                style: TextStyle(
                  color: vari,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rakennaKaavio(BuildContext context) {
    final hinnat = _hinnat;

    if (hinnat.isEmpty) {
      String ilmoitus;

      switch (_valittuPaiva) {
        case 0:
          ilmoitus = 'Eilisen varttihintoja ei ole saatavilla.';
          break;
        case 2:
          ilmoitus = 'Huomisen hinnat eivät ole vielä saatavilla.';
          break;
        default:
          ilmoitus = 'Tämän päivän varttihintoja ei ole saatavilla.';
      }

      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Column(
          children: [
            const Icon(Icons.schedule, size: 36),
            const SizedBox(height: 8),
            Text(
              ilmoitus,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: widget.ladataan ? null : widget.onPaivita,
              icon: const Icon(Icons.refresh),
              label: const Text('Päivitä hinnat'),
            ),
          ],
        ),
      );
    }

    const kaavionKorkeus = 205.0;
    const vasenReuna = 31.0;

    final maksimi = _asteikonMaksimi;
    final tekstiVari = Theme.of(context).colorScheme.onSurface;
    final viivaVari = tekstiVari.withValues(alpha: 0.20);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _rakennaValittuHintatieto(),
        SizedBox(
          height: kaavionKorkeus + 27,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final kaavionLeveys =
                  math.max(1.0, constraints.maxWidth - vasenReuna);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: vasenReuna,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        for (double arvo = 0;
                            arvo <= maksimi;
                            arvo += maksimi <= 5 ? 1 : 5)
                          Positioned(
                            top: kaavionKorkeus *
                                    (1 - arvo / maksimi) -
                                7,
                            left: 0,
                            right: 4,
                            child: Text(
                              arvo.toStringAsFixed(0),
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: tekstiVari.withValues(alpha: 0.65),
                                fontSize: 10,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) {
                        _valitseVartti(
                          event.localPosition.dx,
                          kaavionLeveys,
                        );
                      },
                      onPointerMove: (event) {
                        if (!_kosketusAktiivinen) return;

                        _valitseVartti(
                          event.localPosition.dx,
                          kaavionLeveys,
                        );
                      },
                      onPointerUp: (_) => _lopetaKosketus(),
                      onPointerCancel: (_) => _lopetaKosketus(),
                      child: Column(
                        children: [
                          SizedBox(
                            height: kaavionKorkeus,
                            width: double.infinity,
                            child: CustomPaint(
                              painter: _VarttihintaPainter(
                                hinnat: hinnat,
                                lisatSntKwh: _lisatSntKwh,
                                maksimi: maksimi,
                                keski: _keskihinta,
                                halpaRaja:
                                    _hintahalytysAsetukset.alleRaja,
                                kallisRaja:
                                    _hintahalytysAsetukset.yliRaja,
                                viivaVari: viivaVari,
                                valittuIndeksi: _valittuVartti,
                                nykyinenIndeksi:
                                    _nykyinenVarttiIndeksi,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          SizedBox(
                            height: 22,
                            child: Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                for (final tunti in [
                                  '00',
                                  '06',
                                  '12',
                                  '18',
                                  '24',
                                ])
                                  Text(
                                    tunti,
                                    style: TextStyle(
                                      color: tekstiVari.withValues(
                                        alpha: 0.70,
                                      ),
                                      fontSize: 10,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _rakennaSelite() {
    Widget kohta(Color vari, String teksti) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: vari,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            teksti,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      );
    }

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 10,
      runSpacing: 8,
      children: [
        kohta(
          Colors.green,
          'Halpa alle ${_muotoileHinta(_hintahalytysAsetukset.alleRaja)}',
        ),
        kohta(
          Colors.amber.shade700,
          'Rajoitusten välissä',
        ),
        kohta(
          Colors.redAccent,
          'Kallis yli ${_muotoileHinta(_hintahalytysAsetukset.yliRaja)}',
        ),
        kohta(Colors.deepPurpleAccent, 'Meneillään'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final paiva = _valittuPaivaData;

    final paivamaara = paiva == null
        ? null
        : _muotoilePaivamaara(paiva.paivamaara);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Vartin kokonaishinnat, c/kWh',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 14),
            _rakennaPaivavalinta(context),
            if (_valittuPaiva == 1 && widget.huominen == null)
              const Padding(
                padding: EdgeInsets.only(top: 7),
                child: Text(
                  'Huomisen hinnat julkaistaan yleensä noin klo 14.',
                  style: TextStyle(fontSize: 11),
                ),
              ),
            if (paivamaara != null) ...[
              const SizedBox(height: 12),
              Text(
                paivamaara,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 8),
            _rakennaKaavio(context),
            if (_hinnat.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Ka. ${_muotoileHinta(_keskihinta)}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Min. ${_muotoileHinta(_pieninHinta)}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    'Max. ${_muotoileHinta(_suurinHinta)}',
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _rakennaSelite(),
              const SizedBox(height: 10),
              Text(
                'Hinnat sisältävät ALV:n. '
                'Siirto ja marginaali lisätään, jos ne on '
                'otettu käyttöön asetuksissa.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (widget.ladataan)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: LinearProgressIndicator(),
              ),
          ],
        ),
      ),
    );
  }
}

class _VarttihintaPainter extends CustomPainter {
  final List<PorssisahkoHinta> hinnat;
  final double lisatSntKwh;
  final double maksimi;
  final double keski;
  final double halpaRaja;
  final double kallisRaja;
  final Color viivaVari;
  final int? valittuIndeksi;
  final int? nykyinenIndeksi;

  const _VarttihintaPainter({
    required this.hinnat,
    required this.lisatSntKwh,
    required this.maksimi,
    required this.keski,
    required this.halpaRaja,
    required this.kallisRaja,
    required this.viivaVari,
    required this.valittuIndeksi,
    required this.nykyinenIndeksi,
  });

  Color _vari(double hinta) {
    if (hinta < halpaRaja) return Colors.green;
    if (hinta > kallisRaja) return Colors.redAccent;
    return Colors.amber.shade700;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (hinnat.isEmpty || maksimi <= 0) return;

    final ruudukkoMaali = Paint()
      ..color = viivaVari
      ..strokeWidth = 0.8;

    final askel = maksimi <= 5 ? 1.0 : 5.0;

    for (double arvo = 0; arvo <= maksimi; arvo += askel) {
      final y = size.height - (arvo / maksimi * size.height);

      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        ruudukkoMaali,
      );
    }

    final askelLeveys = size.width / hinnat.length;
    final palkinLeveys = math.max(1.0, askelLeveys * 0.72);

    for (int i = 0; i < hinnat.length; i++) {
      final porssihinta = hinnat[i].hintaSntKwh;
      final kokonaishinta = porssihinta + lisatSntKwh;

      final palkinKorkeus =
          (kokonaishinta / maksimi * size.height)
              .clamp(0.0, size.height);

      final vasen = i * askelLeveys +
          (askelLeveys - palkinLeveys) / 2;

      final oikea = vasen + palkinLeveys;
      final yla = size.height - palkinKorkeus;

      final valittu = valittuIndeksi == i;
      final meneillaan = nykyinenIndeksi == i;

      final palkinVari = valittu
          ? Colors.blue
          : meneillaan
              ? Colors.deepPurpleAccent
              : _vari(porssihinta);

      final palkkiMaali = Paint()
        ..color = palkinVari
        ..style = PaintingStyle.fill;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(vasen, yla, oikea, size.height),
          const Radius.circular(1.5),
        ),
        palkkiMaali,
      );

      if (valittu) {
        final korostusMaali = Paint()
          ..color = Colors.blue
          ..strokeWidth = 1.5;

        canvas.drawLine(
          Offset((vasen + oikea) / 2, 0),
          Offset((vasen + oikea) / 2, size.height),
          korostusMaali,
        );
      }
    }

    final keskiY = size.height -
        (keski / maksimi * size.height).clamp(0.0, size.height);

    final keskiMaali = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..strokeWidth = 1.5;

    const katkoviivanPituus = 7.0;
    const vali = 5.0;

    for (double x = 0; x < size.width; x += katkoviivanPituus + vali) {
      canvas.drawLine(
        Offset(x, keskiY),
        Offset(
          math.min(x + katkoviivanPituus, size.width),
          keskiY,
        ),
        keskiMaali,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VarttihintaPainter oldDelegate) {
    return oldDelegate.hinnat != hinnat ||
        oldDelegate.lisatSntKwh != lisatSntKwh ||
        oldDelegate.maksimi != maksimi ||
        oldDelegate.keski != keski ||
        oldDelegate.halpaRaja != halpaRaja ||
        oldDelegate.kallisRaja != kallisRaja ||
        oldDelegate.viivaVari != viivaVari ||
        oldDelegate.valittuIndeksi != valittuIndeksi ||
        oldDelegate.nykyinenIndeksi != nykyinenIndeksi;
  }
}