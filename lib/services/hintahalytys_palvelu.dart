
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'porssisahko_palvelu.dart';

/// Hintojen ilmoitusasetukset.
class HintahalytysAsetukset {
  final bool alleKaytossa;
  final double alleRaja;
  final bool yliKaytossa;
  final double yliRaja;

  // Huomisen hintahälytykset käyttävät samoja hintarajoja.
  final bool huominenHalpaKaytossa;
  final bool huominenKallisKaytossa;

  const HintahalytysAsetukset({
    this.alleKaytossa = false,
    this.alleRaja = 5.0,
    this.yliKaytossa = false,
    this.yliRaja = 15.0,
    this.huominenHalpaKaytossa = false,
    this.huominenKallisKaytossa = false,
  });

  HintahalytysAsetukset copyWith({
    bool? alleKaytossa,
    double? alleRaja,
    bool? yliKaytossa,
    double? yliRaja,
    bool? huominenHalpaKaytossa,
    bool? huominenKallisKaytossa,
  }) {
    return HintahalytysAsetukset(
      alleKaytossa: alleKaytossa ?? this.alleKaytossa,
      alleRaja: alleRaja ?? this.alleRaja,
      yliKaytossa: yliKaytossa ?? this.yliKaytossa,
      yliRaja: yliRaja ?? this.yliRaja,
      huominenHalpaKaytossa:
          huominenHalpaKaytossa ?? this.huominenHalpaKaytossa,
      huominenKallisKaytossa:
          huominenKallisKaytossa ?? this.huominenKallisKaytossa,
    );
  }
}

/// Hallitsee sähkön hinnan ilmoituksia ja niiden asetuksia.
class HintahalytysPalvelu {
  static const String _alleKaytossaAvain =
      'hintahalytys_alle_kaytossa_v1';

  static const String _alleRajaAvain =
      'hintahalytys_alle_raja_v1';

  static const String _yliKaytossaAvain =
      'hintahalytys_yli_kaytossa_v1';

  static const String _yliRajaAvain =
      'hintahalytys_yli_raja_v1';

  static const String _huominenHalpaAvain =
      'hintahalytys_huominen_halpa_v1';

  static const String _huominenKallisAvain =
      'hintahalytys_huominen_kallis_v1';

  static const String _alleIlmoitusValmisAvain =
      'hintahalytys_alle_ilmoitus_valmis_v2';

  static const String _yliIlmoitusValmisAvain =
      'hintahalytys_yli_ilmoitus_valmis_v2';

  static const String _huominenHalpaIlmoitettuAvain =
      'hintahalytys_huominen_halpa_ilmoitettu_v1';

  static const String _huominenKallisIlmoitettuAvain =
      'hintahalytys_huominen_kallis_ilmoitettu_v1';

  final FlutterLocalNotificationsPlugin _ilmoitukset =
      FlutterLocalNotificationsPlugin();

  bool _alustettu = false;

  /// Alustaa Android-ilmoitukset.
  Future<void> alusta({
    bool pyydaIlmoituslupaa = true,
  }) async {
    if (_alustettu) return;

    const androidAsetukset = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const asetukset = InitializationSettings(
      android: androidAsetukset,
    );

    await _ilmoitukset.initialize(asetukset);

    if (pyydaIlmoituslupaa) {
      final android = _ilmoitukset
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      await android?.requestNotificationsPermission();
    }

    _alustettu = true;
  }

  /// Lukee tallennetut hälytysasetukset.
  Future<HintahalytysAsetukset> haeAsetukset() async {
    final prefs = await SharedPreferences.getInstance();

    return HintahalytysAsetukset(
      alleKaytossa: prefs.getBool(_alleKaytossaAvain) ?? false,
      alleRaja: prefs.getDouble(_alleRajaAvain) ?? 5.0,
      yliKaytossa: prefs.getBool(_yliKaytossaAvain) ?? false,
      yliRaja: prefs.getDouble(_yliRajaAvain) ?? 15.0,
      huominenHalpaKaytossa:
          prefs.getBool(_huominenHalpaAvain) ?? false,
      huominenKallisKaytossa:
          prefs.getBool(_huominenKallisAvain) ?? false,
    );
  }

