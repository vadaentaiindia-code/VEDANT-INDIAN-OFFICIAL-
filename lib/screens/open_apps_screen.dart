import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

class _AppLink {
  final String name;
  final IconData icon;
  final String url;
  const _AppLink(this.name, this.icon, this.url);
}

const _apps = [
  _AppLink('WhatsApp', Icons.chat, 'whatsapp://send'),
  _AppLink('Instagram', Icons.camera_alt, 'instagram://app'),
  _AppLink('YouTube', Icons.play_arrow, 'https://www.youtube.com'),
  _AppLink('Maps', Icons.map, 'geo:0,0?q='),
  _AppLink('Dialer', Icons.call, 'tel:'),
  _AppLink('SMS', Icons.sms, 'sms:'),
];

class OpenAppsScreen extends StatelessWidget {
  const OpenAppsScreen({super.key});

  Future<void> _launch(BuildContext context, _AppLink a) async {
    final uri = Uri.parse(a.url);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication)
        .catchError((_) => false);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${a.name} nahi khul paya')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Open Apps')),
      body: GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        children: _apps
            .map((a) => InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _launch(context, a),
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.glass,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.primary.withOpacity(0.35)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(a.icon, color: AppColors.primary, size: 30),
                        const SizedBox(height: 8),
                        Text(a.name, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}
