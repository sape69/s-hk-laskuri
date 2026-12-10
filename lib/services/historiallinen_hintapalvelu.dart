
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Yhden päivän toteutunut pörssisähkön keskihinta.
class HistoriallinenPaivahinta {
  final DateTime paivamaara;
  final double keskihintaSntKwh;

  /// Päivän todellinen tuntimäärä.
  /// Huomioi myös kesä- ja talviaikaan siirtymisen.
  final double tuntienMaara;

  const HistoriallinenPaivahinta({
    required this.paivamaara,
    required this.keskihintaSntKwh,
    required this.tuntienMaara,
  });
}

/// Historiallisen hintapalvelun virhe.
class HistoriallinenHintaVirhe implements Exception {
  final String viesti;

  const HistoriallinenHintaVirhe(this.viesti);

  @override
  String toString() => viesti;
}

/// Historiallisten tunti- ja varttihintojen hakeminen.
class HistoriallinenHintaPalvelu {
  static const String _baseUrl =
      'https://porssisahkovahti.fi/api/v1/hinnat.json';

  static const Duration _valimuistinKesto =
      Duration(hours: 1);

  static const int _samanaikaisetHaut = 6;

  final http.Client _client;

  HistoriallinenHintaPalvelu({http.Client? client})
      : _client = client ?? http.Client();

  static final Map<String, _HistoriallinenValimuisti> _valimuisti =
      {};

  /// Hakee yhden päivän toteutuneet tunti- tai varttihinnat.
  Future<HistoriallinenPaivahinta> _haePaiva(
    DateTime paiva, {
    bool ohitaValimuisti = false,
  }) async {
    final avain =
        '${paiva.year}-'
        '${paiva.month.toString().padLeft(2, '0')}-'
        '${paiva.day.toString().padLeft(2, '0')}';

    if (!ohitaValimuisti) {
      final merkinta = _valimuisti[avain];

      if (merkinta != null &&
          DateTime.now().difference(merkinta.haettu) <
              _valimuistinKesto) {
        return merkinta.hinta;
      }
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'paiva': avain,
      },
    );

    final response = await _haeVastaus(uri);