  /// Tallentaa hälytysasetukset.
  Future<void> tallennaAsetukset(
    HintahalytysAsetukset asetukset,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(
      _alleKaytossaAvain,
      asetukset.alleKaytossa,
    );

    await prefs.setDouble(
      _alleRajaAvain,
      asetukset.alleRaja,
    );

    await prefs.setBool(
      _yliKaytossaAvain,
      asetukset.yliKaytossa,
    );

    await prefs.setDouble(
      _yliRajaAvain,
      asetukset.yliRaja,
    );

    await prefs.setBool(
      _huominenHalpaAvain,
      asetukset.huominenHalpaKaytossa,
    );

    await prefs.setBool(
      _huominenKallisAvain,
      asetukset.huominenKallisKaytossa,
    );
  }

  /// Tarkistaa nykyisen hintajakson ja ilmoittaa vain rajan ylityksestä.
  ///
  /// Halvan hinnan ilmoitus lähetetään, kun hinta laskee rajan alle.
  /// Uusi ilmoitus sallitaan vasta hinnan palattua rajalle tai sen yli.
  ///
  /// Kalliin hinnan ilmoitus lähetetään, kun hinta nousee rajan yli.
  /// Uusi ilmoitus sallitaan vasta hinnan palattua rajalle tai sen alle.
  ///
  /// Ilmoituksen tila tallennetaan, joten esto toimii myös taustalla.
  Future<void> tarkistaHinta(
    List<PorssisahkoHinta> hinnat, {
    bool pyydaIlmoituslupaa = true,
  }) async {
    if (!_alustettu) {
      await alusta(
        pyydaIlmoituslupaa: pyydaIlmoituslupaa,
      );
    }

    if (hinnat.isEmpty) return;

    final asetukset = await haeAsetukset();

    if (!asetukset.alleKaytossa &&
        !asetukset.yliKaytossa) {
      return;
    }

    final nyt = DateTime.now();

    PorssisahkoHinta? nykyinen;

    for (final hinta in hinnat) {
      if (!nyt.isBefore(hinta.alkaa) &&
          nyt.isBefore(hinta.paattyy)) {
        nykyinen = hinta;
        break;
      }
    }

    if (nykyinen == null) return;

    final prefs = await SharedPreferences.getInstance();
    final hinta = nykyinen.hintaSntKwh;

    // HALPA HINTA: ilmoitus vain kerran alituksen aikana.
    if (asetukset.alleKaytossa) {
      final ilmoitusValmis =
          prefs.getBool(_alleIlmoitusValmisAvain) ?? true;

      if (hinta < asetukset.alleRaja) {
        if (ilmoitusValmis) {
          await _naytaIlmoitus(
            id: 1001,
            otsikko: 'Sähkö on nyt edullista!',
            viesti:
                'Sähkön hinta on ${_muotoileHinta(hinta)} c/kWh. '
                'Asettamasi raja on '
                '${_muotoileHinta(asetukset.alleRaja)} c/kWh.',
          );

          await prefs.setBool(
            _alleIlmoitusValmisAvain,
            false,
          );
        }
      } else if (!ilmoitusValmis) {
        await prefs.setBool(
          _alleIlmoitusValmisAvain,
          true,
        );
      }
    }

    // KALLIS HINTA: ilmoitus vain kerran ylityksen aikana.
    if (asetukset.yliKaytossa) {
      final ilmoitusValmis =
          prefs.getBool(_yliIlmoitusValmisAvain) ?? true;

      if (hinta > asetukset.yliRaja) {
        if (ilmoitusValmis) {
          await _naytaIlmoitus(
            id: 1002,
            otsikko: 'Sähkö on nyt kallista!',
            viesti:
                'Sähkön hinta on ${_muotoileHinta(hinta)} c/kWh. '
                'Asettamasi raja on '
                '${_muotoileHinta(asetukset.yliRaja)} c/kWh.',
          );

          await prefs.setBool(
            _yliIlmoitusValmisAvain,
            false,
          );
        }
      } else if (!ilmoitusValmis) {
        await prefs.setBool(
          _yliIlmoitusValmisAvain,
          true,
        );
      }
    }
  }

