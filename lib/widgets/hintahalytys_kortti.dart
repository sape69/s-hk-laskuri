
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
      tilat.add('Halpa alle ${_muotoileHinta(asetukset.alleRaja)}');
    }

    if (asetukset.yliKaytossa) {
      tilat.add('Kallis yli ${_muotoileHinta(asetukset.yliRaja)}');
    }

    if (asetukset.huominenHalpaKaytossa) {
      tilat.add('Huomisen halpa');
    }

    if (asetukset.huominenKallisKaytossa) {
      tilat.add('Huomisen kallis');
    }

    return tilat.isEmpty ? 'Ei hälytyksiä käytössä' : tilat.join(' • ');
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
                'Ilmoitus, kun tämänhetkinen hinta alittaa rajan.',
              ),
              secondary: const Icon(
                Icons.trending_down,
                color: Colors.green,
              ),
              value: asetukset.alleKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(alleKaytossa: arvo),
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
                      '${_muotoileHinta(asetukset.alleRaja)} c/kWh',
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
                          asetukset.copyWith(alleRaja: arvo),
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
                'Ilmoitus, kun tämänhetkinen hinta ylittää rajan.',
              ),
              secondary: const Icon(
                Icons.trending_up,
                color: Colors.red,
              ),
              value: asetukset.yliKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(yliKaytossa: arvo),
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
                      '${_muotoileHinta(asetukset.yliRaja)} c/kWh',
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
                          asetukset.copyWith(yliRaja: arvo),
                        );
                      },
                    ),
                  ],
                ),
              ),

            const Divider(height: 24),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'HUOMISEN HINTAHÄLYTYKSET',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.4,
                ),
              ),
            ),

            const SizedBox(height: 6),

            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Saat ilmoituksen, kun huomisen hinnat julkaistaan '
                'ja valitsemasi hintaraja täyttyy.',
              ),
            ),

            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Huomenna sähkö on halpaa',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Ilmoitus, jos huomisen halvin hinta alittaa '
                '${_muotoileHinta(asetukset.alleRaja)} c/kWh.',
              ),
              secondary: const Icon(
                Icons.wb_sunny_outlined,
                color: Colors.green,
              ),
              value: asetukset.huominenHalpaKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(
                    huominenHalpaKaytossa: arvo,
                  ),
                );
              },
            ),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                'Huomenna sähkö on kallista',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                'Ilmoitus, jos huomisen kallein hinta ylittää '
                '${_muotoileHinta(asetukset.yliRaja)} c/kWh.',
              ),
              secondary: const Icon(
                Icons.warning_amber_outlined,
                color: Colors.red,
              ),
              value: asetukset.huominenKallisKaytossa,
              onChanged: (arvo) {
                onMuuta(
                  asetukset.copyWith(
                    huominenKallisKaytossa: arvo,
                  ),
                );
              },
            ),

            const SizedBox(height: 8),

            Text(
              'Oletusrajat: alle 5 c/kWh ja yli 15 c/kWh.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
