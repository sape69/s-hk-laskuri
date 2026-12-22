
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
    final tarvittavatMinuutit = tunnit * 60.0;

    final jarjestetyt = hinnat
        .where(
          (hinta) =>
              hinta.hintaSntKwh.isFinite &&
              hinta.paattyy.isAfter(nyt) &&
              hinta.paattyy.isAfter(hinta.alkaa),
        )
        .map((hinta) {
          final alku = hinta.alkaa.isBefore(nyt)
              ? nyt
              : hinta.alkaa;

          return _Hintajakso(
            alkaa: alku,
            paattyy: hinta.paattyy,
            hinta: hinta.hintaSntKwh,
          );
        })
        .where((hinta) => hinta.paattyy.isAfter(hinta.alkaa))
        .toList()
      ..sort((a, b) => a.alkaa.compareTo(b.alkaa));

    if (jarjestetyt.isEmpty) return null;

    // Yhdistetään mahdolliset päällekkäiset hintajaksot.
    // Samalle ajalle valitaan ensimmäisenä saatu hintatieto.
    final jaksot = <_Hintajakso>[];

    for (final jakso in jarjestetyt) {
      if (jaksot.isEmpty) {
        jaksot.add(jakso);
        continue;
      }

      final edellinen = jaksot.last;

      if (jakso.alkaa.isBefore(edellinen.paattyy)) {
        if (jakso.paattyy.isAfter(edellinen.paattyy)) {
          jaksot.add(
            _Hintajakso(
              alkaa: edellinen.paattyy,
              paattyy: jakso.paattyy,
              hinta: jakso.hinta,
            ),
          );
        }
      } else {
        jaksot.add(jakso);
      }
    }

    // Lasketaan keskihinta vain niiltä tulevilta minuuteilta,
    // joista hintatietoja on oikeasti saatavilla.
    double painotettuHintasumma = 0;
    double kokonaisMinuutit = 0;

    for (final jakso in jaksot) {
      final minuutit =
          jakso.paattyy.difference(jakso.alkaa).inMilliseconds /
              60000.0;

      if (minuutit <= 0) continue;

      painotettuHintasumma += jakso.hinta * minuutit;
      kokonaisMinuutit += minuutit;
    }

    if (kokonaisMinuutit <= 0) return null;

    final keskihinta =
        painotettuHintasumma / kokonaisMinuutit;

    final kulutusKwh = (tehoW / 1000.0) * tunnit;

    final keskimaarainenKustannus =
        kulutusKwh * keskihinta / 100.0;

    double? parasHinta;
    DateTime? parasAlkaa;
    DateTime? parasPaattyy;

    // Etsitään halvin yhtenäinen käyttöjakso.
    // Käyttöjakson ei tarvitse ulottua 24 tunnin päähän,
    // vaan saatavilla oleva hintatieto riittää.
    for (int alkuindeksi = 0;
        alkuindeksi < jaksot.length;
        alkuindeksi++) {
      final alku = jaksot[alkuindeksi];

      double jaljella = tarvittavatMinuutit;
      double hintasumma = 0;
      double kertyneetMinuutit = 0;

      DateTime odotettuAlkuaika = alku.alkaa;
      DateTime? kayttoPaattyy;

      for (int i = alkuindeksi;
          i < jaksot.length && jaljella > 0;
          i++) {
        final jakso = jaksot[i];

        // Käyttöajan pitää olla katkeamaton.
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
            jakso.hinta * kaytettavaMinuuttimaara;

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

      // Jos hintatietoja ei ole koko käyttöajalle,
      // tätä aloitusaikaa ei hyväksytä.
      if (jaljella > 0 ||
          kayttoPaattyy == null ||
          kertyneetMinuutit < tarvittavatMinuutit) {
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

class _Hintajakso {
  final DateTime alkaa;
  final DateTime paattyy;
  final double hinta;

  const _Hintajakso({
    required this.alkaa,
    required this.paattyy,
    required this.hinta,
  });
}
