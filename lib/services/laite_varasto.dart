
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tallennettu_laite.dart';

class LaiteVarasto {
  static const String _storageKey = 'tallennetut_laitteet_v1';
  static const String _migrationKey =
      'vanhat_oletuslaitteet_poistettu_v1';

  // Oletuslaitteet lisätään vain käyttäjän pyynnöstä.
  static const List<TallennettuLaite> oletusLaitteet = [
    TallennettuLaite(
      id: 'init-1',
      nimi: 'Jääkaappi',
      tehoW: 120,
      tunnitPaivassa: 24.0,
      hintaSntPerKwh: 12.0,
    ),
    TallennettuLaite(
      id: 'init-2',
      nimi: 'Pelikone',
      tehoW: 450,
      tunnitPaivassa: 3.0,
      hintaSntPerKwh: 12.0,
    ),
  ];

  Future<List<TallennettuLaite>> lataaLaitteet() async {
    final prefs = await SharedPreferences.getInstance();
    final tallennettuJson = prefs.getString(_storageKey);

    if (tallennettuJson == null) {
      await tallennaLaitteet([]);
      await prefs.setBool(_migrationKey, true);
      return [];
    }

    try {
      final List<dynamic> decoded =
          jsonDecode(tallennettuJson) as List<dynamic>;

      List<TallennettuLaite> laitteet = decoded
          .map(
            (item) => TallennettuLaite.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();

      // Poistetaan vanhat automaattisesti lisätyt
      // oletuslaitteet vain kerran.
      final migraatioTehty =
          prefs.getBool(_migrationKey) ?? false;

      if (!migraatioTehty) {
        laitteet.removeWhere(
          (laite) =>
              laite.id == 'init-1' ||
              laite.id == 'init-2',
        );

        await tallennaLaitteet(laitteet);
        await prefs.setBool(_migrationKey, true);
      }

      return laitteet;
    } catch (e) {
      // Virheellinen tallennus ei saa palauttaa oletuslaitteita.
      await tallennaLaitteet([]);
      await prefs.setBool(_migrationKey, true);
      return [];
    }
  }

  Future<void> tallennaLaitteet(
    List<TallennettuLaite> laitteet,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final encoded = jsonEncode(
      laitteet.map((laite) => laite.toJson()).toList(),
    );

    await prefs.setString(_storageKey, encoded);
  }
}
