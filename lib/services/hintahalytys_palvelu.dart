
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'porssisahko_palvelu.dart';

/// Hintojen ilmoitusasetukset.
class HintahalytysAsetukset {
  final bool alleKaytossa;
  final double alleRaja;
  final bool yliKaytossa;
  final double yliRaja;

  const HintahalytysAsetukset({
    this.alleKaytossa = false,
    this.alleRaja = 5.0,
    this.yliKaytossa = false,
    this.yliRaja = 15.0,
  });

  HintahalytysAsetukset copyWith({
    bool? alleKaytossa,
    double? alleRaja,
    bool? yliKaytossa,
    double? yliRaja,
  }) {
    return HintahalytysAsetukset(
      alleKaytossa: alleKaytossa ?? this.alleKaytossa,
      alleRaja: alleRaja ?? this.alleRaja,
      yliKaytossa: yliKaytossa ?? this.yliKaytossa,
      yliRaja: yliRaja ?? this.yliRaja,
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

  static const String _viimeisinAlleAvain =
      'hintahalytys_viimeisin_alle_v1';

  static const String _viimeisinYliAvain =
      'hintahalytys_viimeisin_yli_v1';

  final FlutterLocalNotificationsPlugin _ilmoitukset =
      FlutterLocalNotificationsPlugin();

  bool _alustettu = false;

  /// Alustaa Android-ilmoitukset.
  ///
  /// Käyttöliittymästä alustettaessa pyydetään ilmoituslupa.
  /// Taustatehtävässä lupa voidaan jättää pyytämättä.
  Future<void> alusta({
    bool pyydäIlmoituslupaa = true,
  }) async {
    if (_alustettu) return;

    const androidAsetukset = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const asetukset = InitializationSettings(
      android: androidAsetukset,
    );

    await _ilmoitukset.initialize(asetukset);

    if (pyydäIlmoituslupaa) {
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
  }

  /// Tarkistaa tämänhetkisen hintajakson ja lähettää tarvittaessa ilmoituksen.
  ///
  /// Sama hintajakso aiheuttaa kummallekin hälytykselle
  /// korkeintaan yhden ilmoituksen.
  ///
  /// Taustatehtävässä ilmoituslupaa ei pyydetä uudelleen.
  Future<void> tarkistaHinta(
    List<PorssisahkoHinta> hinnat, {
    bool pyydäIlmoituslupaa = true,
  }) async {
    if (!_alustettu) {
      await alusta(
        pyydäIlmoituslupaa: pyydäIlmoituslupaa,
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

    final jaksoAvain = nykyinen.alkaa.toIso8601String();
    final hinta = nykyinen.hintaSntKwh;

    if (asetukset.alleKaytossa &&
        hinta < asetukset.alleRaja) {
      final viimeisin = prefs.getString(_viimeisinAlleAvain);

      if (viimeisin != jaksoAvain) {
        await _naytaIlmoitus(
          id: 1001,
          otsikko: 'Sähkö on nyt edullista!',
          viesti:
              'Sähkön hinta on ${_muotoileHinta(hinta)} c/kWh. '
              'Asettamasi raja on ${_muotoileHinta(asetukset.alleRaja)} c/kWh.',
        );

        await prefs.setString(
          _viimeisinAlleAvain,
          jaksoAvain,
        );
      }
    }

    if (asetukset.yliKaytossa &&
        hinta > asetukset.yliRaja) {
      final viimeisin = prefs.getString(_viimeisinYliAvain);

      if (viimeisin != jaksoAvain) {
        await _naytaIlmoitus(
          id: 1002,
          otsikko: 'Sähkö on nyt kallista!',
          viesti:
              'Sähkön hinta on ${_muotoileHinta(hinta)} c/kWh. '
              'Asettamasi raja on ${_muotoileHinta(asetukset.yliRaja)} c/kWh.',
        );

        await prefs.setString(
          _viimeisinYliAvain,
          jaksoAvain,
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
}
