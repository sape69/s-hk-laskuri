
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/tallennettu_laite.dart';

class LaiteVarasto {
  static const String _storageKey = 'tallennetut_laitteet_v1';

  // Näitä käytetään vain, kun käyttäjä itse valitsee
  // toiminnon "Palauta oletuslaitteet".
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

    // Uudella asennuksella ei lisätä laitteita automaattisesti.
    if (tallennettuJson == null) {
      await tallennaLaitteet([]);
      return [];
    }

    try {
      final List<dynamic> decoded =
          jsonDecode(tallennettuJson) as List<dynamic>;

      return decoded
          .map(
            (item) => TallennettuLaite.fromJson(
              item as Map<String, dynamic>,
            ),
          )
          .toList();
    } catch (e) {
      // Virheellinen tallennus ei saa palauttaa oletuslaitteita.
      await tallennaLaitteet([]);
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