    try {
      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (decoded is! Map) {
        throw const FormatException(
          'Palvelimen vastaus ei ole JSON-olio.',
        );
      }

      final json = Map<String, dynamic>.from(decoded);

      final alue = json['alue']?.toString();

      if (alue != null && alue != 'FI') {
        throw const FormatException(
          'Palvelun palauttama hinta ei ole Suomen hinta-alueelta.',
        );
      }

      final rawHinnat = json['hinnat'];

      if (rawHinnat is! List || rawHinnat.isEmpty) {
        throw const FormatException(
          'Päivältä ei löytynyt tuntikohtaisia hintatietoja.',
        );
      }

      double painotettuSumma = 0;
      double tuntienMaara = 0;

      for (final item in rawHinnat) {
        if (item is! Map) continue;

        final hintarivi = Map<String, dynamic>.from(item);

        final hintaArvo =
            hintarivi['hinta'] ??
            hintarivi['price'];

        final hinta = hintaArvo is num
            ? hintaArvo.toDouble()
            : double.tryParse(hintaArvo?.toString() ?? '');

        if (hinta == null) continue;

        final alkaaArvo = hintarivi['alkaa'];
        final paattyyArvo = hintarivi['paattyy'];

        if (alkaaArvo == null || paattyyArvo == null) {
          continue;
        }

        final alkaa = DateTime.tryParse(
          alkaaArvo.toString(),
        );

        final paattyy = DateTime.tryParse(
          paattyyArvo.toString(),
        );

        if (alkaa == null || paattyy == null) continue;

        final kesto =
            paattyy.difference(alkaa).inMinutes / 60.0;

        if (kesto <= 0) continue;

        painotettuSumma += hinta * kesto;
        tuntienMaara += kesto;
      }

      if (tuntienMaara <= 0) {
        throw const FormatException(
          'Päivän hintatiedoista ei voitu laskea keskihintaa.',
        );
      }

      final tulos = HistoriallinenPaivahinta(
        paivamaara: DateTime(
          paiva.year,
          paiva.month,
          paiva.day,
        ),
        keskihintaSntKwh:
            painotettuSumma / tuntienMaara,
        tuntienMaara: tuntienMaara,
      );

      _valimuisti[avain] = _HistoriallinenValimuisti(
        hinta: tulos,
        haettu: DateTime.now(),
      );

      return tulos;
    } on FormatException catch (e) {
      throw HistoriallinenHintaVirhe(
        'Päivän $avain hintatietojen lukeminen epäonnistui: '
        '${e.message}',
      );
    }
  }

  /// Hakee yhden kuukauden päiväkohtaiset tuntihintojen keskiarvot.
  Future<List<HistoriallinenPaivahinta>> haeKuukausi({
    required int vuosi,
    required int kuukausi,
    bool ohitaValimuisti = false,
  }) async {
    if (kuukausi < 1 || kuukausi > 12) {
      throw const HistoriallinenHintaVirhe(
        'Virheellinen kuukausi.',
      );
    }

    final paivia = DateTime(vuosi, kuukausi + 1, 0).day;

    return haeAjanjakso(
      alku: DateTime(vuosi, kuukausi, 1),
      loppu: DateTime(vuosi, kuukausi, paivia),
      ohitaValimuisti: ohitaValimuisti,
    );
  }

  /// Laskee kuukauden toteutuneen keskihinnan.
  Future<double> haeKuukaudenKeskihinta({
    required int vuosi,
    required int kuukausi,
  }) async {
    final hinnat = await haeKuukausi(
      vuosi: vuosi,
      kuukausi: kuukausi,
    );

    return _laskeKeskiarvo(hinnat);
  }

  /// Hakee valitun ajanjakson päiväkohtaiset tuntihintojen keskiarvot.
  ///
  /// Päivän hinnat lasketaan kaikkien toteutuneiden tunti- tai
  /// varttijaksojen perusteella.
  ///
  /// Haku tehdään enintään kuusi päivää kerrallaan rinnakkain.
  Future<List<HistoriallinenPaivahinta>> haeAjanjakso({
    required DateTime alku,
    required DateTime loppu,
    bool ohitaValimuisti = false,
  }) async {
    if (loppu.isBefore(alku)) {
      throw const HistoriallinenHintaVirhe(
        'Ajanjakson loppu on ennen alkua.',
      );
    }

    final paivat = <DateTime>[];

    var nykyinen = DateTime(
      alku.year,
      alku.month,
      alku.day,
    );

    final viimeinen = DateTime(
      loppu.year,
      loppu.month,
      loppu.day,
    );

    while (!nykyinen.isAfter(viimeinen)) {
      paivat.add(nykyinen);
      nykyinen = nykyinen.add(
        const Duration(days: 1),
      );
    }

    final kaikki = <HistoriallinenPaivahinta>[];

    for (var i = 0; i < paivat.length; i += _samanaikaisetHaut) {
      final loppuIndeksi =
          (i + _samanaikaisetHaut < paivat.length)
              ? i + _samanaikaisetHaut
              : paivat.length;

      final erä = paivat.sublist(i, loppuIndeksi);

      final tulokset = await Future.wait(
        erä.map(
          (paiva) => _haePaiva(
            paiva,
            ohitaValimuisti: ohitaValimuisti,
          ),
        ),
      );

      kaikki.addAll(tulokset);
    }

    kaikki.sort(
      (a, b) => a.paivamaara.compareTo(b.paivamaara),
    );

    if (kaikki.isEmpty) {
      throw const HistoriallinenHintaVirhe(
        'Valitulta ajanjaksolta ei löytynyt hintatietoja.',
      );
    }

    return kaikki;
  }

  /// Laskee tuntimäärällä painotetun keskihinnan.
  double _laskeKeskiarvo(
    List<HistoriallinenPaivahinta> hinnat,
  ) {
    if (hinnat.isEmpty) {
      throw const HistoriallinenHintaVirhe(
        'Keskihintaa ei voida laskea ilman hintatietoja.',
      );
    }

    double painotettuSumma = 0;
    double tuntienMaara = 0;

    for (final paiva in hinnat) {
      painotettuSumma +=
          paiva.keskihintaSntKwh * paiva.tuntienMaara;

      tuntienMaara += paiva.tuntienMaara;
    }

    if (tuntienMaara <= 0) {
      throw const HistoriallinenHintaVirhe(
        'Hintojen tuntimäärä ei ole kelvollinen.',
      );
    }

    return painotettuSumma / tuntienMaara;
  }

  Future<http.Response> _haeVastaus(Uri uri) async {
    try {
      final response = await _client.get(
        uri,
        headers: {
          'Accept': 'application/json',
        },
      ).timeout(
        const Duration(seconds: 20),
      );

      if (response.statusCode != 200) {
        throw HistoriallinenHintaVirhe(
          'Hintapalvelu palautti virheen '
          '(${response.statusCode}).',
        );
      }

      return response;
    } on HistoriallinenHintaVirhe {
      rethrow;
    } catch (e) {
      throw HistoriallinenHintaVirhe(
        'Historiallisten hintojen hakeminen epäonnistui. '
        'Tarkista internetyhteys. ($e)',
      );
    }
  }

  /// Tyhjentää historiatietojen välimuistin.
  void tyhjennaValimuisti() {
    _valimuisti.clear();
  }

  void dispose() {
    _client.close();
  }
}

class _HistoriallinenValimuisti {
  final HistoriallinenPaivahinta hinta;
  final DateTime haettu;

  const _HistoriallinenValimuisti({
    required this.hinta,
    required this.haettu,
  });
}
