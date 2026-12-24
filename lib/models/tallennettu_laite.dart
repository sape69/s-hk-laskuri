enum Aikavali { paiva, kuukausi, vuosi }

class LaitePreset {
  final String nimi;
  final double tehoW;
  final double tunnitPaivassa;

  const LaitePreset(this.nimi, this.tehoW, this.tunnitPaivassa);
}

class TallennettuLaite {
  final String id;
  final String nimi;
  final double tehoW;

  /// Käyttötunnit yhtenä käyttöpäivänä.
  final double tunnitPaivassa;

  final double hintaSntPerKwh;

  /// Kuinka monena päivänä viikossa laitetta käytetään (1–7).
  final int kayttopaiviaViikossa;

  const TallennettuLaite({
    required this.id,
    required this.nimi,
    required this.tehoW,
    required this.tunnitPaivassa,
    required this.hintaSntPerKwh,
    this.kayttopaiviaViikossa = 7,
  });

  TallennettuLaite copyWith({
    String? id,
    String? nimi,
    double? tehoW,
    double? tunnitPaivassa,
    double? hintaSntPerKwh,
    int? kayttopaiviaViikossa,
  }) {
    return TallennettuLaite(
      id: id ?? this.id,
      nimi: nimi ?? this.nimi,
      tehoW: tehoW ?? this.tehoW,
      tunnitPaivassa: tunnitPaivassa ?? this.tunnitPaivassa,
      hintaSntPerKwh: hintaSntPerKwh ?? this.hintaSntPerKwh,
      kayttopaiviaViikossa:
          kayttopaiviaViikossa ?? this.kayttopaiviaViikossa,
    );
  }

  /// Keskimääräinen kulutus valitulla aikavälillä.
  /// Käyttöpäivät huomioidaan viikon keskiarvon perusteella.
  double kulutusKwh(int kerroin) {
    final paivakerroin = kayttopaiviaViikossa.clamp(1, 7) / 7.0;

    return (tehoW / 1000.0) *
        tunnitPaivassa *
        kerroin *
        paivakerroin;
  }

  /// Laskee laitteen kustannuksen.
  ///
  /// lisatSntKwh sisältää asetuksissa käyttöön otetut
  /// siirto- ja marginaalilisät yhteensä.
  ///
  /// Oletusarvo 0.0 säilyttää vanhojen kutsujen toiminnan.
  double kustannusEuroa(
    int kerroin, {
    double lisatSntKwh = 0.0,
  }) {
    final kokonaishinta =
        hintaSntPerKwh + lisatSntKwh;

    return kulutusKwh(kerroin) * (kokonaishinta / 100.0);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nimi': nimi,
        'tehoW': tehoW,
        'tunnitPaivassa': tunnitPaivassa,
        'hintaSntPerKwh': hintaSntPerKwh,
        'kayttopaiviaViikossa': kayttopaiviaViikossa,
      };

  factory TallennettuLaite.fromJson(Map<String, dynamic> json) =>
      TallennettuLaite(
        id: json['id'] as String,
        nimi: json['nimi'] as String,
        tehoW: (json['tehoW'] as num).toDouble(),
        tunnitPaivassa: (json['tunnitPaivassa'] as num).toDouble(),
        hintaSntPerKwh: (json['hintaSntPerKwh'] as num).toDouble(),
        // Vanhoille laitteille oletetaan käyttö joka päivä.
        kayttopaiviaViikossa:
            (json['kayttopaiviaViikossa'] as num?)?.toInt() ?? 7,
      );
}