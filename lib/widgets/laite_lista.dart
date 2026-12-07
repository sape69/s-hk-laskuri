
import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';

/// Näyttää tallennetut laitteet ja niiden hallintatoiminnot.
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Tallennetut laitteet',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            if (laitteet.isNotEmpty)
              TextButton.icon(
                onPressed: onTyhjenna,
                icon: const Icon(
                  Icons.delete_sweep_outlined,
                  size: 18,
                ),
                label: const Text('Tyhjennä lista'),
              ),
          ],
        ),
        const SizedBox(height: 8),

        if (ladataan)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          )
        else if (laitteet.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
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
            ),
          )
        else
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
                  '${laite.tunnitPaivassa.toStringAsFixed(1)} h/pv '
                  '• ${laite.hintaSntPerKwh.toStringAsFixed(2)} snt/kWh '
                  '• ${kulutus.toStringAsFixed(2)} kWh',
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
    );
  }
}
