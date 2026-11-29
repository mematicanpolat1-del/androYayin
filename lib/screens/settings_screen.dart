import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/server_config.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _radioHostController = TextEditingController();
  final _radioPortController = TextEditingController(text: '8000');
  final _radioPassController = TextEditingController();
  final _ircHostController = TextEditingController();
  final _ircPortController = TextEditingController(text: '6667');
  final _ircChannelController = TextEditingController(text: '#Radyo');
  final _djNickController = TextEditingController(text: 'Mobil_DJ');

  @override
  void initState() {
    super.initState();
    _loadSavedSettings();
  }

  // Telefonda kayıtlı ayar varsa kutucuklara doldur
  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final String? configString = prefs.getString('server_config');
    if (configString != null) {
      final config = ServerConfig.fromJson(jsonDecode(configString));
      setState(() {
        _radioHostController.text = config.radioHost;
        _radioPortController.text = config.radioPort.toString();
        _radioPassController.text = config.radioPassword;
        _ircHostController.text = config.ircHost;
        _ircPortController.text = config.ircPort.toString();
        _ircChannelController.text = config.ircChannel;
        _djNickController.text = config.djNick;
      });
    }
  }

  // Ayarları telefona kaydet
  Future<void> _saveSettings() async {
    final config = ServerConfig(
      radioHost: _radioHostController.text.trim(),
      radioPort: int.tryParse(_radioPortController.text) ?? 8000,
      radioPassword: _radioPassController.text.trim(),
      ircHost: _ircHostController.text.trim(),
      ircPort: int.tryParse(_ircPortController.text) ?? 6667,
      ircChannel: _ircChannelController.text.trim(),
      djNick: _djNickController.text.trim(),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('server_config', jsonEncode(config.toJson()));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sunucu ayarları başarıyla kaydedildi!')),
      );
      Navigator.pop(context, config);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sunucu ve DJ Ayarları')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('Radyo Yayın Bilgileri (Shoutcast/Icecast)',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          TextField(
            controller: _radioHostController,
            decoration: const InputDecoration(labelText: 'Radyo IP / Domain', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _radioPortController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Radyo Port (Örn: 8000)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _radioPassController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'DJ Yayın Şifresi', border: OutlineInputBorder()),
          ),
          const Divider(height: 32),
          const Text('IRC Sohbet Sunucu Bilgileri',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 8),
          TextField(
            controller: _ircHostController,
            decoration: const InputDecoration(labelText: 'IRC Sunucu Adresi (Örn: ://site.com)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ircPortController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'IRC Port (Örn: 6667)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ircChannelController,
            decoration: const InputDecoration(labelText: 'Anons Kanalı (Örn: #Radyo)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _djNickController,
            decoration: const InputDecoration(labelText: 'DJ Rumuzunuz (Nick)', border: OutlineInputBorder()),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _saveSettings,
            icon: const Icon(Icons.save),
            label: const Text('Ayarları Kaydet'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
          ),
        ],
      ),
    );
  }
}
