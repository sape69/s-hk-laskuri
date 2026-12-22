import 'dart:async';

import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';
import '../services/hintahalytys_palvelu.dart';
import '../services/kokonaishinta_asetukset_palvelu.dart';

class NykyinenSahkonhintaKortti extends StatefulWidget {
  final PorssisahkoPaiva? paiva;

  const NykyinenSahkonhintaKortti({
    super.key,
    required this.paiva,
  });

  @override
  State<NykyinenSahkonhintaKortti> createState() =>
      _NykyinenSahkonhintaKorttiState();
}

class _NykyinenSahkonhintaKorttiState
    extends State<NykyinenSahkonhintaKortti> {
  Timer? _paivitysAjastin;

  final HintahalytysPalvelu _hintahalytysPalvelu =
      HintahalytysPalvelu();

  final KokonaishintaAsetuksetPalvelu _kokonaishintaPalvelu =
      KokonaishintaAsetuksetPalvelu();

  HintahalytysAsetukset _asetukset =
      const HintahalytysAsetukset();

  KokonaishintaAsetukset _kokonaishintaAsetukset =
      const KokonaishintaAsetukset();

  @override
  void initState() {
    super.initState();

    _lataaAsetukset();

    _paivitysAjastin = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (!mounted) return;

        _lataaAsetukset();

        setState(() {});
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

      final hintahalytys =
          tulokset[0] as HintahalytysAsetukset;
      final kokonaishinta =
          tulokset[1] as KokonaishintaAsetukset;

      setState(() {
        _asetukset = hintahalytys;
        _kokonaishintaAsetukset = kokonaishinta;
      });
    } catch (e) {
      debugPrint('Hintaasetusten lataaminen epäonnistui: $e');
    }
  }

  @override
  void dispose() {
    _paivitysAjastin?.cancel();
    super.dispose();
  }

  PorssisahkoHinta? get _nykyinenHinta {
    final hinnat = widget.paiva?.hinnat;

    if (hinnat == null || hinnat.isEmpty) {
      return null;
    }

    final nyt = DateTime.now();

    for (final hinta in hinnat) {
      final alkaa = hinta.alkaa.toLocal();
      final paattyy = hinta.paattyy.toLocal();

      if (!nyt.isBefore(alkaa) && nyt.isBefore(paattyy)) {
        return hinta;
      }
    }

    return null;
  }

  double _kokonaishinta(double porssihinta) {
    return _kokonaishintaAsetukset.lisaaHintaan(porssihinta);
  }

  String _muotoileHinta(double hinta) {
    return hinta.toStringAsFixed(2).replaceAll('.', ',');
  }

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();

    return '${paikallinen.hour.toString().padLeft(2, '0')}:'
        '${paikallinen.minute.toString().padLeft(2, '0')}';
  }

  Color _hinnanVari(double hinta) {
    if (hinta < _asetukset.alleRaja) {
      return Colors.green;
    }

    if (hinta > _asetukset.yliRaja) {
      return Colors.redAccent;
    }

    return Colors.amber.shade700;
  }

  String _hinnanTila(double hinta) {
    if (hinta < _asetukset.alleRaja) {
      return 'Edullinen sähkö';
    }

    if (hinta > _asetukset.yliRaja) {
      return 'Kallis sähkö';
    }

    return 'Rajoitusten välissä';
  }

  @override
  Widget build(BuildContext context) {
    final hinta = _nykyinenHinta;
    final teema = Theme.of(context);

    if (hinta == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(
                Icons.electric_bolt,
                color: teema.colorScheme.primary,
                size: 30,
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tämän hetken sähkönhinta',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Nykyistä varttihintaa ei ole saatavilla.',
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final vari = _hinnanVari(hinta.hintaSntKwh);
    final tila = _hinnanTila(hinta.hintaSntKwh);

    final alku = hinta.alkaa.toLocal();
    final loppu = hinta.paattyy.toLocal();

    final kokonaishinta = _kokonaishinta(hinta.hintaSntKwh);
    final lisat = _kokonaishintaAsetukset.lisatYhteensaSntKwh;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(
              color: vari,
              width: 5,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.electric_bolt,
                  color: vari,
                  size: 25,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Tämän hetken sähkönhinta',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: vari.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'NYT',
                    style: TextStyle(
                      color: vari,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Text(
              _muotoileHinta(kokonaishinta),
              style: TextStyle(
                color: vari,
                fontSize: 36,
                fontWeight: FontWeight.bold,
                height: 1.0,
              ),
            ),

            const SizedBox(height: 4),

            const Text(
              'c/kWh • kokonaishinta',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),

            if (lisat > 0) ...[
              const SizedBox(height: 8),
              Text(
                'Pörssisähkö ${_muotoileHinta(hinta.hintaSntKwh)} '
                '+ lisät ${_muotoileHinta(lisat)} c/kWh',
                style: TextStyle(
                  fontSize: 11,
                  color: teema.colorScheme.onSurface
                      .withValues(alpha: 0.70),
                ),
              ),
            ],

            const SizedBox(height: 9),

            Row(
              children: [
                Icon(
                  Icons.schedule,
                  size: 15,
                  color: teema.colorScheme.onSurface
                      .withValues(alpha: 0.65),
                ),
                const SizedBox(width: 5),
                Text(
                  'Voimassa ${_muotoileAika(alku)}–'
                  '${_muotoileAika(loppu)}',
                  style: TextStyle(
                    fontSize: 12,
                    color: teema.colorScheme.onSurface
                        .withValues(alpha: 0.75),
                  ),
                ),
                const Spacer(),
                Flexible(
                  child: Text(
                    tila,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: vari,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            Text(
              'Pörssisähkön hinta sisältää ALV 25,5 %. '
              'Siirto ja marginaali lisätään vain, jos ne '
              'on otettu käyttöön asetuksissa.',
              style: TextStyle(
                fontSize: 10,
                color: teema.colorScheme.onSurface
                    .withValues(alpha: 0.60),
              ),
            ),
          ],
        ),
      ),
    );
  }
}