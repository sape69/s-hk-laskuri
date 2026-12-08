
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AsetuksetSivu extends StatelessWidget {
  const AsetuksetSivu({super.key});

  Future<void> _avaaLinkki(
    BuildContext context,
    String osoite,
  ) async {
    final uri = Uri.parse(osoite);

    try {
      final avattu = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!avattu && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Linkin avaaminen epäonnistui.'),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Linkin avaaminen epäonnistui.'),
        ),
      );
    }
  }

  Widget _osio(
    BuildContext context, {
    required String otsikko,
    required IconData kuvake,
    required List<Widget> lapset,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  kuvake,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    otsikko,
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...lapset,
          ],
        ),
      ),
    );
  }

  Widget _tietorivi({
    required IconData kuvake,
    required String otsikko,
    required String kuvaus,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(kuvake, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  otsikko,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(kuvaus),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _lahdeRivi({
    required BuildContext context,
    required String nimi,
    required String kuvaus,
    required String osoite,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.public),
      title: Text(nimi),
      subtitle: Text(kuvaus),
      trailing: const Icon(Icons.open_in_new, size: 18),
      onTap: () => _avaaLinkki(context, osoite),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Asetukset ja tiedot'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Icon(
                    Icons.electric_bolt,
                    size: 52,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'SÄHKÖLASKURI',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Sähkönkulutuksen, pörssisähkön ja '
                    'sopimusten vertailuun.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  const Chip(
                    avatar: Icon(Icons.check_circle_outline, size: 18),
                    label: Text('Versio 1.0'),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          _osio(
            context,
            otsikko: 'Sovelluksen ominaisuudet',
            kuvake: Icons.dashboard_outlined,
            lapset: [
              _tietorivi(
                kuvake: Icons.bolt,
                otsikko: 'Sähkönkulutuslaskuri',
                kuvaus:
                    'Laske yksittäisten laitteiden ja koko '
                    'laitelistan sähkönkulutus ja kustannukset.',
              ),
              _tietorivi(
                kuvake: Icons.calendar_month,
                otsikko: 'Pörssisähkön hintakalenteri',
                kuvaus:
                    'Seuraa seuraavan 24 tunnin sähkönhintoja '
                    '15 minuutin jaksoissa.',
              ),
              _tietorivi(
                kuvake: Icons.notifications_active_outlined,
                otsikko: 'Hintahälytykset',
                kuvaus:
                    'Aseta ilmoitukset edullisille ja kalliille '
                    'sähkönhinnoille.',
              ),
              _tietorivi(
                kuvake: Icons.savings_outlined,
                otsikko: 'Säästölaskuri',
                kuvaus:
                    'Etsi edullisia ajankohtia sähkölaitteiden '
                    'käyttämiseen.',
              ),
              _tietorivi(
                kuvake: Icons.compare_arrows,
                otsikko: 'Sopimusvertailu',
                kuvaus:
                    'Vertaa pörssisähköä ja kiinteää sopimusta '
                    'toteutuneiden historiallisten hintojen avulla.',
              ),
            ],
          ),

          const SizedBox(height: 12),

          _osio(
            context,
            otsikko: 'Hintatietojen lähteet',
            kuvake: Icons.cloud_download_outlined,
            lapset: [
              _lahdeRivi(
                context: context,
                nimi: 'Spotwatts',
                kuvaus:
                    'Pörssisähkön ajantasaiset hinnat ja '
                    'seuraavan vuorokauden hintatiedot.',
                osoite: 'https://spotwatts.com/fi/fi',
              ),
              const Divider(),
              _lahdeRivi(
                context: context,
                nimi: 'Pörssisähkövahti',
                kuvaus:
                    'Historialliset päivä- ja keskihintatiedot.',
                osoite: 'https://porssisahkovahti.fi/api',
              ),
            ],
          ),

          const SizedBox(height: 12),

          _osio(
            context,
            otsikko: 'Laskennan periaatteet',
            kuvake: Icons.calculate_outlined,
            lapset: [
              _tietorivi(
                kuvake: Icons.electric_meter,
                otsikko: 'Kulutus',
                kuvaus:
                    'Kulutus lasketaan laitteen tehon, '
                    'käyttöajan ja valitun ajanjakson perusteella.',
              ),
              _tietorivi(
                kuvake: Icons.euro,
                otsikko: 'Sähkön kustannus',
                kuvaus:
                    'Kustannus muodostuu kulutuksesta ja '
                    'käytetystä energian hinnasta.',
              ),
              _tietorivi(
                kuvake: Icons.history,
                otsikko: 'Historiallinen vertailu',
                kuvaus:
                    'Historiallinen sopimusvertailu on arvio. '
                    'Se ei ennusta tulevia hintoja eikä huomioi '
                    'käyttäjän tarkkaa tuntikohtaista kulutusprofiilia.',
              ),
            ],
          ),

          const SizedBox(height: 12),

          _osio(
            context,
            otsikko: 'Tärkeää tietoa',
            kuvake: Icons.info_outline,
            lapset: [
              const Text(
                'Sovelluksen laskelmat ovat arvioita. '
                'Todellinen sähkölasku voi poiketa tuloksesta '
                'esimerkiksi kulutuksen ajankohdan, sopimusehtojen '
                'ja sähkönmyyjän hinnoittelun vuoksi.',
              ),
              const SizedBox(height: 10),
              const Text(
                'Sähkönsiirto ja sähkövero eivät sisälly '
                'sähkönmyyjien energiahintojen vertailuun.',
              ),
              const SizedBox(height: 10),
              const Text(
                'Tarkista aina oman sähkösopimuksesi hinnat '
                'ja ehdot sähköyhtiöltäsi.',
              ),
            ],
          ),

          const SizedBox(height: 20),

          Center(
            child: Text(
              'Sähkölaskuri • 2026',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}
