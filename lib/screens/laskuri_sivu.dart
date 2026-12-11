
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/laite_presetit.dart';
import '../models/tallennettu_laite.dart';
import '../services/laite_varasto.dart';
import '../services/porssisahko_palvelu.dart';
import '../services/hinnan_paivitys_palvelu.dart';
import '../services/laskenta_palvelu.dart';
import '../services/hintahalytys_palvelu.dart';
import '../widgets/laite_muokkaus_dialogi.dart';
import '../widgets/tulos_kortti.dart';
import '../widgets/24h_hintakalenteri.dart';
import '../widgets/varttihinnat_kortti.dart';
import '../widgets/laitevalitsin.dart';
import '../widgets/laite_lista.dart';
import '../widgets/laskurin_saatimet.dart';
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
  final LaiteVarasto _varasto = LaiteVarasto();
  final PorssisahkoPalvelu _porssiPalvelu =
      PorssisahkoPalvelu();
  final HintahalytysPalvelu _hintahalytysPalvelu =
      HintahalytysPalvelu();

  late final HinnanPaivitysPalvelu _hinnanPaivitysPalvelu;
  late final Future<void> _hintahalytysAlustus;

  List<PorssisahkoHinta> _seuraavan24hHinnat = [];

  PorssisahkoPaiva? _tamanPaivanHintadata;
  PorssisahkoPaiva? _huomisenHintadata;

  bool _ladataanPorssihintoja = false;
  String? _porssihintaVirhe;

  late final TextEditingController _tehoController;
  late final TextEditingController _hintaController;

  List<TallennettuLaite> _tallennetutLaitteet = [];
  bool _ladataan = true;

  HintahalytysAsetukset _hintahalytysAsetukset =
      const HintahalytysAsetukset();

  String _valittuLaite = 'Sauna';
  double _tehoW = 6000;
  double _tunnitPaivassa = 1.5;
  double _hintaSntPerKwh = 12.0;

  Aikavali _aikavali = Aikavali.kuukausi;

  SovelluksenValikkoKohde _valittuKohde =
      SovelluksenValikkoKohde.etusivu;

  @override
  void initState() {
    super.initState();

    _tehoController = TextEditingController(
      text: _tehoW.toStringAsFixed(0),
    );

    _hintaController = TextEditingController(
      text: _hintaSntPerKwh.toStringAsFixed(2),
    );

    _hintahalytysAlustus = _alustaHintahalytykset();

    _alustaLaitteet();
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
    _tehoController.dispose();
    _hintaController.dispose();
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
      final hinnat =
          await _porssiPalvelu.haeSeuraavan24hHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      final tamanPaivanData =
          await _porssiPalvelu.haeTamanPaivanHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      final huomisenData =
          await _porssiPalvelu.haeHuomisenHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _seuraavan24hHinnat = hinnat;
        _tamanPaivanHintadata = tamanPaivanData;
        _huomisenHintadata = huomisenData;
        _ladataanPorssihintoja = false;

        if (hinnat.isEmpty) {
          _porssihintaVirhe =
              'Seuraavan 24 tunnin hintatietoja ei ole saatavilla.';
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

  Future<void> _alustaLaitteet() async {
    final laitteet = await _varasto.lataaLaitteet();

    if (!mounted) return;

    setState(() {
      _tallennetutLaitteet = laitteet;
      _ladataan = false;
    });
  }

  double? _parseNumero(String syote) {
    final siisti = syote.replaceAll(',', '.').trim();
    return double.tryParse(siisti);
  }

  void _synkronoiTehoKentta(double uusiTeho) {
    final teksti = uusiTeho.toStringAsFixed(0);

    if (_tehoController.text != teksti) {
      _tehoController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(
          offset: teksti.length,
        ),
      );
    }
  }

  void _synkronoiHintaKentta(double uusiHinta) {
    final teksti = uusiHinta.toStringAsFixed(2);

    if (_hintaController.text != teksti) {
      _hintaController.value = TextEditingValue(
        text: teksti,
        selection: TextSelection.collapsed(
          offset: teksti.length,
        ),
      );
    }
  }

  void _asetaTeho(
    double arvo, {
    bool merkitseOmaksi = true,
  }) {
    final rajattu = arvo.clamp(1.0, 50000.0);

    setState(() {
      _tehoW = rajattu;

      if (merkitseOmaksi &&
          _valittuLaite != 'Oma laite' &&
          !oletusPresetit.any(
            (p) =>
                p.nimi == _valittuLaite &&
                p.tehoW == rajattu,
          )) {
        _valittuLaite = 'Oma laite';
      }
    });

    _synkronoiTehoKentta(rajattu);
  }

  void _asetaHinta(double arvo) {
    final rajattu = arvo.clamp(0.0, 200.0);

    setState(() {
      _hintaSntPerKwh = rajattu;
    });

    _synkronoiHintaKentta(rajattu);
  }

  void _kasitteleTehoSyote(String syote) {
    final parsed = _parseNumero(syote);
    if (parsed == null) return;

    final rajattu = parsed.clamp(1.0, 50000.0);

    setState(() {
      _tehoW = rajattu;

      if (_valittuLaite != 'Oma laite' &&
          !oletusPresetit.any(
            (p) =>
                p.nimi == _valittuLaite &&
                p.tehoW == rajattu,
          )) {
        _valittuLaite = 'Oma laite';
      }
    });
  }

  void _kasitteleHintaSyote(String syote) {
    final parsed = _parseNumero(syote);
    if (parsed == null) return;

    final rajattu = parsed.clamp(0.0, 200.0);

    setState(() {
      _hintaSntPerKwh = rajattu;
    });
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

  double get _nykyinenKulutusKwh {
    return LaskentaPalvelu.laskeKulutusKwh(
      tehoW: _tehoW,
      tunnitPaivassa: _tunnitPaivassa,
      kerroin: _kerroin,
    );
  }

  double get _nykyinenKustannusEuroa {
    return LaskentaPalvelu.laskeKustannusEuroa(
      kulutusKwh: _nykyinenKulutusKwh,
      hintaSntPerKwh: _hintaSntPerKwh,
    );
  }

  double get _yhteisKulutusKwh {
    return LaskentaPalvelu.laskeYhteisKulutus(
      _tallennetutLaitteet,
      _kerroin,
    );
  }

  double get _yhteisKustannusEuroa {
    return LaskentaPalvelu.laskeYhteisKustannus(
      _tallennetutLaitteet,
      _kerroin,
    );
  }

  void _valitsePreset(LaitePreset preset) {
    setState(() {
      _valittuLaite = preset.nimi;
      _tehoW = preset.tehoW;
      _tunnitPaivassa = preset.tunnitPaivassa;
    });

    _synkronoiTehoKentta(preset.tehoW);
  }

  Future<void> _lisaaUusiLaite() async {
    final uusiLaite = await naytaUusiLaiteDialogi(
      context,
      oletusHinta: _hintaSntPerKwh,
    );

    if (uusiLaite == null || !mounted) return;

    setState(() {
      _tallennetutLaitteet.add(uusiLaite);
      _valittuLaite = uusiLaite.nimi;
      _tehoW = uusiLaite.tehoW;
      _tunnitPaivassa = uusiLaite.tunnitPaivassa;
      _hintaSntPerKwh = uusiLaite.hintaSntPerKwh;
    });

    _synkronoiTehoKentta(uusiLaite.tehoW);
    _synkronoiHintaKentta(uusiLaite.hintaSntPerKwh);

    await _varasto.tallennaLaitteet(
      _tallennetutLaitteet,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${uusiLaite.nimi} lisätty laitelistaan.',
        ),
      ),
    );
  }

  Future<void> _muokkaaLaitetta(
    TallennettuLaite laite,
  ) async {
    final paivitetty = await naytaMuokkaaLaiteDialogi(
      context,
      laite: laite,
    );

    if (paivitetty == null || !mounted) return;

    setState(() {
      final index = _tallennetutLaitteet.indexWhere(
        (item) => item.id == laite.id,
      );

      if (index != -1) {
        _tallennetutLaitteet[index] = paivitetty;
      }
    });

    await _varasto.tallennaLaitteet(
      _tallennetutLaitteet,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${paivitetty.nimi} päivitetty.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _tyhjennaListaVarmistuksella() async {
    if (_tallennetutLaitteet.isEmpty) return;

    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tyhjennä lista'),
          content: Text(
            'Poistetaanko varmasti kaikki '
            '${_tallennetutLaitteet.length} tallennettua laitetta?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(false),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(true),
              child: const Text('Tyhjennä'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _tallennetutLaitteet.clear();
    });

    await _varasto.tallennaLaitteet(
      _tallennetutLaitteet,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tallennetut laitteet tyhjennetty.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _palautaOletuslaitteet() async {
    final palautetut = List<TallennettuLaite>.from(
      LaiteVarasto.oletusLaitteet,
    );

    setState(() {
      _tallennetutLaitteet = palautetut;
    });

    await _varasto.tallennaLaitteet(
      _tallennetutLaitteet,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Oletuslaitteet palautettu.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _poistaLaite(String id) async {
    setState(() {
      _tallennetutLaitteet.removeWhere(
        (laite) => laite.id == id,
      );
    });

    await _varasto.tallennaLaitteet(
      _tallennetutLaitteet,
    );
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
            Hintakalenteri24h(
              hinnat: _seuraavan24hHinnat,
              ladataan: _ladataanPorssihintoja,
              onPaivita: () =>
                  _haeSeuraavan24hHinnat(
                ohitaValimuisti: true,
              ),
              tehoW: _tehoW,
              tunnit: _tunnitPaivassa,
            ),

            const SizedBox(height: 16),

            VarttihinnatKortti(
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

            const SizedBox(height: 16),

            LaskurinSaatimet(
              aikavali: _aikavali,
              onAikavaliChanged: (uusi) {
                setState(() => _aikavali = uusi);
              },
              tehoW: _tehoW,
              tehoController: _tehoController,
              onTehoChanged: _kasitteleTehoSyote,
              onTehoAsetettu: (arvo) =>
                  _asetaTeho(arvo),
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

            const SizedBox(height: 16),

            TulosKortti(
              aikavaliTeksti: _aikavaliTeksti,
              valittuLaite: _valittuLaite,
              tehoW: _tehoW,
              tunnitPaivassa: _tunnitPaivassa,
              hintaSntPerKwh: _hintaSntPerKwh,
              nykyinenKulutusKwh: _nykyinenKulutusKwh,
              nykyinenKustannusEuroa:
                  _nykyinenKustannusEuroa,
              laitteidenMaara:
                  _tallennetutLaitteet.length,
              yhteisKulutusKwh: _yhteisKulutusKwh,
              yhteisKustannusEuroa:
                  _yhteisKustannusEuroa,
            ),

            const SizedBox(height: 18),

            Laitevalitsin(
              presetit: oletusPresetit,
              valittuLaite: _valittuLaite,
              onValitse: _valitsePreset,
              onLisaaUusi: _lisaaUusiLaite,
            ),

            const SizedBox(height: 24),

            LaiteLista(
              laitteet: _tallennetutLaitteet,
              ladataan: _ladataan,
              kerroin: _kerroin,
              onTyhjenna: _tyhjennaListaVarmistuksella,
              onPalautaOletukset:
                  _palautaOletuslaitteet,
              onMuokkaa: _muokkaaLaitetta,
              onPoista: _poistaLaite,
            ),
          ],
        ),
      ),
    );
  }
}
