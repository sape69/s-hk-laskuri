
import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';

class Laitevalitsin extends StatelessWidget {
  final List<LaitePreset> presetit;
  final String valittuLaite;
  final ValueChanged<LaitePreset> onValitse;
  final VoidCallback onLisaaUusi;

  const Laitevalitsin({
    super.key,
    required this.presetit,
    required this.valittuLaite,
    required this.onValitse,
    required this.onLisaaUusi,
  });

  double _paivakulutus(LaitePreset preset) {
    return (preset.tehoW / 1000) * preset.tunnitPaivassa;
  }

  String _muotoile(double arvo) {
    return arvo.toStringAsFixed(2).replaceAll('.', ',');
  }

  @override
  Widget build(BuildContext context) {
    final loytyykoValittu = presetit.any(
      (preset) => preset.nimi == valittuLaite,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: loytyykoValittu ? valittuLaite : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Pikavalinta',
                  prefixIcon: Icon(Icons.electrical_services),
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Valitse valmis laite'),
                items: presetit.map((preset) {
                  final kulutus = _paivakulutus(preset);

                  return DropdownMenuItem<String>(
                    value: preset.nimi,
                    child: Text(
                      '${preset.nimi} · '
                      '${preset.tehoW.toStringAsFixed(0)} W · '
                      '${_muotoile(kulutus)} kWh/pv',
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  );
                }).toList(),
                selectedItemBuilder: (context) {
                  return presetit.map((preset) {
                    final kulutus = _paivakulutus(preset);

                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${preset.nimi} · '
                        '${_muotoile(kulutus)} kWh/pv',
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                      ),
                    );
                  }).toList();
                },
                onChanged: (nimi) {
                  if (nimi == null) return;

                  final preset = presetit.firstWhere(
                    (item) => item.nimi == nimi,
                  );

                  onValitse(preset);
                },
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              tooltip: 'Lisää uusi laite omilla tiedoilla',
              onPressed: onLisaaUusi,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onLisaaUusi,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Lisää uusi laite omilla tiedoilla'),
          ),
        ),
      ],
    );
  }
}
