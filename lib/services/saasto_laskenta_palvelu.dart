
import '../services/porssisahko_palvelu.dart';

/// Säästölaskennan tulokset.
class SaastoLaskentaTulos {
  final double kulutusKwh;
  final double keskihintaSntKwh;
  final double halvinHintaSntKwh;
  final double keskimaarainenKustannusEuroa;
  final double halvinKustannusEuroa;
  final double saastoEuroa;
  final double saastoProsenttia;
  final DateTime halvinAlkaa;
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

/// Laskee laitteen käyttöajan siirtämisestä saatavan säästön.
class SaastoLaskentaPalvelu {
  SaastoLaskentaPalvelu._();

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

    final nyt = DateTime.now();

    final jarjestetyt = [...hinnat]
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    // Lasketaan keskihinta vain tulevista minuuteista.
    double painotettuHintasumma = 0;
    double kokonaisMinuutit = 0;

    for (final hinta in jarjestetyt) {
      if (!hinta.hintaSntKwh.isFinite) continue;

      final alku = hinta.alkaa.isBefore(nyt)
          ? nyt
          : hinta.alkaa;

      final minuutit =
          hinta.paattyy.difference(alku).inMilliseconds /
              60000.0;

      if (minuutit <= 0 || !minuutit.isFinite) {
        continue;
      }

      painotettuHintasumma +=
          hinta.hintaSntKwh * minuutit;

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

    // Kokeillaan jokaista tulevaa hintajaksoa aloitusaikana.
    for (int alkuindeksi = 0;
        alkuindeksi < jarjestetyt.length;
        alkuindeksi++) {
      final alku = jarjestetyt[alkuindeksi];

      if (!alku.hintaSntKwh.isFinite ||
          !alku.paattyy.isAfter(nyt)) {
        continue;
      }

      // Nykyisestä hintajaksosta käytetään vain jäljellä oleva aika.
      final kayttoAlkaa = alku.alkaa.isBefore(nyt)
          ? nyt
          : alku.alkaa;

      double jaljella = tarvittavatMinuutit;
      double hintasumma = 0;
      double kertyneetMinuutit = 0;

      DateTime odotettuAlkuaika = kayttoAlkaa;
      DateTime? kayttoPaattyy;

      for (int i = alkuindeksi;
          i < jarjestetyt.length && jaljella > 0;
          i++) {
        final jakso = jarjestetyt[i];

        if (!jakso.hintaSntKwh.isFinite) {
          break;
        }

        // Käyttöjakson täytyy olla täysin katkeamaton.
        if (!jakso.alkaa.isAtSameMomentAs(odotettuAlkuaika)) {
          break;
        }

        final jaksonMinuutit =
            jakso.paattyy.difference(jakso.alkaa).inMilliseconds /
                60000.0;

        if (jaksonMinuutit <= 0 ||
            !jaksonMinuutit.isFinite) {
          break;
        }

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
        parasAlkaa = kayttoAlkaa;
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
