
import 'package:flutter/material.dart';

import '../services/hintahalytys_palvelu.dart';
import '../widgets/hintahalytys_kortti.dart';

/// Erillinen sivu sähkön hintahälytyksille.
class HintahalytyksetSivu extends StatefulWidget {
  const HintahalytyksetSivu({super.key});

  @override
  State<HintahalytyksetSivu> createState() =>
      _HintahalytyksetSivuState();
}

class _HintahalytyksetSivuState extends State<HintahalytyksetSivu> {
  final HintahalytysPalvelu _palvelu = HintahalytysPalvelu();

  HintahalytysAsetukset _asetukset =
      const HintahalytysAsetukset();

  bool _ladataan = true;
  bool _tallennetaan = false;
  String? _virhe;

  @override
  void initState() {
    super.initState();
    _alusta();
  }

  Future<void> _alusta() async {
    try {
      await _palvelu.alusta();
      final asetukset = await _palvelu.haeAsetukset();

      if (!mounted) return;

      setState(() {
        _asetukset = asetukset;
        _ladataan = false;
        _virhe = null;
      });
    } catch (e) {
      debugPrint('Hintahälytysten alustus epäonnistui: $e');

      if (!mounted) return;

      setState(() {
        _ladataan = false;
        _virhe = 'Hintahälytysten asetusten lataaminen epäonnistui.';
      });
    }
  }

  Future<void> _paivitaAsetukset(
    HintahalytysAsetukset uudetAsetukset,
  ) async {
    final vanhatAsetukset = _asetukset;

    setState(() {
      _asetukset = uudetAsetukset;
      _tallennetaan = true;
    });

    try {
      await _palvelu.tallennaAsetukset(uudetAsetukset);

      if (!mounted) return;

      setState(() {
        _tallennetaan = false;
        _virhe = null;
      });
    } catch (e) {
      debugPrint('Hintahälytysten tallennus epäonnistui: $e');

      if (!mounted) return;

      setState(() {
        _asetukset = vanhatAsetukset;
        _tallennetaan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Asetusten tallentaminen epäonnistui. '
            'Yritä uudelleen.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final vari = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hintahälytykset'),
        centerTitle: true,
      ),
      body: ListView(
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
                        Icons.notifications_active_outlined,
                        size: 32,
                        color: vari.primary,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'SÄHKÖN HINTAHÄLYTYKSET',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Saat puhelimeesi ilmoituksen, kun sähkön '
                    'pörssihinta alittaa tai ylittää valitsemasi '
                    'rajan. Voit ottaa molemmat hälytykset käyttöön '
                    'tai käyttää vain toista.',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (_ladataan)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 12),
                    Text('Ladataan hälytysasetuksia...'),
                  ],
                ),
              ),
            )
          else if (_virhe != null)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      Icons.error_outline,
                      color: vari.error,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _virhe!,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _alusta,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Yritä uudelleen'),
                    ),
                  ],
                ),
              ),
            )
          else
            HintahalytysKortti(
              asetukset: _asetukset,
              onMuuta: _paivitaAsetukset,
            ),
          if (_tallennetaan)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text('Tallennetaan asetuksia...'),
                ],
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline),
                      SizedBox(width: 8),
                      Text(
                        'HUOMIOITAVAA',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    '• Halpahälytys ilmoittaa, kun hinta alittaa '
                    'asettamasi rajan.\n\n'
                    '• Kallishälytys ilmoittaa, kun hinta ylittää '
                    'asettamasi rajan.\n\n'
                    '• Sama hintajakso aiheuttaa kummallekin '
                    'hälytykselle enintään yhden ilmoituksen.\n\n'
                    '• Puhelimen ilmoitusluvan täytyy olla sallittu.',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
