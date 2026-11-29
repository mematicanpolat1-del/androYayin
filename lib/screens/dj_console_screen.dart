import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/server_config.dart';
import '../services/audio_stream_service.dart';
import '../services/irc_bot_service.dart';
import 'settings_screen.dart';

class SongItem {
  final String name;
  final String path;
  SongItem({required this.name, required this.path});
}

class DjConsoleScreen extends StatefulWidget {
  const DjConsoleScreen({super.key});

  @override
  State<DjConsoleScreen> createState() => _DjConsoleScreenState();
}

class _DjConsoleScreenState extends State<DjConsoleScreen> {
  final AudioStreamService _audioService = AudioStreamService();
  final IrcBotService _ircService = IrcBotService();

  ServerConfig? _config;
  bool _isBroadcasting = false;
  bool _isMicPressed = false;
  
  final List<SongItem> _playlist = [];
  int _currentIndex = -1;
  final List<String> _ircLogs = [];

  @override
  void initState() {
    super.initState();
    _loadConfig();

    _audioService.onSongCompleted = () {
      if (_playlist.isNotEmpty && _currentIndex + 1 < _playlist.length) {
        _playTrackAtIndex(_currentIndex + 1);
      }
    };
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final String? configStr = prefs.getString('server_config');
    if (configStr != null) {
      setState(() {
        _config = ServerConfig.fromJson(jsonDecode(configStr));
      });
    }
  }

  Future<void> _toggleBroadcast() async {
    if (_config == null || _config!.radioHost.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Önce sağ üstteki ayarlardan sunucu bilgilerini girin!')),
      );
      return;
    }

    if (!_isBroadcasting) {
      try {
        await _audioService.startBroadcast(
          host: _config!.radioHost,
          port: _config!.radioPort,
          password: _config!.radioPassword,
        );

        await _ircService.connect(
          host: _config!.ircHost,
          port: _config!.ircPort,
          nick: _config!.djNick,
          channel: _config!.ircChannel,
          onMessageReceived: (msg) {
            setState(() {
              _ircLogs.insert(0, msg.trim());
              if (_ircLogs.length > 30) _ircLogs.removeLast();
            });
          },
        );

        setState(() => _isBroadcasting = true);

        Future.delayed(const Duration(seconds: 3), () {
          _ircService.sendAnnouncement(_config!.ircChannel, _config!.djNick, _audioService.currentSongTitle);
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Hata: $e')));
      }
    } else {
      await _audioService.stopBroadcast();
      _ircService.disconnect();
      setState(() {
        _isBroadcasting = false;
        _isMicPressed = false;
      });
    }
  }

  Future<void> _pickMultipleFiles() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.audio,
      allowMultiple: true,
    );

