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
  final double tunnitPaivassa;
  final double hintaSntPerKwh;

  const TallennettuLaite({
    required this.id,
    required this.nimi,
    required this.tehoW,
    required this.tunnitPaivassa,
    required this.hintaSntPerKwh,
  });

  TallennettuLaite copyWith({
    String? id,
    String? nimi,
    double? tehoW,
    double? tunnitPaivassa,
    double? hintaSntPerKwh,
  }) {
    return TallennettuLaite(
      id: id ?? this.id,
      nimi: nimi ?? this.nimi,
      tehoW: tehoW ?? this.tehoW,
      tunnitPaivassa: tunnitPaivassa ?? this.tunnitPaivassa,
      hintaSntPerKwh: hintaSntPerKwh ?? this.hintaSntPerKwh,
    );
  }

  double kulutusKwh(int kerroin) => (tehoW / 1000.0) * tunnitPaivassa * kerroin;

  double kustannusEuroa(int kerroin) =>
      kulutusKwh(kerroin) * (hintaSntPerKwh / 100.0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'nimi': nimi,
        'tehoW': tehoW,
        'tunnitPaivassa': tunnitPaivassa,
        'hintaSntPerKwh': hintaSntPerKwh,
      };

  factory TallennettuLaite.fromJson(Map<String, dynamic> json) =>
      TallennettuLaite(
        id: json['id'] as String,
        nimi: json['nimi'] as String,
        tehoW: (json['tehoW'] as num).toDouble(),
        tunnitPaivassa: (json['tunnitPaivassa'] as num).toDouble(),
        hintaSntPerKwh: (json['hintaSntPerKwh'] as num).toDouble(),
      );
}
