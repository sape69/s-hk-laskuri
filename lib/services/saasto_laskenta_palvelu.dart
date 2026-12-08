
import '../services/porssisahko_palvelu.dart';

/// Säästölaskennan tulokset.
class SaastoLaskentaTulos {
  /// Laitteen energiankulutus valitulla käyttöajalla.
  final double kulutusKwh;

  /// Kaikkien saatavilla olevien hintajaksojen aikapainotettu keskihinta.
  final double keskihintaSntKwh;

  /// Halvimman yhtenäisen käyttöjakson aikapainotettu keskihinta.
  final double halvinHintaSntKwh;

  /// Kustannus keskimääräisellä hinnalla.
  final double keskimaarainenKustannusEuroa;

  /// Kustannus halvimmalla yhtenäisellä käyttöjaksolla.
  final double halvinKustannusEuroa;

  /// Positiivinen arvo tarkoittaa säästöä.
  /// Negatiivinen arvo tarkoittaa lisäkustannusta.
  final double saastoEuroa;

  /// Säästö tai lisäkustannus prosentteina.
  final double saastoProsenttia;

  /// Halvimman käyttöjakson aloitusaika.
  final DateTime halvinAlkaa;

  /// Halvimman käyttöjakson päättymisaika.
  final DateTime halvinPaattyy;

  const SaastoLaskentaTulos({
    required this.kulutusKwh,
    required this.keskihintaSntKwh,
    required this.halvinHintaSntKwh,
    required this.keskimaarainenKustannusEuroa,
    required this.halvinKustannusEuroa,
    required this.saastoEuroa,
    required this.saastoProsenttia,
    required this.halvinAlkaa,
    required this.halvinPaattyy,
  });
}

/// Laskee, kuinka paljon sähkölaitteen käyttöajan siirtäminen
/// halvimpaan mahdolliseen ajankohtaan voi säästää.
class SaastoLaskentaPalvelu {
  SaastoLaskentaPalvelu._();

  /// Laskee säästön seuraavan 24 tunnin hintojen perusteella.
  ///
  /// Vertailuhintana käytetään kaikkien saatavilla olevien
  /// hintajaksojen aikapainotettua keskihintaa.
  ///
  /// Halvin käyttöjakso etsitaan yhtenäisistä hintajaksoista.
  /// Jos hintatiedoissa on aukko, laskenta ei ylitä sitä.
  ///
  /// Palauttaa null, jos hintatietoja tai kelvollista
  /// käyttöjaksoa ei ole saatavilla.
  static SaastoLaskentaTulos? laske({
    required List<PorssisahkoHinta> hinnat,
    required double tehoW,
    required double tunnit,
  }) {
    if (hinnat.isEmpty ||
        tehoW <= 0 ||
        tunnit <= 0 ||
        !tehoW.isFinite ||
        !tunnit.isFinite) {
      return null;
    }

    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    // Lasketaan kaikkien hintajaksojen aikapainotettu keskihinta.
    double painotettuHintasumma = 0;
    double kokonaisMinuutit = 0;

    for (final hinta in jarjestetyt) {
      final minuutit =
          hinta.paattyy.difference(hinta.alkaa).inMilliseconds /
              60000.0;

      if (minuutit <= 0 || !minuutit.isFinite) {
        continue;
      }

      painotettuHintasumma += hinta.hintaSntKwh * minuutit;
      kokonaisMinuutit += minuutit;
    }

    if (kokonaisMinuutit <= 0) return null;

    final keskihinta =
        painotettuHintasumma / kokonaisMinuutit;

    final kulutusKwh = (tehoW / 1000.0) * tunnit;

    final keskimaarainenKustannus =
        kulutusKwh * keskihinta / 100.0;

    final tarvittavatMinuutit = tunnit * 60.0;

    double? parasHinta;
    DateTime? parasAlkaa;
    DateTime? parasPaattyy;

    // Kokeillaan jokaista hintajaksoa mahdollisena aloitusaikana.
    for (int alkuindeksi = 0;
        alkuindeksi < jarjestetyt.length;
        alkuindeksi++) {
      final alku = jarjestetyt[alkuindeksi];

      double jaljella = tarvittavatMinuutit;
      double hintasumma = 0;
      double kertyneetMinuutit = 0;

      DateTime odotettuAlkuaika = alku.alkaa;
      DateTime? kayttoPaattyy;

      for (int i = alkuindeksi;
          i < jarjestetyt.length && jaljella > 0;
          i++) {
        final jakso = jarjestetyt[i];

        // Käyttöjakson täytyy olla katkeamaton.
        if (!jakso.alkaa.isAtSameMomentAs(odotettuAlkuaika)) {
          break;
        }

        final jaksonMinuutit =
            jakso.paattyy.difference(jakso.alkaa).inMilliseconds /
                60000.0;

        if (jaksonMinuutit <= 0) break;

        final kaytettavaMinuuttimaara =
            jaksonMinuutit < jaljella
                ? jaksonMinuutit
                : jaljella;

        hintasumma +=
            jakso.hintaSntKwh * kaytettavaMinuuttimaara;

        kertyneetMinuutit += kaytettavaMinuuttimaara;
        jaljella -= kaytettavaMinuuttimaara;

        kayttoPaattyy = jakso.alkaa.add(
          Duration(
            milliseconds:
                (kaytettavaMinuuttimaara * 60000).round(),
          ),
        );

        odotettuAlkuaika = jakso.paattyy;
      }

      // Hyväksytään vain kokonaan saatavilla oleva käyttöjakso.
      if (jaljella > 0 ||
          kertyneetMinuutit < tarvittavatMinuutit ||
          kayttoPaattyy == null) {
        continue;
      }

      final jaksonKeskihinta =
          hintasumma / kertyneetMinuutit;

      if (parasHinta == null ||
          jaksonKeskihinta < parasHinta) {
        parasHinta = jaksonKeskihinta;
        parasAlkaa = alku.alkaa;
        parasPaattyy = kayttoPaattyy;
      }
    }

    if (parasHinta == null ||
        parasAlkaa == null ||
        parasPaattyy == null) {
      return null;
    }

    final halvinKustannus =
        kulutusKwh * parasHinta / 100.0;

    final saasto =
        keskimaarainenKustannus - halvinKustannus;

    final saastoProsenttia =
        keskimaarainenKustannus > 0
            ? saasto / keskimaarainenKustannus * 100.0
            : 0.0;

    return SaastoLaskentaTulos(
      kulutusKwh: kulutusKwh,
      keskihintaSntKwh: keskihinta,
      halvinHintaSntKwh: parasHinta,
      keskimaarainenKustannusEuroa:
          keskimaarainenKustannus,
      halvinKustannusEuroa: halvinKustannus,
      saastoEuroa: saasto,
      saastoProsenttia: saastoProsenttia,
      halvinAlkaa: parasAlkaa,
      halvinPaattyy: parasPaattyy,
    );
  }
}
