import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme.dart';

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _num = TextEditingController();
  final _msg = TextEditingController();

  @override
  void dispose() {
    _num.dispose();
    _msg.dispose();
    super.dispose();
  }

  String get _digits => _num.text.replaceAll(RegExp(r'[^0-9+]'), '');

  String get _waNumber {
    var d = _digits.replaceAll('+', '');
    if (d.length == 10) d = '91$d';
    return d;
  }

  Future<void> _open(String url, String name) async {
    bool ok = false;
    try {
      ok = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } catch (_) {}
    if (!ok && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$name nahi khul paya')));
    }
  }

  void _sms() {
    final body = Uri.encodeComponent(_msg.text.trim());
    _open('sms:$_digits?body=$body', 'SMS');
  }

  void _whatsapp() {
    final body = Uri.encodeComponent(_msg.text.trim());
    if (_waNumber.isEmpty) {
      _open('whatsapp://send?text=$body', 'WhatsApp');
    } else {
      _open('https://wa.me/$_waNumber?text=$body', 'WhatsApp');
    }
  }

  Widget _btn(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 76,
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.primary.withOpacity(0.35)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontSize: 12.5)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _num,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Number (jaise 9876543210)',
              prefixIcon: Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _msg,
            minLines: 3,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Message',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              _btn('SMS', Icons.sms_outlined, _sms),
              const SizedBox(width: 12),
              _btn('WhatsApp', Icons.chat_outlined, _whatsapp),
              const SizedBox(width: 12),
              _btn('Instagram', Icons.camera_alt_outlined,
                  () => _open('instagram://app', 'Instagram')),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'SMS aur WhatsApp me message pehle se likha khulega, bhejne ke liye Send tumhe dabana hoga. '
            '10 digit number par India ka 91 apne aap lagega.',
            style: TextStyle(color: Colors.white54, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}
