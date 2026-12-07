import 'package:flutter/material.dart';

class SaadinKentta extends StatelessWidget {
  final String otsikko;
  final String kenttaLabel;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final double min;
  final double max;
  final int divisions;
  final double value;
  final double askelPainike;
  final String tooltipMiinus;
  final String tooltipPlus;
  final ValueChanged<String> onChangedText;
  final ValueChanged<double> onChangedSlider;
  final ValueChanged<double> onStep;

  const SaadinKentta({
    super.key,
    required this.otsikko,
    required this.kenttaLabel,
    required this.controller,
    required this.keyboardType,
    required this.min,
    required this.max,
    required this.divisions,
    required this.value,
    required this.askelPainike,
    required this.tooltipMiinus,
    required this.tooltipPlus,
    required this.onChangedText,
    required this.onChangedSlider,
    required this.onStep,
  });

  @override
  Widget build(BuildContext context) {
    final rajattuArvo = value.clamp(min, max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(otsikko),
        const SizedBox(height: 8),
        Row(
          children: [
            IconButton.filledTonal(
              onPressed: () => onStep(value - askelPainike),
              icon: const Icon(Icons.remove),
              tooltip: tooltipMiinus,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                keyboardType: keyboardType,
                decoration: InputDecoration(
                  labelText: kenttaLabel,
                  isDense: true,
                  border: const OutlineInputBorder(),
                ),
                onChanged: onChangedText,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filledTonal(
              onPressed: () => onStep(value + askelPainike),
              icon: const Icon(Icons.add),
              tooltip: tooltipPlus,
            ),
          ],
        ),
        Slider(
          min: min,
          max: max,
          divisions: divisions,
          value: rajattuArvo,
          onChanged: onChangedSlider,
        ),
      ],
    );
  }
}
