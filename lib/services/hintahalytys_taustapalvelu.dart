
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import 'hintahalytys_palvelu.dart';
import 'porssisahko_palvelu.dart';

/// Taustatehtävän yksilöllinen nimi.
const String hintahalytysTaustaTehtava =
    'sahkolaskuri_hintahalytys_tausta';

/// Androidin käynnistämä taustatehtävien käsittelijä.
@pragma('vm:entry-point')
void hintahalytysTaustaKasittelija() {
  Workmanager().executeTask((task, inputData) async {
    try {
      DartPluginRegistrant.ensureInitialized();

      if (task != hintahalytysTaustaTehtava) {
        return true;
      }

      final ilmoitusPalvelu = HintahalytysPalvelu();

      // Taustalla ei pyydetä lupaa uudelleen.
      await ilmoitusPalvelu.alusta(
        pyydaIlmoituslupaa: false,
      );

      final asetukset = await ilmoitusPalvelu.haeAsetukset();

      // Ei tehdä turhaa verkkohakua, jos hälytykset
      // eivät ole käytössä.
      if (!asetukset.alleKaytossa &&
          !asetukset.yliKaytossa) {
        return true;
      }

      final hintaPalvelu = PorssisahkoPalvelu();

      try {
        final hinnat =
            await hintaPalvelu.haeSeuraavan24hHinnat(
          ohitaValimuisti: true,
        );

        await ilmoitusPalvelu.tarkistaHinta(
          hinnat,
          pyydaIlmoituslupaa: false,
        );
      } finally {
        hintaPalvelu.dispose();
      }

      return true;
    } catch (e, stackTrace) {
      debugPrint(
        'Taustalla tehtävä hintatarkistus epäonnistui: $e',
      );
      debugPrintStack(stackTrace: stackTrace);

      // Workmanager yrittää tehtävää myöhemmin uudelleen.
      return false;
    }
  });
}

/// Alustaa ja ajastaa sähkön hintahälytysten taustatarkistuksen.
class HintahalytysTaustapalvelu {
  static const Duration tarkistusvali =
      Duration(minutes: 15);

  static bool _alustettu = false;

  /// Kutsutaan sovelluksen käynnistyessä.
  static Future<void> alustaJaAjasta() async {
    if (_alustettu) return;

    await Workmanager().initialize(
      hintahalytysTaustaKasittelija,
    );

    await Workmanager().registerPeriodicTask(
      hintahalytysTaustaTehtava,
      hintahalytysTaustaTehtava,
      frequency: tarkistusvali,
      existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      constraints: Constraints(
        networkType: NetworkType.connected,
      ),
    );

    _alustettu = true;
  }
}
