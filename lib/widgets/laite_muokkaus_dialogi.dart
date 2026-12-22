
import 'package:flutter/material.dart';
import '../models/tallennettu_laite.dart';

double? _parseNumero(String syote) {
  final siisti = syote.replaceAll(',', '.').trim();
  return double.tryParse(siisti);
}

List<DropdownMenuItem<int>> _kayttopaivaVaihtoehdot() {
  return List.generate(
    7,
    (index) {
      final paivat = index + 1;
      return DropdownMenuItem<int>(
        value: paivat,
        child: Text('$paivat ${paivat == 1 ? 'päivä' : 'päivää'} viikossa'),
      );
    },
  );
}

Future<String?> naytaNimeaLaiteDialogi(
  BuildContext context, {
  required String oletusNimi,
}) async {
  final controller = TextEditingController(text: oletusNimi);

  final tulos = await showDialog<String>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: const Text('Nimeä laite'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Laitteen nimi',
            hintText: 'esim. Lattialämmitys',
            border: OutlineInputBorder(),
          ),
          onSubmitted: (value) {
            final siisti = value.trim();
            Navigator.of(dialogContext).pop(
              siisti.isEmpty ? 'Oma laite' : siisti,
            );
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(null),
            child: const Text('Peruuta'),
          ),
          FilledButton(
            onPressed: () {
              final siisti = controller.text.trim();
              Navigator.of(dialogContext).pop(
                siisti.isEmpty ? 'Oma laite' : siisti,
              );
            },
            child: const Text('Tallenna'),
          ),
        ],
      );
    },
  );

  controller.dispose();
  return tulos;
}

Future<TallennettuLaite?> naytaUusiLaiteDialogi(
  BuildContext context, {
  required double oletusHinta,
}) async {
  final nimiController = TextEditingController();
  final tehoController = TextEditingController();
  final tunnitController = TextEditingController(text: '1');
  final hintaController = TextEditingController(
    text: oletusHinta.toStringAsFixed(2),
  );

  int kayttopaivia = 7;
  String? virheTeksti;

  final tulos = await showDialog<TallennettuLaite>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Lisää uusi laite'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Syötä laitteen omat tiedot. '
                    'Voit muuttaa niitä myöhemmin.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: nimiController,
                    autofocus: true,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Laitteen nimi',
                      hintText: 'esim. Astianpesukone',
                      prefixIcon: Icon(Icons.electrical_services),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tehoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Teho (W)',
                      hintText: 'esim. 2000',
                      prefixIcon: Icon(Icons.bolt),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tunnitController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Käyttöaika (h / käyttöpäivä)',
                      hintText: 'esim. 2,5',
                      prefixIcon: Icon(Icons.schedule),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: kayttopaivia,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Käyttöpäivät viikossa',
                      prefixIcon: Icon(Icons.calendar_month),
                      border: OutlineInputBorder(),
                    ),
                    items: _kayttopaivaVaihtoehdot(),
                    onChanged: (arvo) {
                      if (arvo == null) return;
                      setDialogState(() {
                        kayttopaivia = arvo;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hintaController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Sähkön hinta (c/kWh)',
                      prefixIcon: Icon(Icons.euro),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (virheTeksti != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      virheTeksti!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(null),
                child: const Text('Peruuta'),
              ),
              FilledButton.icon(
                onPressed: () {
                  final nimi = nimiController.text.trim();
                  final teho = _parseNumero(tehoController.text);
                  final tunnit = _parseNumero(tunnitController.text);
                  final hinta = _parseNumero(hintaController.text);

                  if (nimi.isEmpty) {
                    setDialogState(() {
                      virheTeksti = 'Anna laitteelle nimi.';
                    });
                    return;
                  }

                  if (teho == null || teho <= 0 || teho > 50000) {
                    setDialogState(() {
                      virheTeksti = 'Syötä teho väliltä 1–50000 W.';
                    });
                    return;
                  }

                  if (tunnit == null || tunnit < 0 || tunnit > 24) {
                    setDialogState(() {
                      virheTeksti =
                          'Syötä käyttöaika väliltä 0–24 h/käyttöpäivä.';
                    });
                    return;
                  }

                  if (hinta == null || hinta < 0 || hinta > 200) {
                    setDialogState(() {
                      virheTeksti =
                          'Syötä sähkön hinta väliltä 0–200 c/kWh.';
                    });
                    return;
                  }

                  Navigator.of(dialogContext).pop(
                    TallennettuLaite(
                      id: 'laite-${DateTime.now().millisecondsSinceEpoch}',
                      nimi: nimi,
                      tehoW: teho,
                      tunnitPaivassa: tunnit,
                      hintaSntPerKwh: hinta,
                      kayttopaiviaViikossa: kayttopaivia,
                    ),
                  );
                },
                icon: const Icon(Icons.add),
                label: const Text('Lisää laite'),
              ),
            ],
          );
        },
      );
    },
  );

  nimiController.dispose();
  tehoController.dispose();
  tunnitController.dispose();
  hintaController.dispose();

  return tulos;
}

