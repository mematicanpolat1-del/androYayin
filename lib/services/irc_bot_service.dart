import 'dart:io';
import 'dart:convert';

class IrcBotService {
  Socket? _socket;
  bool isConnected = false;

  // IRC Sunucusuna Bağlan
  Future<void> connect({
    required String host,
    required int port,
    required String nick,
    required String channel,
    required Function(String) onMessageReceived,
  }) async {
    try {
      _socket = await Socket.connect(host, port);
      isConnected = true;

      // IRC Kimlik Doğrulama Komutları
      _sendRaw('NICK $nick');
      _sendRaw('USER $nick 0 * :Mobil DJ Uygulamasi');

      // Sunucudan gelen verileri dinle
      _socket!.listen((List<int> event) {
        String response = utf8.decode(event, allowMalformed: true);
        
        // Sunucu PING atarsa PONG ile yanıt ver (Bağlantı kopmasın diye)
        if (response.startsWith('PING')) {
          String pong = response.replaceFirst('PING', 'PONG');
          _sendRaw(pong);
        }

        // Sunucuya giriş tamamlandığında (001 kodu) kanala gir
        if (response.contains(' 001 ')) {
          _sendRaw('JOIN $channel');
        }

        onMessageReceived(response);
      });
    } catch (e) {
      isConnected = false;
      onMessageReceived('IRC Baglanti Hatasi: $e');
    }
  }

  // Kanala Renkli mIRC Anonsu Gönder
  void sendAnnouncement(String channel, String djName, String songName) {
    if (!isConnected) return;
    // mIRC renk ve kalın yazı kodları ile şık anons
    String message = '\x02\x0304[CANLI YAYIN]\x03\x02 Şu an yayında \x0312$djName\x03 var! Çalan Parça: \x0303$songName\x03 - İstekleriniz için özelden yazabilirsiniz.';
    _sendRaw('PRIVMSG $channel :$message');
  }

  void _sendRaw(String command) {
    _socket?.write('$command\r\n');
  }

  void disconnect() {
    if (isConnected) {
      _sendRaw('QUIT :Yayin sona erdi');
      _socket?.destroy();
      isConnected = false;
    }
  }
}
