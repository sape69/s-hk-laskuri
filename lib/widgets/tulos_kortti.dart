import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class TulosKortti extends StatelessWidget {
  final String aikavaliTeksti;
  final String valittuLaite;
  final double tehoW;
  final double tunnitPaivassa;
  final double hintaSntPerKwh;
  final double nykyinenKulutusKwh;
  final double nykyinenKustannusEuroa;
  final int laitteidenMaara;
  final double yhteisKulutusKwh;
  final double yhteisKustannusEuroa;

  const TulosKortti({
    super.key,
    required this.aikavaliTeksti,
    required this.valittuLaite,
    required this.tehoW,
    required this.tunnitPaivassa,
    required this.hintaSntPerKwh,
    required this.nykyinenKulutusKwh,
    required this.nykyinenKustannusEuroa,
    required this.laitteidenMaara,
    required this.yhteisKulutusKwh,
    required this.yhteisKustannusEuroa,
  });

  String _muodostaYhteenvetoTeksti() {
    final buffer = StringBuffer()
      ..writeln('Sähkölaitelaskuri – yhteenveto ($aikavaliTeksti):')
      ..writeln(
        '• Tämä laskelma ($valittuLaite, ${tehoW.toStringAsFixed(0)} W, '
        '${tunnitPaivassa.toStringAsFixed(1)} h/pv, '
        '${hintaSntPerKwh.toStringAsFixed(2)} snt/kWh): '
        '${nykyinenKulutusKwh.toStringAsFixed(2)} kWh / '
        '${nykyinenKustannusEuroa.toStringAsFixed(2)} €',
      )
      ..writeln(
        '• Tallennetut laitteet yhteensä ($laitteidenMaara kpl): '
        '${yhteisKulutusKwh.toStringAsFixed(2)} kWh / '
        '${yhteisKustannusEuroa.toStringAsFixed(2)} €',
      );
    return buffer.toString().trimRight();
  }

  Future<void> _kopioiYhteenveto(BuildContext context) async {
    final teksti = _muodostaYhteenvetoTeksti();
    await Clipboard.setData(ClipboardData(text: teksti));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Yhteenveto kopioitu leikepöydälle.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            Text(
              'Tämä laskelma ($aikavaliTeksti)',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${nykyinenKustannusEuroa.toStringAsFixed(2)} €',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              '${nykyinenKulutusKwh.toStringAsFixed(2)} kWh',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const Divider(height: 20),
            Text(
              'Tallennetut laitteet yhteensä ($laitteidenMaara kpl)',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${yhteisKustannusEuroa.toStringAsFixed(2)} €  •  ${yhteisKulutusKwh.toStringAsFixed(2)} kWh',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => _kopioiYhteenveto(context),
              icon: const Icon(Icons.copy, size: 18),
              label: const Text('Kopioi yhteenveto'),
            ),
          ],
        ),
      ),
    );
  }
}
