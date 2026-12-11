
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Yksittäisen 15 minuutin sähkön hintajakson tiedot.
class PorssisahkoHinta {
  final DateTime alkaa;
  final DateTime paattyy;

  /// Hinta sentteinä/kWh, sisältää arvonlisäveron.
  final double hintaSntKwh;

  const PorssisahkoHinta({
    required this.alkaa,
    required this.paattyy,
    required this.hintaSntKwh,
  });

  factory PorssisahkoHinta.fromJson(Map<String, dynamic> json) {
    final alkaa = DateTime.parse(json['start'] as String);
    final paattyy = DateTime.parse(json['end'] as String);
    final hintaEuroKwh = (json['price_vat'] as num).toDouble();

    return PorssisahkoHinta(
      alkaa: alkaa,
      paattyy: paattyy,
      hintaSntKwh: hintaEuroKwh * 100,
    );
  }
}

/// Yhden päivän pörssisähkön hintatiedot.
class PorssisahkoPaiva {
  final String paivamaara;
  final double keskihintaSntKwh;
  final List<PorssisahkoHinta> hinnat;
  final String lahdeUrl;

  const PorssisahkoPaiva({
    required this.paivamaara,
    required this.keskihintaSntKwh,
    required this.hinnat,
    required this.lahdeUrl,
  });

  PorssisahkoHinta? get halvin {
    if (hinnat.isEmpty) return null;

    return hinnat.reduce(
      (a, b) => a.hintaSntKwh <= b.hintaSntKwh ? a : b,
    );
  }

  PorssisahkoHinta? get kallein {
    if (hinnat.isEmpty) return null;

    return hinnat.reduce(
      (a, b) => a.hintaSntKwh >= b.hintaSntKwh ? a : b,
    );
  }

  factory PorssisahkoPaiva.fromJson(Map<String, dynamic> json) {
    final rawIntervals = json['intervals'];

    if (rawIntervals is! List || rawIntervals.isEmpty) {
      throw const FormatException(
        'Hintatietoja ei löytynyt vastauksesta.',
      );
    }

    final hinnat = rawIntervals.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Virheellinen hintajakson tietomuoto.',
        );
      }

      return PorssisahkoHinta.fromJson(item);
    }).toList();

    final average = json['average'];

    double keskihinta;

    if (average is Map<String, dynamic> &&
        average['price_vat'] is num) {
      keskihinta =
          (average['price_vat'] as num).toDouble() * 100;
    } else {
      keskihinta = hinnat.fold<double>(
            0,
            (summa, hinta) => summa + hinta.hintaSntKwh,
          ) /
          hinnat.length;
    }

    return PorssisahkoPaiva(
      paivamaara: json['date'] as String,
      keskihintaSntKwh: keskihinta,
      hinnat: hinnat,
      lahdeUrl: json['page'] as String? ??
          'https://spotwatts.com/fi/fi',
    );
  }
}

/// Hintatietojen hakemisessa syntyvä virhe.
class PorssisahkoVirhe implements Exception {
  final String viesti;

  const PorssisahkoVirhe(this.viesti);

  @override
  String toString() => viesti;
}

/// Hakee Suomen pörssisähkön hinnat Spotwatts-rajapinnasta.
///
/// Ei vaadi API-avainta eikä käyttäjätiliä.
/// Onnistuneet vastaukset välimuistitetaan 15 minuutiksi.
class PorssisahkoPalvelu {
  static const String _baseUrl =
      'https://spotwatts.com/api/v1/fi';

  static const Duration _valimuistinKesto =
      Duration(minutes: 15);

  final http.Client _client;

  PorssisahkoPalvelu({http.Client? client})
      : _client = client ?? http.Client();

  static final Map<String, _ValimuistiMerkinta> _valimuisti = {};

