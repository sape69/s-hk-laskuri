
import 'package:shared_preferences/shared_preferences.dart';

/// Sähkön kokonaishintaan vaikuttavat käyttäjän asetukset.
class KokonaishintaAsetukset {
  final bool siirtoKaytossa;
  final double siirtoSntKwh;
  final bool marginaaliKaytossa;
  final double marginaaliSntKwh;

  const KokonaishintaAsetukset({
    this.siirtoKaytossa = false,
    this.siirtoSntKwh = 0.0,
    this.marginaaliKaytossa = false,
    this.marginaaliSntKwh = 0.0,
  });

  /// Laskee pörssisähkön verolliseen hintaan lisättävät kulut.
  double lisaaHintaan(double porssihintaSntKwh) {
    var tulos = porssihintaSntKwh;

    if (siirtoKaytossa) {
      tulos += siirtoSntKwh;
    }

    if (marginaaliKaytossa) {
      tulos += marginaaliSntKwh;
    }

    return tulos;
  }

  /// Käytössä olevien lisien yhteismäärä.
  double get lisatYhteensaSntKwh {
    var summa = 0.0;

    if (siirtoKaytossa) {
      summa += siirtoSntKwh;
    }

    if (marginaaliKaytossa) {
      summa += marginaaliSntKwh;
    }

    return summa;
  }

  KokonaishintaAsetukset kopioi({
    bool? siirtoKaytossa,
    double? siirtoSntKwh,
    bool? marginaaliKaytossa,
    double? marginaaliSntKwh,
  }) {
    return KokonaishintaAsetukset(
      siirtoKaytossa:
          siirtoKaytossa ?? this.siirtoKaytossa,
      siirtoSntKwh:
          siirtoSntKwh ?? this.siirtoSntKwh,
      marginaaliKaytossa:
          marginaaliKaytossa ?? this.marginaaliKaytossa,
      marginaaliSntKwh:
          marginaaliSntKwh ?? this.marginaaliSntKwh,
    );
  }
}

/// Tallentaa ja lukee sähkön kokonaishinnan asetukset.
class KokonaishintaAsetuksetPalvelu {
  static const String _siirtoKaytossaAvain =
      'kokonaishinta_siirto_kaytossa';

  static const String _siirtoHintaAvain =
      'kokonaishinta_siirto_snt_kwh';

  static const String _marginaaliKaytossaAvain =
      'kokonaishinta_marginaali_kaytossa';

  static const String _marginaaliHintaAvain =
      'kokonaishinta_marginaali_snt_kwh';

  Future<KokonaishintaAsetukset> haeAsetukset() async {
    final prefs = await SharedPreferences.getInstance();

    return KokonaishintaAsetukset(
      siirtoKaytossa:
          prefs.getBool(_siirtoKaytossaAvain) ?? false,
      siirtoSntKwh:
          prefs.getDouble(_siirtoHintaAvain) ?? 0.0,
      marginaaliKaytossa:
          prefs.getBool(_marginaaliKaytossaAvain) ?? false,
      marginaaliSntKwh:
          prefs.getDouble(_marginaaliHintaAvain) ?? 0.0,
    );
  }

  Future<void> tallennaAsetukset(
    KokonaishintaAsetukset asetukset,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(
      _siirtoKaytossaAvain,
      asetukset.siirtoKaytossa,
    );

    await prefs.setDouble(
      _siirtoHintaAvain,
      asetukset.siirtoSntKwh,
    );

    await prefs.setBool(
      _marginaaliKaytossaAvain,
      asetukset.marginaaliKaytossa,
    );

    await prefs.setDouble(
      _marginaaliHintaAvain,
      asetukset.marginaaliSntKwh,
    );
  }
}
