
import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';

/// Näyttää tallennetut laitteet ja niiden päivittäisen kulutusyhteenvedon.
class LaiteLista extends StatelessWidget {
  final List<TallennettuLaite> laitteet;
  final bool ladataan;
  final int kerroin;

  final VoidCallback onTyhjenna;
  final VoidCallback onPalautaOletukset;
  final ValueChanged<TallennettuLaite> onMuokkaa;
  final ValueChanged<String> onPoista;

  const LaiteLista({
    super.key,
    required this.laitteet,
    required this.ladataan,
    required this.kerroin,
    required this.onTyhjenna,
    required this.onPalautaOletukset,
    required this.onMuokkaa,
    required this.onPoista,
  });

  @override
  Widget build(BuildContext context) {
    final paivakulutus = laitteet.fold<double>(
      0,
      (summa, laite) => summa + laite.kulutusKwh(1),
    );

    final paivakustannus = laitteet.fold<double>(
      0,
      (summa, laite) => summa + laite.kustannusEuroa(1),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: false,
        leading: const Icon(Icons.devices_other),
        title: Text(
          'TALLENNETUT LAITTEET (${laitteet.length})',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: ladataan
            ? const Text('Ladataan laitteita...')
            : Text(
                '${paivakulutus.toStringAsFixed(2)} kWh/päivä'
                ' • ${paivakustannus.toStringAsFixed(2)} €/päivä',
              ),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        children: [
          if (ladataan)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else ...[
            _paivayhteenveto(
              context,
              paivakulutus,
              paivakustannus,
            ),
            const SizedBox(height: 12),
            if (laitteet.isEmpty)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Ei tallennettuja laitteita. Lisää laite yllä '
                      'olevalla painikkeella tai palauta oletuslaitteet.',
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onPalautaOletukset,
                      icon: const Icon(Icons.restore, size: 18),
                      label: const Text('Palauta oletuslaitteet'),
                    ),
                  ],
                ),
              )
            else ...[
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onTyhjenna,
                  icon: const Icon(
                    Icons.delete_sweep_outlined,
                    size: 18,
                  ),
                  label: const Text('Tyhjennä lista'),
                ),
              ),
              ...laitteet.map((laite) {
                final kulutus = laite.kulutusKwh(kerroin);
                final hinta = laite.kustannusEuroa(kerroin);

                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(
                      '${laite.nimi} '
                      '(${laite.tehoW.toStringAsFixed(0)} W)',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${laite.tunnitPaivassa.toStringAsFixed(1)} '
                      'h/käyttöpäivä'
                      ' • ${laite.kayttopaiviaViikossa} pv/vko'
                      ' • ${laite.hintaSntPerKwh.toStringAsFixed(2)} c/kWh'
                      ' • ${kulutus.toStringAsFixed(2)} kWh',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${hinta.toStringAsFixed(2)} €',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => onMuokkaa(laite),
                          tooltip: 'Muokkaa',
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => onPoista(laite.id),
                          tooltip: 'Poista',
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ],
      ),
    );
  }

  Widget _paivayhteenveto(
    BuildContext context,
    double kulutus,
    double kustannus,
  ) {
    final vari = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: vari.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'LAITTEIDEN PÄIVITTÄINEN YHTEENVETO',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.bolt, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Yhteensä sähkönkulutusta'),
              ),
              Text(
                '${kulutus.toStringAsFixed(2)} kWh',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.euro, size: 22),
              const SizedBox(width: 8),
              const Expanded(
                child: Text('Arvioitu päiväkustannus'),
              ),
              Text(
                '${kustannus.toStringAsFixed(2)} €',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Päiväkohtainen keskiarvo huomioi myös sen, '
            'kuinka monena päivänä viikossa laitetta käytetään.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
