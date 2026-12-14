
import 'package:flutter/material.dart';

/// Sovelluksen navigointikohteet.
enum SovelluksenValikkoKohde {
  etusivu,
  sahkolaskuri,
  saastolaskuri,
  hintahalytykset,
  sopimusvertailu,
  asetukset,
}

/// Sovelluksen hampurilaisvalikko.
class SovelluksenValikko extends StatelessWidget {
  final SovelluksenValikkoKohde valittuKohde;
  final ValueChanged<SovelluksenValikkoKohde> onValinta;

  const SovelluksenValikko({
    super.key,
    required this.valittuKohde,
    required this.onValinta,
  });

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            _ylatunniste(context),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.etusivu,
                    otsikko: 'Etusivu',
                    kuvake: Icons.home_outlined,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.sahkolaskuri,
                    otsikko: 'Sähkönkulutus ja laskuri',
                    kuvake: Icons.calculate_outlined,
                  ),
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.saastolaskuri,
                    otsikko: 'Säästölaskuri',
                    kuvake: Icons.savings_outlined,
                  ),
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.hintahalytykset,
                    otsikko: 'Hintahälytykset',
                    kuvake: Icons.notifications_active_outlined,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.sopimusvertailu,
                    otsikko: 'Pörssisähkö vs. kiinteä',
                    kuvake: Icons.compare_arrows,
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  _valikkokohta(
                    context,
                    kohde: SovelluksenValikkoKohde.asetukset,
                    otsikko: 'Asetukset',
                    kuvake: Icons.settings_outlined,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'SähköVire',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context)
                          .colorScheme
                          .onSurfaceVariant,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ylatunniste(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.bolt,
            size: 42,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
          const SizedBox(height: 12),
          Text(
            'SÄHKÖVIRE',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kaikki sähköasiat yhdessä paikassa',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
          ),
        ],
      ),
    );
  }

  Widget _valikkokohta(
    BuildContext context, {
    required SovelluksenValikkoKohde kohde,
    required String otsikko,
    required IconData kuvake,
  }) {
    final valittu = valittuKohde == kohde;

    return ListTile(
      leading: Icon(kuvake),
      title: Text(
        otsikko,
        style: TextStyle(
          fontWeight: valittu ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: valittu,
      selectedTileColor:
          Theme.of(context).colorScheme.secondaryContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      onTap: () => onValinta(kohde),
    );
  }
}