  /// Hakee tämän päivän hinnat.
  Future<PorssisahkoPaiva> haeTamanPaivanHinnat({
    bool ohitaValimuisti = false,
  }) async {
    final paiva = await _haePaivanHinnat(
      'today.json',
      ohitaValimuisti: ohitaValimuisti,
    );

    if (paiva == null) {
      throw const PorssisahkoVirhe(
        'Tämän päivän hintoja ei ole saatavilla.',
      );
    }

    return paiva;
  }

  /// Hakee eilisen hinnat päivämäärän perusteella.
  Future<PorssisahkoPaiva> haeEilisenHinnat({
    bool ohitaValimuisti = false,
  }) async {
    final nyt = DateTime.now();

    final eilen = DateTime(
      nyt.year,
      nyt.month,
      nyt.day - 1,
    );

    final paivamaara =
        '${eilen.year}-'
        '${eilen.month.toString().padLeft(2, '0')}-'
        '${eilen.day.toString().padLeft(2, '0')}';

    final paiva = await _haePaivanHinnat(
      '$paivamaara.json',
      ohitaValimuisti: ohitaValimuisti,
    );

    if (paiva == null) {
      throw const PorssisahkoVirhe(
        'Eilisen hintoja ei ole saatavilla.',
      );
    }

    return paiva;
  }

  /// Hakee huomisen hinnat.
  ///
  /// Palauttaa null, jos huomisen hintoja ei ole vielä julkaistu.
  Future<PorssisahkoPaiva?> haeHuomisenHinnat({
    bool ohitaValimuisti = false,
  }) {
    return _haePaivanHinnat(
      'tomorrow.json',
      ohitaValimuisti: ohitaValimuisti,
    );
  }

  /// Hakee eilisen, tämän päivän ja huomisen julkaistut hinnat.
  ///
  /// Huomisen hinnat voivat puuttua ennen niiden julkaisua.
  /// Palauttaa kaikki löytyneet hintajaksot aikajärjestyksessä.
  Future<List<PorssisahkoHinta>> haeKolmenPaivanHinnat({
    bool ohitaValimuisti = false,
  }) async {
    final nyt = DateTime.now();

    final eilen = DateTime(
      nyt.year,
      nyt.month,
      nyt.day - 1,
    );

    final eilenPaivamaara =
        '${eilen.year}-'
        '${eilen.month.toString().padLeft(2, '0')}-'
        '${eilen.day.toString().padLeft(2, '0')}';

    final kaikkiHinnat = <PorssisahkoHinta>[];

    // Eilinen haetaan päivämäärän perusteella.
    try {
      final eilinenPaiva = await _haePaivanHinnat(
        '$eilenPaivamaara.json',
        ohitaValimuisti: ohitaValimuisti,
      );

      if (eilinenPaiva != null) {
        kaikkiHinnat.addAll(eilinenPaiva.hinnat);
      }
    } catch (e) {
      // Yhden päivän virhe ei estä muiden päivien näyttämistä.
    }

    // Tämän päivän hinnat.
    try {
      final tamanPaivanHinnat = await haeTamanPaivanHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      kaikkiHinnat.addAll(tamanPaivanHinnat.hinnat);
    } catch (e) {
      throw PorssisahkoVirhe(
        'Tämän päivän hintojen hakeminen epäonnistui: $e',
      );
    }

    // Huomisen hinnat lisätään, jos ne on jo julkaistu.
    try {
      final huomisenPaiva = await haeHuomisenHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (huomisenPaiva != null) {
        kaikkiHinnat.addAll(huomisenPaiva.hinnat);
      }
    } catch (e) {
      // Huomisen hinnat eivät ole aina vielä saatavilla.
    }

    kaikkiHinnat.sort(
      (a, b) => a.alkaa.compareTo(b.alkaa),
    );

    return kaikkiHinnat;
  }

