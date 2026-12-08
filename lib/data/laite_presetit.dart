
import '../models/tallennettu_laite.dart';

/// Pikavalintojen suuntaa-antavat oletusarvot.
///
/// Pesukoneiden, astianpesukoneiden ja kuivausrumpujen
/// käyttöajat on muutettu päivittäisiksi keskiarvoiksi.
/// Näin laskuri pystyy arvioimaan niiden kulutuksen
/// samalla teho × käyttöaika -kaavalla.
///
/// Todellinen kulutus riippuu laitteen mallista,
/// ohjelmasta ja käyttötavoista.
const List<LaitePreset> oletusPresetit = [
  // Lämmitys ja sauna
  LaitePreset('Sauna', 6000, 0.14),
  LaitePreset('Uuni', 1000, 0.30),
  LaitePreset('ILP', 500, 8.0),
  LaitePreset('Lattialämmitys', 300, 8.0),

  // Kodinkoneet
  LaitePreset('Jääkaappi', 17, 24.0),
  LaitePreset('Pakastin', 25, 24.0),
  LaitePreset('Pesukone', 2000, 0.23),
  LaitePreset('Astianpesukone', 1800, 0.43),
  LaitePreset('Kuivausrumpu', 1000, 0.66),

  // Keittiölaitteet
  LaitePreset('Mikroaaltouuni', 1200, 0.083),
  LaitePreset('Kahvinkeitin', 900, 0.11),
  LaitePreset('Vedenkeitin', 2000, 0.05),

  // Viihde ja elektroniikka
  LaitePreset('TV', 100, 4.0),
  LaitePreset('Pelikone', 250, 3.0),
  LaitePreset('Kannettava tietokone', 30, 3.0),
  LaitePreset('Pöytätietokone', 200, 3.0),
];