Future<TallennettuLaite?> naytaMuokkaaLaiteDialogi(
  BuildContext context, {
  required TallennettuLaite laite,
}) async {
  final nimiController = TextEditingController(text: laite.nimi);
  final tehoController =
      TextEditingController(text: laite.tehoW.toStringAsFixed(0));
  final tunnitController =
      TextEditingController(text: laite.tunnitPaivassa.toStringAsFixed(1));
  final hintaController =
      TextEditingController(text: laite.hintaSntPerKwh.toStringAsFixed(2));

  int kayttopaivia = laite.kayttopaiviaViikossa.clamp(1, 7);
  String? virheTeksti;

  final paivitetty = await showDialog<TallennettuLaite>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Muokkaa laitetta'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nimiController,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nimi',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tehoController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Teho (W)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tunnitController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Käyttöaika (h / käyttöpäivä)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: kayttopaivia,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Käyttöpäivät viikossa',
                      prefixIcon: Icon(Icons.calendar_month),
                      border: OutlineInputBorder(),
                    ),
                    items: _kayttopaivaVaihtoehdot(),
                    onChanged: (arvo) {
                      if (arvo == null) return;
                      setDialogState(() {
                        kayttopaivia = arvo;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: hintaController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Sähkön hinta (c/kWh)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  if (virheTeksti != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      virheTeksti!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(null),
                child: const Text('Peruuta'),
              ),
              FilledButton(
                onPressed: () {
                  final teho = _parseNumero(tehoController.text);
                  final tunnit = _parseNumero(tunnitController.text);
                  final hinta = _parseNumero(hintaController.text);

                  if (teho == null || teho <= 0 || teho > 50000) {
                    setDialogState(() {
                      virheTeksti = 'Syötä kelvollinen teho (1–50000 W).';
                    });
                    return;
                  }

                  if (tunnit == null || tunnit < 0 || tunnit > 24) {
                    setDialogState(() {
                      virheTeksti =
                          'Syötä kelvollinen käyttöaika (0–24 h/käyttöpäivä).';
                    });
                    return;
                  }

                  if (hinta == null || hinta < 0 || hinta > 200) {
                    setDialogState(() {
                      virheTeksti = 'Syötä kelvollinen hinta (0–200 c/kWh).';
                    });
                    return;
                  }

                  final siistiNimi = nimiController.text.trim();

                  Navigator.of(dialogContext).pop(
                    laite.copyWith(
                      nimi: siistiNimi.isEmpty ? 'Oma laite' : siistiNimi,
                      tehoW: teho,
                      tunnitPaivassa: tunnit,
                      hintaSntPerKwh: hinta,
                      kayttopaiviaViikossa: kayttopaivia,
                    ),
                  );
                },
                child: const Text('Tallenna'),
              ),
            ],
          );
        },
      );
    },
  );

  nimiController.dispose();
  tehoController.dispose();
  tunnitController.dispose();
  hintaController.dispose();

  return paivitetty;
}
