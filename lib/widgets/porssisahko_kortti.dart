
import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';

class PorssisahkoKortti extends StatelessWidget {
  final PorssisahkoPaiva? paiva;
  final bool ladataan;
  final String? virhe;
  final VoidCallback onPaivita;
  final VoidCallback onAvaaLahde;

  const PorssisahkoKortti({
    super.key,
    required this.paiva,
    required this.ladataan,
    required this.virhe,
    required this.onPaivita,
    required this.onAvaaLahde,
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

  Widget _rakennaHintatieto(
    BuildContext context,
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

  @override
  Widget build(BuildContext context) {
    final hinnat = paiva;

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
                      if (hinnat != null)
                        Text(
                          _muotoilePaivamaara(hinnat.paivamaara),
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
            if (ladataan && hinnat == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (hinnat == null)
              Column(
                children: [
                  const Icon(
                    Icons.schedule,
                    size: 38,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    virhe ?? 'Huomisen hintoja odotetaan.',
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
                    onPressed: ladataan ? null : onPaivita,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Hae hinnat uudelleen'),
                  ),
                ],
              )
            else ...[
              Row(
                children: [
                  _rakennaHintatieto(
                    context,
                    'Keskihinta',
                    _muotoileHinta(hinnat.keskihintaSntKwh),
                    Icons.show_chart,
                  ),
                  const SizedBox(width: 8),
                  _rakennaHintatieto(
                    context,
                    'Halvin vartti',
                    hinnat.halvin == null
                        ? '–'
                        : _muotoileHinta(
                            hinnat.halvin!.hintaSntKwh,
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
                    context,
                    'Kallein vartti',
                    hinnat.kallein == null
                        ? '–'
                        : _muotoileHinta(
                            hinnat.kallein!.hintaSntKwh,
                          ),
                    Icons.trending_up,
                    vari: Colors.red,
                  ),
                  const SizedBox(width: 8),
                  _rakennaHintatieto(
                    context,
                    'Hintajaksoja',
                    '${hinnat.hinnat.length}',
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
                final halvimmat = [...hinnat.hinnat]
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
                    '${hinnat.hinnat.length} hintajaksoa, '
                    '15 minuutin välein',
                  ),
                  children: [
                    ...hinnat.hinnat.map((hinta) {
                      final onHalpa = hinnat.halvin != null &&
                          hinta.hintaSntKwh ==
                              hinnat.halvin!.hintaSntKwh;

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
              if (ladataan)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(),
                ),
            ],
            const Divider(height: 24),
            Center(
              child: TextButton.icon(
                onPressed: onAvaaLahde,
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
}