  /// Hakee kuluvasta hetkestä seuraavan 24 tunnin hintajaksot.
  ///
  /// Yhdistää tämän päivän ja huomisen julkaistut hinnat.
  /// Jos huomisen hintoja ei ole vielä julkaistu, palauttaa
  /// tämän päivän jäljellä olevat hintajaksot.
  Future<List<PorssisahkoHinta>> haeSeuraavan24hHinnat({
    bool ohitaValimuisti = false,
  }) async {
    final nyt = DateTime.now();
    final loppu = nyt.add(const Duration(hours: 24));

    final tanaan = await haeTamanPaivanHinnat(
      ohitaValimuisti: ohitaValimuisti,
    );

    final kaikkiHinnat = <PorssisahkoHinta>[
      ...tanaan.hinnat,
    ];

    try {
      final huomenna = await haeHuomisenHinnat(
        ohitaValimuisti: ohitaValimuisti,
      );

      if (huomenna != null) {
        kaikkiHinnat.addAll(huomenna.hinnat);
      }
    } on PorssisahkoVirhe {
      // Tämän päivän hinnat voidaan näyttää, vaikka
      // huomisen hintojen hakeminen epäonnistuisi.
    }

    final seuraavatHinnat = kaikkiHinnat.where((hinta) {
      return hinta.paattyy.isAfter(nyt) &&
          hinta.alkaa.isBefore(loppu);
    }).toList();

    seuraavatHinnat.sort(
      (a, b) => a.alkaa.compareTo(b.alkaa),
    );

    return seuraavatHinnat;
  }

  Future<PorssisahkoPaiva?> _haePaivanHinnat(
    String tiedosto, {
    required bool ohitaValimuisti,
  }) async {
    final nyt = DateTime.now();
    final cacheKey =
        '${nyt.year}-${nyt.month}-${nyt.day}-$tiedosto';

    if (!ohitaValimuisti) {
      final cache = _valimuisti[cacheKey];

      if (cache != null &&
          nyt.difference(cache.haettu) < _valimuistinKesto) {
        return cache.paiva;
      }
    }

    final uri = Uri.parse('$_baseUrl/$tiedosto');

    http.Response response;

    try {
      response = await _client.get(uri).timeout(
            const Duration(seconds: 15),
          );
    } catch (e) {
      throw PorssisahkoVirhe(
        'Hintojen hakeminen epäonnistui. '
        'Tarkista internetyhteys. ($e)',
      );
    }

    // Huomisen hinnat eivät ole vielä julkaistut.
    // 404-vastausta ei tallenneta välimuistiin.
    if (response.statusCode == 404 &&
        tiedosto == 'tomorrow.json') {
      return null;
    }

    if (response.statusCode != 200) {
      throw PorssisahkoVirhe(
        'Hintapalvelu palautti virheen '
        '(${response.statusCode}). Yritä myöhemmin uudelleen.',
      );
    }

    try {
      final decoded = jsonDecode(
        utf8.decode(response.bodyBytes),
      );

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Virheellinen palvelimen vastaus.',
        );
      }

      final paiva = PorssisahkoPaiva.fromJson(decoded);

      _valimuisti[cacheKey] = _ValimuistiMerkinta(
        paiva: paiva,
        haettu: nyt,
      );

      return paiva;
    } on FormatException catch (e) {
      throw PorssisahkoVirhe(
        'Hintatietojen lukeminen epäonnistui: ${e.message}',
      );
    } catch (e) {
      throw PorssisahkoVirhe(
        'Hintatietojen käsittely epäonnistui: $e',
      );
    }
  }

  /// Tyhjentää sovelluksen hintavälimuistin.
  void tyhjennaValimuisti() {
    _valimuisti.clear();
  }

  /// Sulkee HTTP-yhteyden.
  void dispose() {
    _client.close();
  }
}

class _ValimuistiMerkinta {
  final PorssisahkoPaiva paiva;
  final DateTime haettu;

  const _ValimuistiMerkinta({
    required this.paiva,
    required this.haettu,
  });
}
