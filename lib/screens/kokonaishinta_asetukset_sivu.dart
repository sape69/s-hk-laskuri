
import 'package:flutter/material.dart';

import '../services/kokonaishinta_asetukset_palvelu.dart';

class KokonaishintaAsetuksetSivu extends StatefulWidget {
  const KokonaishintaAsetuksetSivu({super.key});

  @override
  State<KokonaishintaAsetuksetSivu> createState() =>
      _KokonaishintaAsetuksetSivuState();
}

class _KokonaishintaAsetuksetSivuState
    extends State<KokonaishintaAsetuksetSivu> {
  final KokonaishintaAsetuksetPalvelu _palvelu =
      KokonaishintaAsetuksetPalvelu();

  final TextEditingController _siirtoController =
      TextEditingController();

  final TextEditingController _marginaaliController =
      TextEditingController();

  KokonaishintaAsetukset _asetukset =
      const KokonaishintaAsetukset();

  bool _ladataan = true;
  bool _tallennetaan = false;

  @override
  void initState() {
    super.initState();
    _lataaAsetukset();
  }

  @override
  void dispose() {
    _siirtoController.dispose();
    _marginaaliController.dispose();
    super.dispose();
  }

  Future<void> _lataaAsetukset() async {
    try {
      final asetukset = await _palvelu.haeAsetukset();

      if (!mounted) return;

      setState(() {
        _asetukset = asetukset;
        _siirtoController.text =
            asetukset.siirtoSntKwh.toStringAsFixed(2);
        _marginaaliController.text =
            asetukset.marginaaliSntKwh.toStringAsFixed(2);
        _ladataan = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Asetusten lataaminen epäonnistui.'),
        ),
      );
    }
  }

  double _lueHinta(String teksti) {
    return double.tryParse(
          teksti.trim().replaceAll(',', '.'),
        ) ??
        0.0;
  }

  Future<void> _tallenna({
    KokonaishintaAsetukset? uudetAsetukset,
  }) async {
    final siirto = _lueHinta(_siirtoController.text);
    final marginaali = _lueHinta(_marginaaliController.text);

    if (siirto < 0 ||
        marginaali < 0 ||
        !siirto.isFinite ||
        !marginaali.isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Hinnan täytyy olla vähintään 0.'),
        ),
      );
      return;
    }

    final tallennettava = (uudetAsetukset ?? _asetukset).kopioi(
      siirtoSntKwh: siirto,
      marginaaliSntKwh: marginaali,
    );

    setState(() {
      _asetukset = tallennettava;
      _tallennetaan = true;
    });

    try {
      await _palvelu.tallennaAsetukset(tallennettava);

      if (!mounted) return;

      setState(() {
        _tallennetaan = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _tallennetaan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Asetusten tallentaminen epäonnistui.'),
        ),
      );
    }
  }

  Widget _hintaKentta({
    required String otsikko,
    required String ohjeteksti,
    required TextEditingController controller,
    required bool kaytossa,
    required ValueChanged<bool> onKaytossaMuuttuu,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                otsikko,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              value: kaytossa,
              onChanged: (arvo) {
                onKaytossaMuuttuu(arvo);
              },
            ),
            Text(
              ohjeteksti,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              enabled: !_ladataan,
              keyboardType:
                  const TextInputType.numberWithOptions(
                decimal: true,
                signed: false,
              ),
              decoration: const InputDecoration(
                labelText: 'Hinta',
                suffixText: 'snt/kWh',
                border: OutlineInputBorder(),
              ),
              onChanged: (_) {
                // Hinta tallennetaan kentän valmistuttua.
              },
              onEditingComplete: () {
                FocusScope.of(context).unfocus();
                _tallenna();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sähkön kokonaishinta'),
        centerTitle: true,
      ),
      body: _ladataan
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Voit lisätä sähkönsiirron ja sähkönmyyjän '
                      'marginaalin pörssisähkön hintaan. '
                      'Asetukset vaikuttavat sovelluksen '
                      'kokonaishintalaskentaan.',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _hintaKentta(
                  otsikko: 'Sähkönsiirto',
                  ohjeteksti:
                      'Lisää oman verkkoyhtiösi energiamaksu.',
                  controller: _siirtoController,
                  kaytossa: _asetukset.siirtoKaytossa,
                  onKaytossaMuuttuu: (arvo) {
                    _tallenna(
                      uudetAsetukset: _asetukset.kopioi(
                        siirtoKaytossa: arvo,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                _hintaKentta(
                  otsikko: 'Myyjän marginaali',
                  ohjeteksti:
                      'Lisää sähkösopimuksesi marginaali.',
                  controller: _marginaaliController,
                  kaytossa: _asetukset.marginaaliKaytossa,
                  onKaytossaMuuttuu: (arvo) {
                    _tallenna(
                      uudetAsetukset: _asetukset.kopioi(
                        marginaaliKaytossa: arvo,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Käytössä olevat lisät',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${_asetukset.lisatYhteensaSntKwh.toStringAsFixed(2).replaceAll('.', ',')} snt/kWh',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall,
                        ),
                        if (_tallennetaan)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: LinearProgressIndicator(),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _tallennetaan
                      ? null
                      : () => _tallenna(),
                  icon: const Icon(Icons.save),
                  label: const Text('Tallenna asetukset'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Huomaa: pörssisähkön hintaan sisältyy jo ALV. '
                  'Sitä ei lisätä tässä uudelleen.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
    );
  }
}
