
import 'package:flutter/material.dart';

import '../services/hintahalytys_palvelu.dart';

class HintahalytysKortti extends StatelessWidget {
  final HintahalytysAsetukset asetukset;
  final ValueChanged<HintahalytysAsetukset> onMuuta;

  const HintahalytysKortti({
    super.key,
    required this.asetukset,
    required this.onMuuta,
  });

  String _muotoileHinta(double arvo) {
    return arvo.toStringAsFixed(2).replaceAll('.', ',');
  }

  String get _tilateksti {
    final tilat = <String>[];

    if (asetukset.alleKaytossa) {
      tilat.add(
        'Halpa alle ${_muotoileHinta(asetukset.alleRaja)} snt/kWh',
      );
    } else {
      tilat.add('Halpahälytys pois');
    }

    if (asetukset.yliKaytossa) {
      tilat.add(
        'Kallis yli ${_muotoileHinta(asetukset.yliRaja)} snt/kWh',
      );
    } else {
      tilat.add('Kallishälytys pois');
    }

    return tilat.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final vari = Theme.of(context).colorScheme;

    return Card(
      elevation: 1,
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          initiallyExpanded: false,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16,
          ),
          leading: Icon(
            Icons.notifications_active_outlined,
            color: vari.primary,
            size: 28,
          ),
          title: const Text(
            'HINTAHÄLYTYKSET',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.4,
            ),
          ),
          subtitle: Text(
            _tilateksti,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          children: [
            const Divider(height: 1),
            const SizedBox(height: 8),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Saat puhelimeesi ilmoituksen, kun sähkön hinta '
                'alittaa tai ylittää asettamasi rajan.',
              ),
            ),

            const SizedBox(height: 12),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Ilmoita, kun sähkö halpenee',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Ilmoitus, kun hinta alittaa rajan.',
              ),
              secondary: const Icon(
                Icons.trending_down,
                color: Colors.green,
              ),
              value: asetukset.alleKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(
                    alleKaytossa: arvo,
                  ),
                );
              },
            ),

            if (asetukset.alleKaytossa)
              Padding(
                padding: const EdgeInsets.only(
                  left: 48,
                  right: 8,
                  bottom: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ilmoitusraja: '
                      '${_muotoileHinta(asetukset.alleRaja)} snt/kWh',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Slider(
                      value: asetukset.alleRaja,
                      min: 0,
                      max: 50,
                      divisions: 100,
                      label: _muotoileHinta(asetukset.alleRaja),
                      onChanged: (arvo) {
                        onMuuta(
                          asetukset.copyWith(
                            alleRaja: arvo,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

            const Divider(),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Ilmoita, kun sähkö kallistuu',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Ilmoitus, kun hinta ylittää rajan.',
              ),
              secondary: const Icon(
                Icons.trending_up,
                color: Colors.red,
              ),
              value: asetukset.yliKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(
                    yliKaytossa: arvo,
                  ),
                );
              },
            ),

            if (asetukset.yliKaytossa)
              Padding(
                padding: const EdgeInsets.only(
                  left: 48,
                  right: 8,
                  bottom: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Ilmoitusraja: '
                      '${_muotoileHinta(asetukset.yliRaja)} snt/kWh',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Slider(
                      value: asetukset.yliRaja,
                      min: 0,
                      max: 50,
                      divisions: 100,
                      label: _muotoileHinta(asetukset.yliRaja),
                      onChanged: (arvo) {
                        onMuuta(
                          asetukset.copyWith(
                            yliRaja: arvo,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 8),

            Text(
              'Oletusrajat: alle 5 snt/kWh ja yli 15 snt/kWh.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
