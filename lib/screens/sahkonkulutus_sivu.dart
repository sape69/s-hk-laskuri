import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';
import '../services/laskenta_palvelu.dart';
import '../services/laite_varasto.dart';
import '../services/porssisahko_palvelu.dart';
import '../services/kokonaishinta_asetukset_palvelu.dart';
import '../widgets/laskurin_saatimet.dart';
import '../widgets/tulos_kortti.dart';
import '../widgets/laite_lista.dart';
import '../widgets/laite_muokkaus_dialogi.dart';
import '../widgets/saasto_laskuri_kortti.dart';

/// Yhdistetty sähkönkulutus-, laite- ja säästölaskuri.
class SahkonkulutusSivu extends StatefulWidget {
  const SahkonkulutusSivu({super.key});

  @override
  State<SahkonkulutusSivu> createState() =>
      _SahkonkulutusSivuState();
}

class _SahkonkulutusSivuState extends State<SahkonkulutusSivu> {
  final LaiteVarasto _varasto = LaiteVarasto();

  final PorssisahkoPalvelu _porssiPalvelu =
      PorssisahkoPalvelu();

  final KokonaishintaAsetuksetPalvelu _kokonaishintaPalvelu =
      KokonaishintaAsetuksetPalvelu();

  KokonaishintaAsetukset _kokonaishintaAsetukset =
      const KokonaishintaAsetukset();

  late final TextEditingController _tehoController;
  late final TextEditingController _hintaController;

  List<TallennettuLaite> _laitteet = [];
  List<PorssisahkoHinta> _saastoHinnat = [];

  String? _valittuLaiteId;
  String _valittuLaite = 'Oma laskelma';

  double _tehoW = 6000;
  double _tunnitPaivassa = 1.5;
  double _hintaSntPerKwh = 12.0;

  Aikavali _aikavali = Aikavali.kuukausi;

  bool _ladataan = true;
  bool _tallennetaan = false;
  bool _haetaanSaastohintoja = false;

  String? _saastoVirhe;

  @override
  void initState() {
    super.initState();

    _tehoController = TextEditingController(
      text: _tehoW.toStringAsFixed(0),
    );

    _hintaController = TextEditingController(
      text: _hintaSntPerKwh.toStringAsFixed(2),
    );

    _lataaLaitteet();
    _haeSaastohinnat();
    _lataaKokonaishintaAsetukset();
  }

  @override
  void dispose() {
    _tehoController.dispose();
    _hintaController.dispose();
    _porssiPalvelu.dispose();
    super.dispose();
  }

  Future<void> _lataaKokonaishintaAsetukset() async {
    try {
      final asetukset =
          await _kokonaishintaPalvelu.haeAsetukset();

      if (!mounted) return;

      setState(() {
        _kokonaishintaAsetukset = asetukset;
      });
    } catch (e) {
      debugPrint(
        'Kokonaishinnan asetusten lataaminen epäonnistui: $e',
      );
    }
  }

  double get _lisatSntKwh =>
      _kokonaishintaAsetukset.lisatYhteensaSntKwh;

  double get _kokonaishintaSntKwh =>
      _kokonaishintaAsetukset.lisaaHintaan(
        _hintaSntPerKwh,
      );

  Future<void> _lataaLaitteet() async {
    try {
      final laitteet = await _varasto.lataaLaitteet();

      if (!mounted) return;

      setState(() {
        _laitteet = laitteet;
        _ladataan = false;
      });
    } catch (e) {
      debugPrint('Laitteiden lataaminen epäonnistui: $e');

      if (!mounted) return;

      setState(() {
        _ladataan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laitteiden lataaminen epäonnistui.'),
        ),
      );
    }
  }

  Future<void> _haeSaastohinnat({
    bool ohitaValimuisti = false,
  }) async {
    if (_haetaanSaastohintoja) return;

    setState(() {
      _haetaanSaastohintoja = true;
      _saastoVirhe = null;
    });

    try {
      final hinnat =
          await _porssiPalvelu.haeSeuraavan24hHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (!mounted) return;

      setState(() {
        _saastoHinnat = hinnat;
        _haetaanSaastohintoja = false;

        if (hinnat.isEmpty) {
          _saastoVirhe =
              'Hintatietoja ei ole tällä hetkellä saatavilla.';
        }
      });
    } catch (e) {
      debugPrint(
        'Säästölaskurin hintojen haku epäonnistui: $e',
      );

      if (!mounted) return;

      setState(() {
        _haetaanSaastohintoja = false;
        _saastoVirhe =
            'Hintojen hakeminen epäonnistui. '
            'Tarkista internetyhteys ja yritä uudelleen.';
      });
    }
  }

