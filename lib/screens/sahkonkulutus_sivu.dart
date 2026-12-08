
import 'package:flutter/material.dart';

import '../data/laite_presetit.dart';
import '../models/tallennettu_laite.dart';
import '../services/laskenta_palvelu.dart';
import '../widgets/laskurin_saatimet.dart';
import '../widgets/laitevalitsin.dart';
import '../widgets/tulos_kortti.dart';

/// Erillinen sähkönkulutuksen ja kustannusten laskurisivu.
class SahkonkulutusSivu extends StatefulWidget {
  const SahkonkulutusSivu({super.key});

  @override
  State<SahkonkulutusSivu> createState() =>
      _SahkonkulutusSivuState();
}

class _SahkonkulutusSivuState extends State<SahkonkulutusSivu> {
  late final TextEditingController _tehoController;
  late final TextEditingController _hintaController;

  String _valittuLaite = 'Sauna';

  double _tehoW = 6000;
  double _tunnitPaivassa = 1.5;
  double _hintaSntPerKwh = 12.0;

  Aikavali _aikavali = Aikavali.kuukausi;

  @override
  void initState() {
    super.initState();

    _tehoController = TextEditingController(
      text: _tehoW.toStringAsFixed(0),
    );

    _hintaController = TextEditingController(
      text: _hintaSntPerKwh.toStringAsFixed(2),
    );
  }

  @override
  void dispose() {
    _tehoController.dispose();
    _hintaController.dispose();
    super.dispose();
  }

  int get _kerroin {
    switch (_aikavali) {
      case Aikavali.paiva:
        return 1;
      case Aikavali.kuukausi:
        return 30;
      case Aikavali.vuosi:
        return 365;
    }
  }

  String get _aikavaliTeksti {
    switch (_aikavali) {
      case Aikavali.paiva:
        return 'päivässä';
      case Aikavali.kuukausi:
        return 'kuukaudessa (30 pv)';
      case Aikavali.vuosi:
        return 'vuodessa (365 pv)';
    }
  }

  double get _kulutusKwh {
    return LaskentaPalvelu.laskeKulutusKwh(
      tehoW: _tehoW,
      tunnitPaivassa: _tunnitPaivassa,
      kerroin: _kerroin,
    );
  }

  double get _kustannusEuroa {
    return LaskentaPalvelu.laskeKustannusEuroa(
      kulutusKwh: _kulutusKwh,
      hintaSntPerKwh: _hintaSntPerKwh,
    );
  }

  double? _parseNumero(String syote) {
    final siisti = syote.replaceAll(',', '.').trim();
    return double.tryParse(siisti);
  }

  void _synkronoiTehoKentta(double arvo) {
    final teksti = arvo.toStringAsFixed(0);

    if (_tehoController.text != teksti) {
      _tehoController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(
          offset: teksti.length,
        ),
      );
    }
  }

  void _synkronoiHintaKentta(double arvo) {
    final teksti = arvo.toStringAsFixed(2);

    if (_hintaController.text != teksti) {
      _hintaController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(
          offset: teksti.length,
        ),
      );
    }
  }

  void _asetaTeho(double arvo) {
    final rajattu = arvo.clamp(5.0, 50000.0);

    setState(() {
      _tehoW = rajattu;
      _valittuLaite = 'Oma laite';
    });

    _synkronoiTehoKentta(rajattu);
  }

  void _kasitteleTehoSyote(String syote) {
    final arvo = _parseNumero(syote);
    if (arvo == null) return;

    final rajattu = arvo.clamp(5.0, 50000.0);

    setState(() {
      _tehoW = rajattu;

      if (_valittuLaite != 'Oma laite' &&
          !oletusPresetit.any(
            (preset) =>
                preset.nimi == _valittuLaite &&
                preset.tehoW == rajattu,
          )) {
        _valittuLaite = 'Oma laite';
      }
    });
  }

  void _asetaHinta(double arvo) {
    final rajattu = arvo.clamp(0.0, 200.0);

    setState(() {
      _hintaSntPerKwh = rajattu;
    });

    _synkronoiHintaKentta(rajattu);
  }

  void _kasitteleHintaSyote(String syote) {
    final arvo = _parseNumero(syote);
    if (arvo == null) return;

    setState(() {
      _hintaSntPerKwh = arvo.clamp(0.0, 200.0);
    });
  }

  void _valitsePreset(LaitePreset preset) {
    setState(() {
      _valittuLaite = preset.nimi;
      _tehoW = preset.tehoW;
      _tunnitPaivassa = preset.tunnitPaivassa;
    });

    _synkronoiTehoKentta(preset.tehoW);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sähkönkulutus ja laskuri'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _esittely(context),
          const SizedBox(height: 16),
          _laitevalinnat(context),
          const SizedBox(height: 16),
          _laskurinAsetukset(context),
          const SizedBox(height: 16),
          _tulos(context),
          const SizedBox(height: 16),
          _lisatieto(context),
        ],
      ),
    );
  }

  Widget _esittely(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.electric_bolt,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'SÄHKÖNKULUTUSLASKURI',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'Laske yksittäisen sähkölaitteen kulutus ja '
              'kustannukset. Voit muuttaa laitteen tehoa, '
              'käyttöaikaa ja sähkön hintaa.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _laitevalinnat(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'VALITSE SÄHKÖLAITE',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 14),
            Laitevalitsin(
              presetit: oletusPresetit,
              valittuLaite: _valittuLaite,
              onValitse: _valitsePreset,
              onLisaaUusi: () {
                setState(() {
                  _valittuLaite = 'Oma laite';
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Voit syöttää oman laitteen tehon ja '
                      'käyttöajan alla oleviin säätimiin.',
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Valittu laite: $_valittuLaite',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _laskurinAsetukset(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'LASKENNAN ASETUKSET',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 18),
            LaskurinSaatimet(
              aikavali: _aikavali,
              onAikavaliChanged: (uusi) {
                setState(() {
                  _aikavali = uusi;
                });
              },
              tehoW: _tehoW,
              tehoController: _tehoController,
              onTehoChanged: _kasitteleTehoSyote,
              onTehoAsetettu: _asetaTeho,
              tunnitPaivassa: _tunnitPaivassa,
              onKayttoaikaChanged: (arvo) {
                setState(() {
                  _tunnitPaivassa = arvo;
                });
              },
              hintaSntPerKwh: _hintaSntPerKwh,
              hintaController: _hintaController,
              onHintaChanged: _kasitteleHintaSyote,
              onHintaAsetettu: _asetaHinta,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tulos(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(
            'LASKENNAN TULOS',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        TulosKortti(
          aikavaliTeksti: _aikavaliTeksti,
          valittuLaite: _valittuLaite,
          tehoW: _tehoW,
          tunnitPaivassa: _tunnitPaivassa,
          hintaSntPerKwh: _hintaSntPerKwh,
          nykyinenKulutusKwh: _kulutusKwh,
          nykyinenKustannusEuroa: _kustannusEuroa,
          laitteidenMaara: 0,
          yhteisKulutusKwh: 0,
          yhteisKustannusEuroa: 0,
        ),
      ],
    );
  }

  Widget _lisatieto(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Laskelma perustuu laitteen ilmoitettuun tehoon, '
                'päivittäiseen käyttöaikaan ja asettamaasi '
                'sähkön hintaan. Todellinen kulutus vaihtelee '
                'laitteen mallin ja käyttötavan mukaan. '
                'Pörssisähkön hinta voi muuttua päivän aikana.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
