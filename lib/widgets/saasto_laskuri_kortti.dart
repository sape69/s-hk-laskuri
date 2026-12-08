
import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';
import '../services/saasto_laskenta_palvelu.dart';

/// Näyttää laitteen käyttöajan siirtämisestä saatavan säästöarvion.
class SaastoLaskuriKortti extends StatelessWidget {
  final List<PorssisahkoHinta> hinnat;
  final double tehoW;
  final double tunnit;

  const SaastoLaskuriKortti({
    super.key,
    required this.hinnat,
    required this.tehoW,
    required this.tunnit,
  });

  String _euroa(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _hinta(double arvo) {
    return '${arvo.toStringAsFixed(2).replaceAll('.', ',')} snt/kWh';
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
    final tulos = SaastoLaskentaPalvelu.laske(
      hinnat: hinnat,
      tehoW: tehoW,
      tunnit: tunnit,
    );

    final vari = Theme.of(context).colorScheme.primary;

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
                  Icons.savings_outlined,
                  color: vari,
                  size: 27,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Säästölaskuri',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Katso, kuinka paljon voit säästää siirtämällä '
              'laitteen käytön halvempaan ajankohtaan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            if (hinnat.isEmpty)
              const _SaastoTyhjaTila(
                viesti:
                    'Säästölaskenta odottaa saatavilla olevia '
                    'pörssisähkön hintatietoja.',
              )
            else if (tulos == null)
              const _SaastoTyhjaTila(
                viesti:
                    'Valitulle käyttöajalle ei löytynyt '
                    'kokonaista yhtenäistä hintajaksoa '
                    'seuraavan 24 tunnin aikana.',
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _TietoLaatikko(
                      otsikko: 'Kulutus',
                      arvo:
                          '${tulos.kulutusKwh.toStringAsFixed(2).replaceAll('.', ',')} kWh',
                      kuvake: Icons.bolt,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _TietoLaatikko(
                      otsikko: 'Keskihinta',
                      arvo: _hinta(tulos.keskihintaSntKwh),
                      kuvake: Icons.show_chart,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              _KustannusRivi(
                otsikko: 'Kustannus keskihinnalla',
                arvo: _euroa(tulos.keskimaarainenKustannusEuroa),
              ),
              _KustannusRivi(
                otsikko: 'Kustannus halvimpana aikana',
                arvo: _euroa(tulos.halvinKustannusEuroa),
                korostettu: true,
              ),

              const SizedBox(height: 14),

              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tulos.saastoEuroa >= 0
                      ? Colors.green.withValues(alpha: 0.10)
                      : Colors.orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: tulos.saastoEuroa >= 0
                        ? Colors.green.withValues(alpha: 0.3)
                        : Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      tulos.saastoEuroa >= 0
                          ? 'Arvioitu säästö'
                          : 'Halvin aika on keskihintaa kalliimpi',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _euroa(tulos.saastoEuroa.abs()),
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(
                            color: tulos.saastoEuroa >= 0
                                ? Colors.green.shade700
                                : Colors.orange.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    Text(
                      '${tulos.saastoProsenttia.abs().toStringAsFixed(1).replaceAll('.', ',')} %',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Container(
                padding: const EdgeInsets.all(12),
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
                        Icon(
                          Icons.access_time,
                          size: 20,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Halvin käyttöajankohta',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${_paivamaara(tulos.halvinAlkaa)} '
                      '${_aika(tulos.halvinAlkaa)}–'
                      '${_aika(tulos.halvinPaattyy)}',
                      style:
                          Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Käyttöjakson keskihinta: '
                      '${_hinta(tulos.halvinHintaSntKwh)}',
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              Text(
                'Arvio perustuu laitteen tasaiseen tehonkulutukseen '
                'ja saatavilla oleviin pörssisähkön hintoihin. '
                'Laskelma ei sisällä sähkönsiirtoa tai muita '
                'kiinteitä maksuja.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TietoLaatikko extends StatelessWidget {
  final String otsikko;
  final String arvo;
  final IconData kuvake;

  const _TietoLaatikko({
    required this.otsikko,
    required this.arvo,
    required this.kuvake,
  });

  @override
  Widget build(BuildContext context) {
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
}

class _KustannusRivi extends StatelessWidget {
  final String otsikko;
  final String arvo;
  final bool korostettu;

  const _KustannusRivi({
    required this.otsikko,
    required this.arvo,
    this.korostettu = false,
  });

  @override
  Widget build(BuildContext context) {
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
}

class _SaastoTyhjaTila extends StatelessWidget {
  final String viesti;

  const _SaastoTyhjaTila({
    required this.viesti,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        children: [
          const Icon(
            Icons.info_outline,
            size: 34,
          ),
          const SizedBox(height: 8),
          Text(
            viesti,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