  Future<void> _tallennaLaitteet() async {
    if (_tallennetaan) return;

    _tallennetaan = true;

    try {
      await _varasto.tallennaLaitteet(_laitteet);
    } catch (e) {
      debugPrint(
        'Laitteiden tallentaminen epäonnistui: $e',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laitteiden tallentaminen epäonnistui.'),
        ),
      );
    } finally {
      _tallennetaan = false;
    }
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
      hintaSntPerKwh: _kokonaishintaSntKwh,
    );
  }

  double get _yhteisKulutus {
    return _laitteet.fold<double>(
      0,
      (summa, laite) =>
          summa + laite.kulutusKwh(_kerroin),
    );
  }

  double get _yhteisKustannus {
    return _laitteet.fold<double>(
      0,
      (summa, laite) =>
          summa +
          laite.kustannusEuroa(
            _kerroin,
            lisatSntKwh: _lisatSntKwh,
          ),
    );
  }

  double? _parseNumero(String syote) {
    return double.tryParse(
      syote.replaceAll(',', '.').trim(),
    );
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

  void _valitseLaite(TallennettuLaite laite) {
    setState(() {
      _valittuLaiteId = laite.id;
      _valittuLaite = laite.nimi;
      _tehoW = laite.tehoW;
      _tunnitPaivassa = laite.tunnitPaivassa;
      _hintaSntPerKwh = laite.hintaSntPerKwh;
    });

    _synkronoiTehoKentta(_tehoW);
    _synkronoiHintaKentta(_hintaSntPerKwh);
  }

  void _valitseOmaLaskelma() {
    setState(() {
      _valittuLaiteId = null;
      _valittuLaite = 'Oma laskelma';
    });
  }

  void _asetaTeho(double arvo) {
    final double rajattu =
        arvo.clamp(5.0, 50000.0).toDouble();

    setState(() {
      _tehoW = rajattu;
      _valittuLaiteId = null;
      _valittuLaite = 'Oma laskelma';
    });

    _synkronoiTehoKentta(rajattu);
  }

  void _kasitteleTehoSyote(String syote) {
    final arvo = _parseNumero(syote);
    if (arvo == null) return;

    final double rajattu =
        arvo.clamp(5.0, 50000.0).toDouble();

    setState(() {
      _tehoW = rajattu;
      _valittuLaiteId = null;
      _valittuLaite = 'Oma laskelma';
    });
  }

  void _asetaHinta(double arvo) {
    final double rajattu =
        arvo.clamp(0.0, 200.0).toDouble();

    setState(() {
      _hintaSntPerKwh = rajattu;
    });

    _synkronoiHintaKentta(rajattu);
  }

  void _kasitteleHintaSyote(String syote) {
    final arvo = _parseNumero(syote);
    if (arvo == null) return;

    setState(() {
      _hintaSntPerKwh =
          arvo.clamp(0.0, 200.0).toDouble();
    });
  }

  Future<void> _lisaaLaite() async {
    final uusiLaite = await naytaUusiLaiteDialogi(
      context,
      oletusHinta: _hintaSntPerKwh,
    );

    if (uusiLaite == null || !mounted) return;

    setState(() {
      _laitteet.add(uusiLaite);
    });

    await _tallennaLaitteet();

    if (!mounted) return;

    _valitseLaite(uusiLaite);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${uusiLaite.nimi} lisätty laitelistaan.',
        ),
      ),
    );
  }

  Future<void> _muokkaaLaite(TallennettuLaite laite) async {
    final paivitetty = await naytaMuokkaaLaiteDialogi(
      context,
      laite: laite,
    );

    if (paivitetty == null || !mounted) return;

    setState(() {
      final indeksi = _laitteet.indexWhere(
        (item) => item.id == laite.id,
      );

      if (indeksi != -1) {
        _laitteet[indeksi] = paivitetty;
      }

      if (_valittuLaiteId == laite.id) {
        _valittuLaite = paivitetty.nimi;
        _tehoW = paivitetty.tehoW;
        _tunnitPaivassa = paivitetty.tunnitPaivassa;
        _hintaSntPerKwh = paivitetty.hintaSntPerKwh;
      }
    });

    if (_valittuLaiteId == laite.id) {
      _synkronoiTehoKentta(_tehoW);
      _synkronoiHintaKentta(_hintaSntPerKwh);
    }

    await _tallennaLaitteet();
  }

  Future<void> _poistaLaite(String id) async {
    final laite = _laitteet.firstWhere(
      (item) => item.id == id,
    );

    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Poista laite'),
          content: Text(
            'Haluatko varmasti poistaa laitteen ${laite.nimi}?',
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
              child: const Text('Poista'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _laitteet.removeWhere((item) => item.id == id);

      if (_valittuLaiteId == id) {
        _valittuLaiteId = null;
        _valittuLaite = 'Oma laskelma';
      }
    });

    await _tallennaLaitteet();
  }

  Future<void> _tyhjennaLista() async {
    if (_laitteet.isEmpty) return;

    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tyhjennä laitelista'),
          content: Text(
            'Poistetaanko kaikki ${_laitteet.length} tallennettua laitetta?',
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
      _laitteet.clear();
      _valittuLaiteId = null;
      _valittuLaite = 'Oma laskelma';
    });

    await _tallennaLaitteet();
  }

  Future<void> _palautaOletukset() async {
    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Palauta oletuslaitteet'),
          content: const Text(
            'Korvataanko nykyinen laitelista sovelluksen oletuslaitteilla?',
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
              child: const Text('Palauta'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _laitteet = List<TallennettuLaite>.from(
        LaiteVarasto.oletusLaitteet,
      );
      _valittuLaiteId = null;
      _valittuLaite = 'Oma laskelma';
    });

    await _tallennaLaitteet();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Sähkönkulutus ja säästö'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Päivitä säästölaskurin hinnat',
            onPressed: _haetaanSaastohintoja
                ? null
                : () => _haeSaastohinnat(
                      ohitaValimuisti: true,
                    ),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _ladataan ? null : _lisaaLaite,
        icon: const Icon(Icons.add),
        label: const Text('Lisää laite'),
      ),
      body: _ladataan
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                16,
                16,
                16,
                100,
              ),
              children: [
                _esittely(context),
                const SizedBox(height: 16),
                _laitteenValinta(context),
                const SizedBox(height: 16),
                _laskurinAsetukset(context),
                const SizedBox(height: 16),
                _tulos(context),
                const SizedBox(height: 16),
                _laitteidenYhteenveto(context),
                const SizedBox(height: 12),
                LaiteLista(
                  laitteet: _laitteet,
                  ladataan: false,
                  kerroin: _kerroin,
                  onTyhjenna: _tyhjennaLista,
                  onPalautaOletukset: _palautaOletukset,
                  onMuokkaa: _muokkaaLaite,
                  onPoista: _poistaLaite,
                ),
                const SizedBox(height: 16),
                SaastoLaskuriKortti(
                  hinnat: _saastoHinnat,
                  tehoW: _tehoW,
                  tunnit: _tunnitPaivassa,
                ),
                if (_haetaanSaastohintoja)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Center(
                      child: Text(
                        'Päivitetään säästölaskurin hintoja...',
                      ),
                    ),
                  ),
                if (_saastoVirhe != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _saastoVirhe!,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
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
                    'SÄHKÖNKULUTUS JA SÄÄSTÖ',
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
              'Hallitse sähkölaitteitasi, laske niiden kulutus '
              'ja selvitä, milloin sähkön käyttö on edullisinta.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _laitteenValinta(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'VALITSE LASKETTAVA LAITE',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _valittuLaiteId,
              isExpanded: true,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.electrical_services),
                labelText: 'Oma laite',
              ),
              hint: const Text('Valitse tallennettu laite'),
              items: [
                const DropdownMenuItem<String>(
                  value: null,
                  child: Text('Oma laskelma'),
                ),
                ..._laitteet.map(
                  (laite) => DropdownMenuItem<String>(
                    value: laite.id,
                    child: Text(
                      '${laite.nimi} (${laite.tehoW.toStringAsFixed(0)} W)',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
              onChanged: (id) {
                if (id == null) {
                  _valitseOmaLaskelma();
                  return;
                }

                final laite = _laitteet.firstWhere(
                  (item) => item.id == id,
                );

                _valitseLaite(laite);
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _lisaaLaite,
              icon: const Icon(Icons.add),
              label: const Text('Lisää uusi oma laite'),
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
            'YKSITTÄISEN LAITTEEN LASKELMA',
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
          hintaSntPerKwh: _kokonaishintaSntKwh,
          nykyinenKulutusKwh: _kulutusKwh,
          nykyinenKustannusEuroa: _kustannusEuroa,
          laitteidenMaara: _laitteet.length,
          yhteisKulutusKwh: _yhteisKulutus,
          yhteisKustannusEuroa: _yhteisKustannus,
        ),
      ],
    );
  }

  Widget _laitteidenYhteenveto(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KAIKKIEN LAITTEIDEN YHTEISKULUTUS',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _tilasto(
                    context,
                    'Laitteita',
                    '${_laitteet.length} kpl',
                    Icons.devices,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _tilasto(
                    context,
                    'Kulutus',
                    '${_yhteisKulutus.toStringAsFixed(2)} kWh',
                    Icons.bolt,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _tilasto(
              context,
              'Kustannukset ($_aikavaliTeksti)',
              '${_yhteisKustannus.toStringAsFixed(2)} €',
              Icons.euro,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tilasto(
    BuildContext context,
    String otsikko,
    String arvo,
    IconData kuvake,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context)
            .colorScheme
            .surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kuvake, size: 21),
          const SizedBox(height: 8),
          Text(
            otsikko,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Text(
            arvo,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
        ],
      ),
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
                'Laskelmat perustuvat laitteiden ilmoitettuun tehoon, '
                'päivittäiseen käyttöaikaan ja sähkön hintaan. '
                'Käytössä olevat siirto- ja marginaalilisät '
                'huomioidaan kustannuksissa. '
                'Pörssisähkön hinnassa ALV 25,5 % on jo mukana. '
                'Säästölaskurin arvio perustuu saatavilla oleviin '
                'pörssisähkön hintoihin. Todellinen kulutus ja säästö '
                'voivat vaihdella.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}