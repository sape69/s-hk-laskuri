
import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';

/// Laskurin käyttöajan, tehon ja sähkön hinnan säätimet.
class LaskurinSaatimet extends StatelessWidget {
  final Aikavali aikavali;
  final ValueChanged<Aikavali> onAikavaliChanged;

  final double tehoW;
  final TextEditingController tehoController;
  final ValueChanged<String> onTehoChanged;
  final ValueChanged<double> onTehoAsetettu;

  final double tunnitPaivassa;
  final ValueChanged<double> onKayttoaikaChanged;

  final double hintaSntPerKwh;
  final TextEditingController hintaController;
  final ValueChanged<String> onHintaChanged;
  final ValueChanged<double> onHintaAsetettu;

  const LaskurinSaatimet({
    super.key,
    required this.aikavali,
    required this.onAikavaliChanged,
    required this.tehoW,
    required this.tehoController,
    required this.onTehoChanged,
    required this.onTehoAsetettu,
    required this.tunnitPaivassa,
    required this.onKayttoaikaChanged,
    required this.hintaSntPerKwh,
    required this.hintaController,
    required this.onHintaChanged,
    required this.onHintaAsetettu,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<Aikavali>(
          segments: const [
            ButtonSegment(
              value: Aikavali.paiva,
              label: Text('Päivä'),
            ),
            ButtonSegment(
              value: Aikavali.kuukausi,
              label: Text('Kuukausi'),
            ),
            ButtonSegment(
              value: Aikavali.vuosi,
              label: Text('Vuosi'),
            ),
          ],
          selected: {aikavali},
          onSelectionChanged: (set) {
            onAikavaliChanged(set.first);
          },
        ),
        const SizedBox(height: 18),
        Text('Teho: ${tehoW.toStringAsFixed(0)} W'),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.filledTonal(
              onPressed: () => onTehoAsetettu(tehoW - 50),
              icon: const Icon(Icons.remove),
              tooltip: '-50 W',
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: tehoController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Teho (W)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: onTehoChanged,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => onTehoAsetettu(tehoW + 50),
              icon: const Icon(Icons.add),
              tooltip: '+50 W',
            ),
          ],
        ),
        Slider(
          min: 5,
          max: 50000,
          divisions: 999,
          value: tehoW.clamp(5.0, 50000.0).toDouble(),
          onChanged: onTehoAsetettu,
        ),
        Text(
          'Käyttöaika: ${tunnitPaivassa.toStringAsFixed(1)} h / päivä',
        ),
        Slider(
          min: 0.1,
          max: 24.0,
          divisions: 239,
          value: tunnitPaivassa.clamp(0.1, 24.0).toDouble(),
          onChanged: onKayttoaikaChanged,
        ),
        Text(
          'Sähkön hinta: '
          '${hintaSntPerKwh.toStringAsFixed(2)} c/kWh',
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.filledTonal(
              onPressed: () => onHintaAsetettu(
                hintaSntPerKwh - 0.5,
              ),
              icon: const Icon(Icons.remove),
              tooltip: '-0,5 c/kWh',
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: hintaController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Hinta (c/kWh)',
                  isDense: true,
                  border: OutlineInputBorder(),
                ),
                onChanged: onHintaChanged,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => onHintaAsetettu(
                hintaSntPerKwh + 0.5,
              ),
              icon: const Icon(Icons.add),
              tooltip: '+0,5 c/kWh',
            ),
          ],
        ),
        Slider(
          min: 0.0,
          max: 200.0,
          divisions: 400,
          value: hintaSntPerKwh.clamp(0.0, 200.0).toDouble(),
          onChanged: onHintaAsetettu,
        ),
      ],
    );
  }
}
