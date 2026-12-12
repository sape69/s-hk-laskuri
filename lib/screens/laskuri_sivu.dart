
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/porssisahko_palvelu.dart';
import '../services/hinnan_paivitys_palvelu.dart';
import '../services/hintahalytys_palvelu.dart';
import '../widgets/varttihinnat_kortti.dart';
import '../widgets/nykyinen_sahkonhinta_kortti.dart';
import '../widgets/hintahalytys_kortti.dart';
import '../widgets/sovelluksen_valikko.dart';

import 'porssisahko_sivu.dart';
import 'sahkonkulutus_sivu.dart';
import 'saasto_laskuri_sivu.dart';
import 'hintahalytykset_sivu.dart';
import 'omat_laitteet_sivu.dart';
import 'sopimusvertailu_sivu.dart';
import 'asetukset_sivu.dart';

class LaskuriSivu extends StatefulWidget {
  const LaskuriSivu({super.key});

  @override
  State<LaskuriSivu> createState() => _LaskuriSivuState();
}

class _LaskuriSivuState extends State<LaskuriSivu> {
  final PorssisahkoPalvelu _porssiPalvelu =
      PorssisahkoPalvelu();

  final HintahalytysPalvelu _hintahalytysPalvelu =
      HintahalytysPalvelu();

  late final HinnanPaivitysPalvelu _hinnanPaivitysPalvelu;
  late final Future<void> _hintahalytysAlustus;

  // Tätä listaa käytetään edelleen hintahälytysten tarkistamiseen.
  List<PorssisahkoHinta> _seuraavan24hHinnat = [];

  PorssisahkoPaiva? _eilisenHintadata;
  PorssisahkoPaiva? _tamanPaivanHintadata;
  PorssisahkoPaiva? _huomisenHintadata;

  bool _ladataanPorssihintoja = false;
  String? _porssihintaVirhe;

  HintahalytysAsetukset _hintahalytysAsetukset =
      const HintahalytysAsetukset();

  SovelluksenValikkoKohde _valittuKohde =
      SovelluksenValikkoKohde.etusivu;

  @override
  void initState() {
    super.initState();

    _hintahalytysAlustus = _alustaHintahalytykset();

    _haeSeuraavan24hHinnat();

    _hinnanPaivitysPalvelu = HinnanPaivitysPalvelu(
      paivita: _paivitaAutomaattisesti,
    );

    _hinnanPaivitysPalvelu.kaynnista();
  }

  @override
  void dispose() {
    _hinnanPaivitysPalvelu.dispose();
    _porssiPalvelu.dispose();
    super.dispose();
  }

  Future<void> _alustaHintahalytykset() async {
    try {
      await _hintahalytysPalvelu.alusta();
    } catch (e) {
      debugPrint('Ilmoitusten alustus epäonnistui: $e');
    }

    try {
      final asetukset =
          await _hintahalytysPalvelu.haeAsetukset();

      if (!mounted) return;

      setState(() {
        _hintahalytysAsetukset = asetukset;
      });
    } catch (e) {
      debugPrint(
        'Hintahälytysten asetusten lataus epäonnistui: $e',
      );
    }
  }

