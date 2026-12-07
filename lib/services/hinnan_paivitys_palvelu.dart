
import 'dart:async';

/// Huolehtii huomisen pörssisähkön automaattisesta tarkistamisesta.
///
/// Tarkistus alkaa klo 13.00 ja jatkuu viiden minuutin välein,
/// kunnes huomisen hinnat on saatu onnistuneesti.
class HinnanPaivitysPalvelu {
  final Future<bool> Function() paivita;

  Timer? _ajastin;
  bool _haetaan = false;
  bool _hinnatLoytyneet = false;

  HinnanPaivitysPalvelu({
    required this.paivita,
  });

  /// Käynnistää automaattisen tarkistuksen.
  void kaynnista() {
    if (_ajastin != null) return;

    _ajastin = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _tarkista(),
    );

    // Tarkistetaan myös heti, jos kello on jo yli 13.00.
    _tarkista();
  }

  Future<void> _tarkista() async {
    if (_hinnatLoytyneet || _haetaan) return;

    final nyt = DateTime.now();
    final minuutit = nyt.hour * 60 + nyt.minute;

    // Huomisen hintoja ei yleensä julkaista ennen iltapäivää.
    if (minuutit < 13 * 60) return;

    _haetaan = true;

    try {
      final onnistui = await paivita();

      if (onnistui) {
        _hinnatLoytyneet = true;
        pysayta();
      }
    } catch (_) {
      // Virheen jälkeen yritetään uudelleen seuraavalla kierroksella.
    } finally {
      _haetaan = false;
    }
  }

  /// Pysäyttää automaattisen tarkistuksen.
  void pysayta() {
    _ajastin?.cancel();
    _ajastin = null;
  }

  /// Vapauttaa ajastimen resurssit.
  void dispose() {
    pysayta();
  }
}
