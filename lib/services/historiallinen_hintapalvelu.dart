
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Yhden päivän toteutunut pörssisähkön keskihinta.
class HistoriallinenPaivahinta {
  final DateTime paivamaara;
  final double keskihintaSntKwh;

  const HistoriallinenPaivahinta({
    required this.paivamaara,
    required this.keskihintaSntKwh,
  });
}

/// Historiallisen hintapalvelun virhe.
class HistoriallinenHintaVirhe implements Exception {
  final String viesti;

  const HistoriallinenHintaVirhe(this.viesti);

  @override
  String toString() => viesti;
}

/// Historiallisten hintojen hakeminen ja keskiarvojen laskeminen.
class HistoriallinenHintaPalvelu {
  static const String _baseUrl =
      'https://porssisahkovahti.fi/api/v1/keskihinnat.json';

  static const Duration _valimuistinKesto =
      Duration(hours: 1);

  final http.Client _client;

  HistoriallinenHintaPalvelu({http.Client? client})
      : _client = client ?? http.Client();

  static final Map<String, _HistoriallinenValimuisti> _valimuisti =
      {};

  /// Hakee yhden kuukauden päiväkohtaiset toteutuneet keskihinnat.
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

    final avain =
        '$vuosi-${kuukausi.toString().padLeft(2, '0')}';

    if (!ohitaValimuisti) {
      final merkinta = _valimuisti[avain];

      if (merkinta != null &&
          DateTime.now().difference(merkinta.haettu) <
              _valimuistinKesto) {
        return merkinta.hinnat;
      }
    }

    final uri = Uri.parse(_baseUrl).replace(
      queryParameters: {
        'kuukausi': avain,
      },
    );

    final response = await _haeVastaus(uri);

    try {
      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      final hinnat = _kasitteleVastaus(
        decoded,
        vuosi: vuosi,
        kuukausi: kuukausi,
      );

      if (hinnat.isEmpty) {
        throw const FormatException(
          'Palvelusta ei löytynyt hintatietoja.',
        );
      }

      _valimuistin[avain] = _HistoriallinenValimuisti(
        hinnat: hinnat,
        haettu: DateTime.now(),
      );

      return hinnat;
    } on FormatException catch (e) {
      throw HistoriallinenHintaVirhe(
        'Historiallisten hintojen lukeminen epäonnistui: '
        '${e.message}',
      );
    }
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

  /// Hakee useamman kuukauden toteutuneet hinnat.
  ///
  /// Palauttaa kaikki päiväkohtaiset hinnat aikajärjestyksessä.
  Future<List<HistoriallinenPaivahinta>> haeAjanjakso({
    required DateTime alku,
    required DateTime loppu,
  }) async {
    if (loppu.isBefore(alku)) {
      throw const HistoriallinenHintaVirhe(
        'Ajanjakson loppu on ennen alkua.',
      );
    }

    final kaikki = <HistoriallinenPaivahinta>[];

    var vuosi = alku.year;
    var kuukausi = alku.month;

    while (vuosi < loppu.year ||
        (vuosi == loppu.year && kuukausi <= loppu.month)) {
      final kuukaudenHinnat = await haeKuukausi(
        vuosi: vuosi,
        kuukausi: kuukausi,
      );

      for (final hinta in kuukaudenHinnat) {
        final paiva = hinta.paivamaara;

        final kuuluuAjanjaksoon =
            !paiva.isBefore(
              DateTime(alku.year, alku.month, alku.day),
            ) &&
            !paiva.isAfter(
              DateTime(loppu.year, loppu.month, loppu.day),
            );

        if (kuuluuAjanjaksoon) {
          kaikki.add(hinta);
        }
      }

      kuukausi++;

      if (kuukausi > 12) {
        kuukausi = 1;
        vuosi++;
      }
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

  /// Laskee päiväkohtaisten keskihintojen keskiarvon.
  double _laskeKeskiarvo(
    List<HistoriallinenPaivahinta> hinnat,
  ) {
    if (hinnat.isEmpty) {
      throw const HistoriallinenHintaVirhe(
        'Keskihintaa ei voida laskea ilman hintatietoja.',
      );
    }

    final summa = hinnat.fold<double>(
      0,
      (summa, hinta) => summa + hinta.keskihintaSntKwh,
    );

    return summa / hinnat.length;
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

  /// Lukee API:n vastauksen.
  ///
  /// API voi palauttaa joko yksittäisen päivän olion,
  /// listan päiväolioita tai listan sisältävän kääreolion.
  List<HistoriallinenPaivahinta> _kasitteleVastaus(
    dynamic decoded, {
    required int vuosi,
    required int kuukausi,
  }) {
    dynamic rawList;

    if (decoded is List) {
      rawList = decoded;
    } else if (decoded is Map) {
      final json = Map<String, dynamic>.from(decoded);

      // Yksittäisen päivän vastaus.
      if (json.containsKey('paiva') &&
          json.containsKey('keskihinta')) {
        rawList = [json];
      } else {
        // Mahdollinen lista sisältävä vastaus.
        rawList = json['data'] ??
            json['paivat'] ??
            json['tulokset'] ??
            json['hinnat'];
      }
    }

    if (rawList is! List) {
      throw const FormatException(
        'Palvelimen vastauksesta ei löytynyt päiväkohtaista listaa.',
      );
    }

    final tulos = <HistoriallinenPaivahinta>[];

    for (final item in rawList) {
      if (item is! Map) {
        continue;
      }

      final json = Map<String, dynamic>.from(item);

      // Varmistetaan, että käytetään Suomen hinta-aluetta.
      final alue = json['alue']?.toString();

      if (alue != null && alue != 'FI') {
        continue;
      }

      final paivamaaraArvo =
          json['paiva'] ??
          json['paivamaara'] ??
          json['date'] ??
          json['pvm'];

      final hintaArvo =
          json['keskihinta'] ??
          json['hinta'] ??
          json['average'] ??
          json['price'];

      if (paivamaaraArvo == null || hintaArvo == null) {
        continue;
      }

      final hinta = hintaArvo is num
          ? hintaArvo.toDouble()
          : double.tryParse(hintaArvo.toString());

      if (hinta == null) {
        continue;
      }

      final paivamaara = _luePaivamaara(
        paivamaaraArvo.toString(),
      );

      if (paivamaara == null ||
          paivamaara.year != vuosi ||
          paivamaara.month != kuukausi) {
        continue;
      }

      tulos.add(
        HistoriallinenPaivahinta(
          paivamaara: paivamaara,
          keskihintaSntKwh: hinta,
        ),
      );
    }

    return tulos;
  }

  DateTime? _luePaivamaara(String arvo) {
    try {
      final parsed = DateTime.parse(arvo);

      return DateTime(
        parsed.year,
        parsed.month,
        parsed.day,
      );
    } catch (_) {
      return null;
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
  final List<HistoriallinenPaivahinta> hinnat;
  final DateTime haettu;

  const _HistoriallinenValimuisti({
    required this.hinnat,
    required this.haettu,
  });
}