  Future<void> _paivitaHintahalytysAsetukset(
    HintahalytysAsetukset asetukset,
  ) async {
    setState(() {
      _hintahalytysAsetukset = asetukset;
    });

    try {
      await _hintahalytysPalvelu.tallennaAsetukset(
        asetukset,
      );
    } catch (e) {
      debugPrint('Hintahälytysten tallennus epäonnistui: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hintahälytysten asetusten tallennus epäonnistui.',
          ),
        ),
      );
    }
  }

  Future<void> _tarkistaHintahalytykset(
    List<PorssisahkoHinta> hinnat,
  ) async {
    try {
      await _hintahalytysAlustus;
      await _hintahalytysPalvelu.tarkistaHinta(hinnat);
    } catch (e) {
      debugPrint('Hintahälytyksen tarkistus epäonnistui: $e');
    }
  }

  Future<void> _haeSeuraavan24hHinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_ladataanPorssihintoja) return;

    setState(() {
      _ladataanPorssihintoja = true;
      _porssihintaVirhe = null;
    });

    try {
      // Seuraavan 24 tunnin hinnat hintahälytyksiä varten.
      final hinnat =
          await _porssiPalvelu.haeSeuraavan24hHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      // Eilisen tietoja haetaan erikseen.
      // Jos niitä ei ole saatavilla, muu hintojen lataus jatkuu normaalisti.
      PorssisahkoPaiva? eilisenData;

      try {
        eilisenData = await _porssiPalvelu.haeEilisenHinnat(
          ohitaValimuisti: ohitaValimuisti,
        );
      } catch (e) {
        debugPrint('Eilisen hintojen haku epäonnistui: $e');
        eilisenData = null;
      }

      // Tämän päivän hinnat.
      final tamanPaivanData =
          await _porssiPalvelu.haeTamanPaivanHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      // Huomisen hinnat, jos ne on jo julkaistu.
      final huomisenData =
          await _porssiPalvelu.haeHuomisenHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _seuraavan24hHinnat = hinnat;
        _eilisenHintadata = eilisenData;
        _tamanPaivanHintadata = tamanPaivanData;
        _huomisenHintadata = huomisenData;
        _ladataanPorssihintoja = false;

        if (hinnat.isEmpty) {
          _porssihintaVirhe =
              'Hintatietoja ei ole tällä hetkellä saatavilla.';
        } else {
          _porssihintaVirhe = null;
        }
      });

      await _tarkistaHintahalytykset(hinnat);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _ladataanPorssihintoja = false;
        _porssihintaVirhe =
            'Hintojen hakeminen epäonnistui. '
            'Tarkista internetyhteys tai yritä myöhemmin uudelleen.';
      });
    }
  }

  Future<bool> _paivitaAutomaattisesti() async {
    if (!mounted) return false;

    try {
      final huomisenHinnat =
          await _porssiPalvelu.haeHuomisenHinnat(
        ohitaValimuisti: true,
      );

      if (!mounted) return false;

      await _haeSeuraavan24hHinnat(
        ohitaValimuisti: true,
      );

      if (!mounted) return false;

      return huomisenHinnat != null &&
          huomisenHinnat.hinnat.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> _avaaHintalahde() async {
    final uri = Uri.parse('https://spotwatts.com/fi/fi');

    try {
      final avattu = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!avattu && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Hintalähteen avaaminen epäonnistui.',
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Hintalähteen avaaminen epäonnistui.',
          ),
        ),
      );
    }
  }

  void _valitseValikosta(
    SovelluksenValikkoKohde kohde,
  ) {
    Navigator.of(context).pop();

    if (kohde == SovelluksenValikkoKohde.etusivu) {
      setState(() {
        _valittuKohde =
            SovelluksenValikkoKohde.etusivu;
      });
      return;
    }

    Widget? sivu;

    switch (kohde) {
      case SovelluksenValikkoKohde.etusivu:
        return;

      case SovelluksenValikkoKohde.porssisahko:
        sivu = const PorssisahkoSivu();
        break;

      case SovelluksenValikkoKohde.sahkolaskuri:
        sivu = const SahkonkulutusSivu();
        break;

      case SovelluksenValikkoKohde.saastolaskuri:
        sivu = const SaastoLaskuriSivu();
        break;

      case SovelluksenValikkoKohde.hintahalytykset:
        sivu = const HintahalytyksetSivu();
        break;

      case SovelluksenValikkoKohde.omatLaitteet:
        sivu = const OmatLaitteetSivu();
        break;

      case SovelluksenValikkoKohde.sopimusvertailu:
        sivu = const SopimusvertailuSivu();
        break;

      case SovelluksenValikkoKohde.asetukset:
        sivu = const AsetuksetSivu();
        break;
    }

    if (sivu == null) return;

    setState(() {
      _valittuKohde = kohde;
    });

    Navigator.of(context)
        .push(
      MaterialPageRoute<void>(
        builder: (_) => sivu!,
      ),
    )
        .then((_) {
      if (!mounted) return;

      setState(() {
        _valittuKohde =
            SovelluksenValikkoKohde.etusivu;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sähkölaskuri'),
        centerTitle: true,
      ),
      drawer: SovelluksenValikko(
        valittuKohde: _valittuKohde,
        onValinta: _valitseValikosta,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NykyinenSahkonhintaKortti(
              paiva: _tamanPaivanHintadata,
            ),

            const SizedBox(height: 12),

            VarttihinnatKortti(
              eilen: _eilisenHintadata,
              tanaan: _tamanPaivanHintadata,
              huominen: _huomisenHintadata,
              ladataan: _ladataanPorssihintoja,
              onPaivita: () => _haeSeuraavan24hHinnat(
                ohitaValimuisti: true,
              ),
            ),

            const SizedBox(height: 16),

            HintahalytysKortti(
              asetukset: _hintahalytysAsetukset,
              onMuuta: _paivitaHintahalytysAsetukset,
            ),

            const SizedBox(height: 8),

            if (_porssihintaVirhe != null &&
                _seuraavan24hHinnat.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  _porssihintaVirhe!,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.error,
                    fontSize: 12,
                  ),
                ),
              ),

            Center(
              child: TextButton.icon(
                onPressed: _avaaHintalahde,
                icon: const Icon(
                  Icons.open_in_new,
                  size: 16,
                ),
                label: const Text(
                  'Avaa Spotwatts-hintapalvelu',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
