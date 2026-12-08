
import 'package:flutter/material.dart';

import '../models/tallennettu_laite.dart';
import '../services/laite_varasto.dart';
import '../widgets/laite_lista.dart';
import '../widgets/laite_muokkaus_dialogi.dart';

/// Tallennettujen sähkölaitteiden hallintasivu.
class OmatLaitteetSivu extends StatefulWidget {
  const OmatLaitteetSivu({super.key});

  @override
  State<OmatLaitteetSivu> createState() => _OmatLaitteetSivuState();
}

class _OmatLaitteetSivuState extends State<OmatLaitteetSivu> {
  final LaiteVarasto _varasto = LaiteVarasto();

  List<TallennettuLaite> _laitteet = [];
  bool _ladataan = true;

  @override
  void initState() {
    super.initState();
    _lataaLaitteet();
  }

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

  Future<void> _tallenna() async {
    try {
      await _varasto.tallennaLaitteet(_laitteet);
    } catch (e) {
      debugPrint('Laitteiden tallentaminen epäonnistui: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laitteiden tallentaminen epäonnistui.'),
        ),
      );
    }
  }

  double get _paivakulutus {
    return _laitteet.fold<double>(
      0,
      (summa, laite) => summa + laite.kulutusKwh(1),
    );
  }

  double get _paivakustannus {
    return _laitteet.fold<double>(
      0,
      (summa, laite) => summa + laite.kustannusEuroa(1),
    );
  }

  double get _kuukausikulutus {
    return _paivakulutus * 30;
  }

  double get _kuukausikustannus {
    return _paivakustannus * 30;
  }

  Future<void> _lisaaLaite() async {
    final uusiLaite = await naytaUusiLaiteDialogi(
      context,
      oletusHinta: 12.0,
    );

    if (uusiLaite == null || !mounted) return;

    setState(() {
      _laitteet.add(uusiLaite);
    });

    await _tallenna();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${uusiLaite.nimi} lisätty laitelistaan.'),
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
    });

    await _tallenna();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${paivitetty.nimi} päivitetty.'),
      ),
    );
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
            'Haluatko varmasti poistaa laitteen '
            '${laite.nimi}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Poista'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _laitteet.removeWhere((item) => item.id == id);
    });

    await _tallenna();
  }

  Future<void> _tyhjennaLista() async {
    if (_laitteet.isEmpty) return;

    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tyhjennä laitelista'),
          content: Text(
            'Poistetaanko kaikki ${_laitteet.length} '
            'tallennettua laitetta?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Tyhjennä'),
            ),
          ],
        );
      },
    );

    if (vahvistettu != true || !mounted) return;

    setState(() {
      _laitteet.clear();
    });

    await _tallenna();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Laitelista tyhjennetty.'),
      ),
    );
  }

  Future<void> _palautaOletukset() async {
    final vahvistettu = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Palauta oletuslaitteet'),
          content: const Text(
            'Korvataanko nykyinen laitelista sovelluksen '
            'oletuslaitteilla?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Peruuta'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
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
    });

    await _tallenna();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Oletuslaitteet palautettu.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Omat sähkölaitteet'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Päivitä laitelista',
            onPressed: _ladataan ? null : _lataaLaitteet,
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
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                _esittely(context),
                const SizedBox(height: 16),
                _yhteenveto(context),
                const SizedBox(height: 16),
                LaiteLista(
                  laitteet: _laitteet,
                  ladataan: false,
                  kerroin: 1,
                  onTyhjenna: _tyhjennaLista,
                  onPalautaOletukset: _palautaOletukset,
                  onMuokkaa: _muokkaaLaite,
                  onPoista: _poistaLaite,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _palautaOletukset,
                  icon: const Icon(Icons.restore),
                  label: const Text('Palauta oletuslaitteet'),
                ),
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
                  Icons.devices_other,
                  size: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'OMAT SÄHKÖLAITTEET',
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
              'Tallenna kotisi sähkölaitteet ja niiden tiedot. '
              'Voit muokata laitteiden tehoa, käyttöaikaa ja '
              'sähkön hintaa sekä seurata niiden arvioitua kulutusta.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _yhteenveto(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'KOTISI LAITTEIDEN KULUTUS',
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
                    'Päivässä',
                    '${_paivakulutus.toStringAsFixed(2)} kWh',
                    Icons.bolt,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _tilasto(
                    context,
                    'Päiväkustannus',
                    '${_paivakustannus.toStringAsFixed(2)} €',
                    Icons.euro,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _tilasto(
                    context,
                    'Kuukaudessa',
                    '${_kuukausikustannus.toStringAsFixed(2)} €',
                    Icons.calendar_month,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Kuukauden arvioitu kulutus: '
              '${_kuukausikulutus.toStringAsFixed(2)} kWh',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'Arviot perustuvat tallennettujen laitteiden '
              'päivittäiseen käyttöaikaan ja omiin sähkön hintoihin.',
              style: Theme.of(context).textTheme.bodySmall,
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
}
