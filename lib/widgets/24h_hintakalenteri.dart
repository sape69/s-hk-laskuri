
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

  String _muotoileHinta(double hinta) {
    return '${hinta.toStringAsFixed(2).replaceAll('.', ',')} snt/kWh';
  }

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();
    final tunnit = paikallinen.hour.toString().padLeft(2, '0');
    final minuutit = paikallinen.minute.toString().padLeft(2, '0');

    return '$tunnit:$minuutit';
  }

  String _muotoileJakso(PorssisahkoHinta hinta) {
    final nyt = DateTime.now();

    final alku = hinta.alkaa.isBefore(nyt) &&
            hinta.paattyy.isAfter(nyt)
        ? 'Nyt'
        : _muotoileAika(hinta.alkaa);

    return '$alku–${_muotoileAika(hinta.paattyy)}';
  }

  bool get _huomisenHinnatSaatavilla {
    final nyt = DateTime.now();
    final huomenna = DateTime(nyt.year, nyt.month, nyt.day + 1);

    return hinnat.any((hinta) {
      final paikallinenAlku = hinta.alkaa.toLocal();

      return paikallinenAlku.year == huomenna.year &&
          paikallinenAlku.month == huomenna.month &&
          paikallinenAlku.day == huomenna.day;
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
      ..sort(
        (a, b) => a.hintaSntKwh.compareTo(b.hintaSntKwh),
      );

    return jarjestetyt.take(3).toList();
  }

  SaastoLaskentaTulos? get _parasKayttojakso {
    if (tehoW <= 0 || tunnit <= 0 || hinnat.isEmpty) {
      return null;
    }

    return SaastoLaskentaPalvelu.laske(
      hinnat: hinnat,
      tehoW: tehoW,
      tunnit: tunnit,
    );
  }

  bool _onParasKayttojakso(PorssisahkoHinta hinta) {
    final paras = _parasKayttojakso;
    if (paras == null) return false;

    // Tarkistetaan, osuuko hintajakso suositeltuun käyttöaikaan.
    return hinta.alkaa.isBefore(paras.halvinPaattyy) &&
        hinta.paattyy.isAfter(paras.halvinAlkaa);
  }

  bool _onKolmenHalvimmanJoukossa(
    PorssisahkoHinta hinta,
  ) {
    return _halvimmat.any(
      (halvin) =>
          halvin.alkaa == hinta.alkaa &&
          halvin.paattyy == hinta.paattyy,
    );
  }

  Color _hinnanVari(
    BuildContext context,
    PorssisahkoHinta hinta,
  ) {
    if (_onKolmenHalvimmanJoukossa(hinta) ||
        hinta.hintaSntKwh < _keskihinta * 0.9) {
      return Colors.green;
    }

    if (hinta.hintaSntKwh > _keskihinta * 1.1) {
      return Colors.red;
    }

    return Colors.amber.shade700;
  }

  Widget _rakennaHuomisenHintojenIlmoitus(
    BuildContext context,
  ) {
    if (_huomisenHinnatSaatavilla) {
      return const SizedBox.shrink();
    }

    final vari = Theme.of(context).colorScheme.primary;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: vari.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: vari.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.schedule, color: vari, size: 23),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Huomisen hinnat eivät ole vielä julkaistu',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 4),
                Text(
                  'Uudet pörssisähkön hinnat julkaistaan '
                  'yleensä noin klo 14. Sovellus tarkistaa '
                  'hinnat automaattisesti klo 13.45–14.25 '
                  'viiden minuutin välein.',
                  style: TextStyle(fontSize: 12),
                ),
              ],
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
        kohta(Colors.red, 'Kallis'),
      ],
    );
  }

  Widget _rakennaParasKayttojakso(BuildContext context) {
    final paras = _parasKayttojakso;

    if (paras == null) {
      return const SizedBox.shrink();
    }

    final vari = Colors.green.shade700;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.green.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: vari,
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.bolt,
            color: vari,
            size: 27,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Paras käyttöaika valitulle laitteelle',
                  style: TextStyle(
                    color: vari,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '${_muotoileAika(paras.halvinAlkaa)}–'
                  '${_muotoileAika(paras.halvinPaattyy)}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Keskihinta ${_muotoileHinta(paras.halvinHintaSntKwh)}',
                  style: const TextStyle(fontSize: 12),
                ),
                Text(
                  'Vihreällä reunuksella merkityt jaksot '
                  'kuuluvat tähän käyttöaikaan.',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rakennaVariKartta(BuildContext context) {
    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Sähkön hintojen värikartta',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Vieritä sivusuunnassa nähdäksesi kaikki hintajaksot.',
          style: TextStyle(fontSize: 11),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final hinta in jarjestetyt)
                Builder(
                  builder: (context) {
                    final vari = _hinnanVari(context, hinta);
                    final paras = _onParasKayttojakso(hinta);

                    return Container(
                      width: 58,
                      margin: const EdgeInsets.only(right: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: vari.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: paras ? Colors.green.shade900 : vari,
                          width: paras ? 2.5 : 1,
                        ),
                      ),
                      child: Column(
                        children: [
                          if (paras)
                            Icon(
                              Icons.bolt,
                              size: 13,
                              color: Colors.green.shade900,
                            )
                          else
                            const SizedBox(height: 13),
                          Text(
                            _muotoileAika(hinta.alkaa),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: vari,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Icon(
                              vari == Colors.green
                                  ? Icons.south
                                  : vari == Colors.red
                                      ? Icons.north
                                      : Icons.remove,
                              color: Colors.white,
                              size: 17,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            hinta.hintaSntKwh.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _rakennaVariSelite(),
      ],
    );
  }

  Widget _rakennaHintarivi(
    BuildContext context,
    PorssisahkoHinta hinta,
  ) {
    final paras = _onParasKayttojakso(hinta);
    final halpa = _onKolmenHalvimmanJoukossa(hinta);
    final vari = _hinnanVari(context, hinta);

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
        style: TextStyle(
          fontWeight: FontWeight.bold,
          color: vari,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final halvin = hinnat.isEmpty
        ? null
        : hinnat.reduce(
            (a, b) =>
                a.hintaSntKwh <= b.hintaSntKwh ? a : b,
          );

    final kallein = hinnat.isEmpty
        ? null
        : hinnat.reduce(
            (a, b) =>
                a.hintaSntKwh >= b.hintaSntKwh ? a : b,
          );

    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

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
                child: Center(
                  child: CircularProgressIndicator(),
                ),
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
                    Colors.red,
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

              _rakennaParasKayttojakso(context),

              _rakennaVariKartta(context),

              const Divider(height: 28),

              Text(
                'Kolme halvinta hintajaksoa',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 6),
              ..._halvimmat.map(
                (hinta) => _rakennaHintarivi(context, hinta),
              ),
              const Divider(height: 24),
              Theme(
                data: Theme.of(context).copyWith(
                  dividerColor: Colors.transparent,
                ),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: const Text(
                    'Näytä kaikki hintajaksot',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    '${hinnat.length} saatavilla olevaa hintajaksoa',
                  ),
                  children: [
                    ...jarjestetyt.map(
                      (hinta) => _rakennaHintarivi(context, hinta),
                    ),
                  ],
                ),
              ),
              if (ladataan)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
            const Divider(height: 24),
            const Text(
              'Värit määräytyvät saatavilla olevien hintojen '
              'keskihinnan perusteella. Vihreällä reunuksella '
              'näytetään valitun laitteen edullisin käyttöjakso.',
              style: TextStyle(fontSize: 11),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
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
