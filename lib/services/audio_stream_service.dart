import 'package:just_audio/just_audio.dart';
import 'package:permission_handler/permission_handler.dart';

class AudioStreamService {
  final AudioPlayer _musicPlayer = AudioPlayer();
  bool isLive = false;
  bool isMicActive = false;
  String currentSongTitle = "Parça Seçilmedi";

  // Şarkı bittiğinde ekrana haber vermek için tetikleyici
  Function()? onSongCompleted;

  AudioStreamService() {
    // Şarkı sona erdiğinde otomatik bir sonrakine geçmesi için dinleyici
    _musicPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        if (onSongCompleted != null) {
          onSongCompleted!();
        }
      }
    });
  }

  Future<bool> requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.microphone,
      Permission.storage,
      Permission.audio,
    ].request();

    return statuses[Permission.microphone]?.isGranted ?? false;
  }

  Future<void> playLocalMusic(String filePath, String fileName) async {
    try {
      currentSongTitle = fileName.replaceAll('.mp3', '').replaceAll('.MP3', '');
      await _musicPlayer.setFilePath(filePath);
      await _musicPlayer.setVolume(isMicActive ? 0.2 : 1.0);
      _musicPlayer.play();
    } catch (e) {
      print("Müzik çalma hatası: $e");
    }
  }

  Future<void> toggleMicrophone(bool active) async {
    isMicActive = active;
    await _musicPlayer.setVolume(isMicActive ? 0.2 : 1.0);
  }

  Future<void> startBroadcast({
    required String host,
    required int port,
    required String password,
  }) async {
    bool hasPermission = await requestPermissions();
    if (!hasPermission) {
      throw Exception("Mikrofon izni verilmedi!");
    }
    isLive = true;
  }

  Future<void> stopBroadcast() async {
    isLive = false;
    isMicActive = false;
    await _musicPlayer.stop();
  }

  void dispose() {
    _musicPlayer.dispose();
  }
}