    if (result != null) {
      setState(() {
        for (var file in result.files) {
          if (file.path != null) {
            _playlist.add(SongItem(name: file.name, path: file.path!));
          }
        }
      });
      if (_currentIndex == -1 && _playlist.isNotEmpty) {
        _playTrackAtIndex(0);
      }
    }
  }

  Future<void> _pickFolder() async {
    String? directoryPath = await FilePicker.platform.getDirectoryPath();

    if (directoryPath != null) {
      final dir = Directory(directoryPath);
      final List<FileSystemEntity> entities = dir.listSync();
      int addedCount = 0;

      setState(() {
        for (var entity in entities) {
          if (entity is File && entity.path.toLowerCase().endsWith('.mp3')) {
            String fileName = entity.uri.pathSegments.last;
            _playlist.add(SongItem(name: fileName, path: entity.path));
            addedCount++;
          }
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Klasörden $addedCount adet MP3 listeye eklendi!')),
        );
      }

      if (_currentIndex == -1 && _playlist.isNotEmpty) {
        _playTrackAtIndex(0);
      }
    }
  }

  Future<void> _playTrackAtIndex(int index) async {
    if (index < 0 || index >= _playlist.length) return;
    final song = _playlist[index];

    await _audioService.playLocalMusic(song.path, song.name);
    setState(() {
      _currentIndex = index;
    });

    if (_isBroadcasting && _config != null) {
      _ircService.sendAnnouncement(_config!.ircChannel, _config!.djNick, _audioService.currentSongTitle);
    }
  }

  @override
  void dispose() {
    _audioService.dispose();
    _ircService.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AndroYayın DJ Paneli'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () async {
              final updated = await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
              if (updated != null) {
                setState(() => _config = updated);
              }
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Card(
              color: _isBroadcasting ? Colors.green.shade900 : Colors.grey.shade900,
              child: ListTile(
                leading: Icon(
                  _isBroadcasting ? Icons.radio : Icons.portable_wifi_off,
                  color: _isBroadcasting ? Colors.greenAccent : Colors.redAccent,
                  size: 32,
                ),
                title: Text(
                  _isBroadcasting ? 'CANLI YAYINDASINIZ' : 'YAYIN KAPALI',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                ),
                subtitle: Text(
                  'Çalan: ${_audioService.currentSongTitle}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _toggleBroadcast,
                    icon: Icon(_isBroadcasting ? Icons.stop : Icons.play_arrow, size: 18),
                    label: Text(_isBroadcasting ? 'Bitir' : 'Yayına Gir', style: const TextStyle(fontSize: 12)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isBroadcasting ? Colors.red : Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _pickMultipleFiles,
                    icon: const Icon(Icons.library_music, size: 18),
                    label: const Text('MP3 Seç', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _pickFolder,
                    icon: const Icon(Icons.folder_open, size: 18),
                    label: const Text('Klasör', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: Colors.grey.shade900,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white12),
              ),
              child: _playlist.isEmpty
                  ? const Center(
                      child: Text('Liste boş. Yukarıdan MP3 veya Klasör ekleyin.',
                          style: TextStyle(color: Colors.white54, fontSize: 12)),
                    )
                  : ListView.builder(
                      itemCount: _playlist.length,
                      itemBuilder: (context, idx) {
                        bool isPlaying = idx == _currentIndex;
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            isPlaying ? Icons.volume_up : Icons.music_note,
                            color: isPlaying ? Colors.greenAccent : Colors.white54,
                            size: 18,
                          ),
                          title: Text(
                            _playlist[idx].name,
                            style: TextStyle(
                              color: isPlaying ? Colors.greenAccent : Colors.white,
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: const Icon(Icons.close, size: 16, color: Colors.redAccent),
                            onPressed: () {
                              setState(() {
                                _playlist.removeAt(idx);
                                if (_playlist.isEmpty) _currentIndex = -1;
                              });
                            },
                          ),
                          onTap: () => _playTrackAtIndex(idx),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                GestureDetector(
                  onTapDown: (_) async {
                    if (!_isBroadcasting) return;
                    setState(() => _isMicPressed = true);
                    await _audioService.toggleMicrophone(true);
                  },
                  onTapUp: (_) async {
                    if (!_isBroadcasting) return;
                    setState(() => _isMicPressed = false);
                    await _audioService.toggleMicrophone(false);
                  },
                  onTapCancel: () async {
                    if (!_isBroadcasting) return;
                    setState(() => _isMicPressed = false);
                    await _audioService.toggleMicrophone(false);
                  },
                  child: Container(
                    width: 105,
                    height: 105,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: _isMicPressed ? Colors.redAccent : Colors.blueGrey.shade800,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_isMicPressed ? Icons.mic : Icons.mic_none, size: 36, color: Colors.white),
                        const SizedBox(height: 4),
                        Text(
                          _isMicPressed ? 'KONUŞ' : 'BAS-KONUŞ',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: _isBroadcasting && _config != null
                      ? () {
                          _ircService.sendAnnouncement(
                              _config!.ircChannel, _config!.djNick, _audioService.currentSongTitle);
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('IRC kanalına anons gönderildi!')),
                          );
                        }
                      : null,
                  icon: const Icon(Icons.campaign),
                  label: const Text('Anons At'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                child: ListView.builder(
                  itemCount: _ircLogs.length,
                  itemBuilder: (context, index) => Text(
                    _ircLogs[index],
                    style: const TextStyle(color: Colors.greenAccent, fontSize: 11, fontFamily: 'monospace'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
