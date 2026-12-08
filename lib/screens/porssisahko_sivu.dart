
import 'package:flutter/material.dart';

import '../services/porssisahko_palvelu.dart';
import '../widgets/24h_hintakalenteri.dart';

/// Erillinen pörssisähkön hintasivu.
class PorssisahkoSivu extends StatefulWidget {
  const PorssisahkoSivu({super.key});

  @override
  State<PorssisahkoSivu> createState() => _PorssisahkoSivuState();
}

class _PorssisahkoSivuState extends State<PorssisahkoSivu> {
  final PorssisahkoPalvelu _palvelu = PorssisahkoPalvelu();

  List<PorssisahkoHinta> _hinnat = [];
  bool _ladataan = false;
  String? _virhe;

  @override
  void initState() {
    super.initState();
    _haeHinnat();
  }

  @override
  void dispose() {
    _palvelu.dispose();
    super.dispose();
  }

  Future<void> _haeHinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_ladataan) return;

    setState(() {
      _ladataan = true;
      _virhe = null;
    });

    try {
      final hinnat = await _palvelu.haeSeuraavan24hHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _hinnat = hinnat;
        _ladataan = false;

        if (hinnat.isEmpty) {
          _virhe =
              'Seuraavan 24 tunnin hintatietoja ei ole saatavilla.';
        }
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataan = false;
        _virhe =
            'Hintojen hakeminen epäonnistui. '
            'Tarkista internetyhteys ja yritä uudelleen.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pörssisähkön hinnat'),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _ladataan
                ? null
                : () => _haeHinnat(ohitaValimuisti: true),
            tooltip: 'Päivitä hinnat',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _haeHinnat(ohitaValimuisti: true),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.show_chart,
                          color: Theme.of(context).colorScheme.primary,
                          size: 28,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'PÖRSSISÄHKÖN HINTAKATSAUS',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Tarkastele seuraavan 24 tunnin '
                      'sähkön hintoja, edullisimpia jaksoja '
                      'ja suositeltuja käyttöaikoja.',
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Hinnat päivittyvät hintapalvelusta. '
                      'Voit päivittää tiedot myös vetämällä sivua alaspäin.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            if (_virhe != null && _hinnat.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Icon(
                        Icons.cloud_off,
                        size: 38,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _virhe!,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _ladataan
                            ? null
                            : () => _haeHinnat(
                                  ohitaValimuisti: true,
                                ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Yritä uudelleen'),
                      ),
                    ],
                  ),
                ),
              )
            else
              Hintakalenteri24h(
                hinnat: _hinnat,
                ladataan: _ladataan,
                onPaivita: () => _haeHinnat(
                  ohitaValimuisti: true,
                ),
              ),

            const SizedBox(height: 16),

            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Hintakalenteri näyttää saatavilla olevat '
                        'pörssisähkön hinnat. Verkkopalvelumaksut '
                        'ja sähkönsiirto eivät sisälly näihin '
                        'energiahintoihin.',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
