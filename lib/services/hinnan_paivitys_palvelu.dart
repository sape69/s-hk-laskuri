
import 'dart:async';

/// Huolehtii huomisen pörssisähkön automaattisesta tarkistamisesta.
///
/// Tarkistus alkaa klo 13.45 ja jatkuu viiden minuutin välein
/// klo 14.15 asti tai kunnes huomisen hinnat löytyvät.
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

    // Tarkistetaan heti, jos sovellus avataan tarkistusajan aikana.
    _tarkista();
  }

  Future<void> _tarkista() async {
    if (_hinnatLoytyneet || _haetaan) return;

    final nyt = DateTime.now();
    final minuutit = nyt.hour * 60 + nyt.minute;

    const aloitus = 13 * 60 + 45;
    const lopetus = 14 * 60 + 15;

    // Odotetaan tarkistusajan alkamista.
    if (minuutit < aloitus) return;

    // Tarkistusikkuna on päättynyt.
    if (minuutit > lopetus) {
      pysayta();
      return;
    }

    _haetaan = true;

    try {
      final onnistui = await paivita();

      if (onnistui) {
        _hinnatLoytyneet = true;
        pysayta();
      }
    } catch (_) {
      // Virheen jälkeen yritetään uudelleen viiden minuutin kuluttua.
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
