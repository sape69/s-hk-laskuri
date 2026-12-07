
import '../models/tallennettu_laite.dart';

/// Sisältää sähkölaskurin laskentatoiminnot.
class LaskentaPalvelu {
  LaskentaPalvelu._();

  /// Laskee sähkönkulutuksen kilowattitunteina.
  static double laskeKulutusKwh({
    required double tehoW,
    required double tunnitPaivassa,
    required int kerroin,
  }) {
    return (tehoW / 1000.0) * tunnitPaivassa * kerroin;
  }

  /// Laskee sähkön kustannuksen euroina.
  static double laskeKustannusEuroa({
    required double kulutusKwh,
    required double hintaSntPerKwh,
  }) {
    return kulutusKwh * (hintaSntPerKwh / 100.0);
  }

  /// Laskee kaikkien tallennettujen laitteiden yhteiskulutuksen.
  static double laskeYhteisKulutus(
    List<TallennettuLaite> laitteet,
    int kerroin,
  ) {
    return laitteet.fold<double>(
      0.0,
      (summa, laite) => summa + laite.kulutusKwh(kerroin),
    );
  }

  /// Laskee kaikkien tallennettujen laitteiden yhteiskustannuksen.
  static double laskeYhteisKustannus(
    List<TallennettuLaite> laitteet,
    int kerroin,
  ) {
    return laitteet.fold<double>(
      0.0,
      (summa, laite) => summa + laite.kustannusEuroa(kerroin),
    );
  }
}
