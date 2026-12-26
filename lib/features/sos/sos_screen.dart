import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/landscape.dart';
import '../../app/theme.dart';

/// Numéros d'urgence en un geste. Oriente, ne remplace pas un avis médical.
class SosScreen extends StatelessWidget {
  const SosScreen({super.key});

  static const numbers = [
    ('SAMU', '15', 'tel:15', true),
    ('Urgences européennes', '112', 'tel:112', false),
    ('Urgences par SMS', '114', 'sms:114', false),
    ('Centre antipoison', '02 41 48 21 21', 'tel:0241482121', false),
    ('Médecin de garde', '116 117', 'tel:116117', false),
    ('Pharmacie de garde', '3237', 'tel:3237', false),
  ];

  @override
  Widget build(BuildContext context) {
    return KScaffold(
      appBar: AppBar(title: const Text('SOS')),
      // Couché : le 15 reste sous le pouce, quel que soit le défilement.
      side: [
        SideButton(
          'SAMU · 15',
          icon: Icons.call,
          color: KColors.alert,
          onTap: () => launchUrl(Uri.parse('tel:15')),
        ),
        SideButton(
          'Europe · 112',
          icon: Icons.call,
          onTap: () => launchUrl(Uri.parse('tel:112')),
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: KColors.alertSoft,
              borderRadius: BorderRadius.circular(KColors.radius * 0.75),
            ),
            child: const Text(
              'En cas de doute, appelez le 15. Cette page oriente, elle ne remplace pas un avis médical.',
              style: TextStyle(height: 1.4),
            ),
          ),
          const SizedBox(height: 10),
          ...Land.columns(context, [
            for (final (label, num, uri, main) in numbers)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: main ? KColors.alert : KColors.card,
                  borderRadius: BorderRadius.circular(KColors.radius * 0.75),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(KColors.radius * 0.75),
                    onTap: () => launchUrl(Uri.parse(uri)),
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 58),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: main
                          ? null
                          : BoxDecoration(
                              border: Border.all(color: KColors.line),
                              borderRadius: BorderRadius.circular(
                                KColors.radius * 0.75,
                              ),
                            ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: main ? Colors.white : KColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            num,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: main ? Colors.white : KColors.ink,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.call,
                            color: main ? Colors.white : KColors.sageDark,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ],
      ),
    );
  }
}