  /// Tarkistaa huomisen julkaistut hinnat.
  ///
  /// Halpahälytys ilmoittaa, jos huomisen halvin hinta alittaa
  /// käyttäjän asettaman halvan hinnan rajan.
  ///
  /// Kallishälytys ilmoittaa, jos huomisen kallein hinta ylittää
  /// käyttäjän asettaman kalliin hinnan rajan.
  ///
  /// Kummastakin ilmoitetaan vain kerran kyseisenä päivänä.
  Future<void> tarkistaHuomisenHinnat(
    PorssisahkoPaiva? huominen, {
    bool pyydaIlmoituslupaa = true,
  }) async {
    if (!_alustettu) {
      await alusta(
        pyydaIlmoituslupaa: pyydaIlmoituslupaa,
      );
    }

    if (huominen == null || huominen.hinnat.isEmpty) {
      return;
    }

    final asetukset = await haeAsetukset();

    if (!asetukset.huominenHalpaKaytossa &&
        !asetukset.huominenKallisKaytossa) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final paivamaara = huominen.paivamaara;

    // HUOMISEN HALVIN HINTA.
    if (asetukset.huominenHalpaKaytossa) {
      final ilmoitettuPaiva =
          prefs.getString(_huominenHalpaIlmoitettuAvain);

      final halvin = huominen.halvin;

      if (halvin != null &&
          halvin.hintaSntKwh < asetukset.alleRaja &&
          ilmoitettuPaiva != paivamaara) {
        await _naytaIlmoitus(
          id: 1003,
          otsikko: 'Huomenna sähkö on edullista!',
          viesti:
              'Huomisen halvin hinta on '
              '${_muotoileHinta(halvin.hintaSntKwh)} c/kWh '
              'klo ${_muotoileAika(halvin.alkaa)}. '
              'Halvan hinnan rajasi on '
              '${_muotoileHinta(asetukset.alleRaja)} c/kWh.',
        );

        await prefs.setString(
          _huominenHalpaIlmoitettuAvain,
          paivamaara,
        );
      }
    }

    // HUOMISEN KALLEIN HINTA.
    if (asetukset.huominenKallisKaytossa) {
      final ilmoitettuPaiva =
          prefs.getString(_huominenKallisIlmoitettuAvain);

      final kallein = huominen.kallein;

      if (kallein != null &&
          kallein.hintaSntKwh > asetukset.yliRaja &&
          ilmoitettuPaiva != paivamaara) {
        await _naytaIlmoitus(
          id: 1004,
          otsikko: 'Huomenna sähkö on kallista!',
          viesti:
              'Huomisen kallein hinta on '
              '${_muotoileHinta(kallein.hintaSntKwh)} c/kWh '
              'klo ${_muotoileAika(kallein.alkaa)}. '
              'Kalliin hinnan rajasi on '
              '${_muotoileHinta(asetukset.yliRaja)} c/kWh.',
        );

        await prefs.setString(
          _huominenKallisIlmoitettuAvain,
          paivamaara,
        );
      }
    }
  }

  Future<void> _naytaIlmoitus({
    required int id,
    required String otsikko,
    required String viesti,
  }) async {
    const androidTiedot = AndroidNotificationDetails(
      'sahkohinta_halytykset',
      'Sähkön hintahälytykset',
      channelDescription:
          'Ilmoitukset sähkön hinnan alittamisesta ja ylittämisestä.',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const tiedot = NotificationDetails(
      android: androidTiedot,
    );

    await _ilmoitukset.show(
      id,
      otsikko,
      viesti,
      tiedot,
    );
  }

  String _muotoileHinta(double arvo) {
    return arvo.toStringAsFixed(2).replaceAll('.', ',');
  }

  String _muotoileAika(DateTime aika) {
    final paikallinen = aika.toLocal();

    return '${paikallinen.hour.toString().padLeft(2, '0')}:'
        '${paikallinen.minute.toString().padLeft(2, '0')}';
  }
}
