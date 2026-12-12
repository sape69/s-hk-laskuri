
import 'dart:async';

import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';

/// Näyttää parhaillaan voimassa olevan 15 minuutin sähkön hinnan.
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

  @override
  void initState() {
    super.initState();

    // Tarkistetaan kellonaika säännöllisesti.
    // Hinta vaihtuu automaattisesti uuden vartin alkaessa.
    _paivitysAjastin = Timer.periodic(
      const Duration(seconds: 15),
      (_) {
        if (mounted) {
          setState(() {});
        }
      },
    );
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

  double get _keskihinta {
    final hinnat = widget.paiva?.hinnat;

    if (hinnat == null || hinnat.isEmpty) {
      return 0;
    }

    return hinnat.fold<double>(
          0,
          (summa, hinta) => summa + hinta.hintaSntKwh,
        ) /
        hinnat.length;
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
    final keski = _keskihinta;

    if (hinta < keski * 0.9) {
      return Colors.green;
    }

    if (hinta > keski * 1.1) {
      return Colors.redAccent;
    }

    return Colors.amber.shade700;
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
    final alku = hinta.alkaa.toLocal();
    final loppu = hinta.paattyy.toLocal();

    final tila = hinta.hintaSntKwh < _keskihinta * 0.9
        ? 'Edullinen sähkö'
        : hinta.hintaSntKwh > _keskihinta * 1.1
            ? 'Kallis sähkö'
            : 'Lähellä päivän keskihintaa';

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
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _muotoileHinta(hinta.hintaSntKwh),
                  style: TextStyle(
                    color: vari,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    height: 1.0,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(
                    left: 7,
                    bottom: 4,
                  ),
                  child: Text(
                    'c/kWh',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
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
                Text(
                  tila,
                  style: TextStyle(
                    color: vari,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Pörssisähkön hinta sisältää ALV:n. '
              'Siirto ja sähkösopimuksen marginaali eivät sisälly hintaan.',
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
