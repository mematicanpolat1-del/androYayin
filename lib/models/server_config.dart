class ServerConfig {
  final String radioHost;      // Radyo IP veya Domain (Örn: ://siteadi.com)
  final int radioPort;         // Radyo Portu (Örn: 8000)
  final String radioPassword;  // DJ Yayın Şifresi
  final String ircHost;        // IRC Sunucu Adresi (Örn: ://siteadi.com)
  final int ircPort;           // IRC Portu (Örn: 6667)
  final String ircChannel;     // Anons Atılacak Kanal (Örn: #Radyo)
  final String djNick;         // DJ Rumuzu (Örn: DJ_Efsane)

  ServerConfig({
    required this.radioHost,
    required this.radioPort,
    required this.radioPassword,
    required this.ircHost,
    required this.ircPort,
    required this.ircChannel,
    required this.djNick,
  });

  // Ayarları telefona kaydetmek için dönüştürücü
  Map<String, dynamic> toJson() => {
        'radioHost': radioHost,
        'radioPort': radioPort,
        'radioPassword': radioPassword,
        'ircHost': ircHost,
        'ircPort': ircPort,
        'ircChannel': ircChannel,
        'djNick': djNick,
      };

  // Kayıtlı ayarları telefondan geri okumak için dönüştürücü
  factory ServerConfig.fromJson(Map<String, dynamic> json) => ServerConfig(
        radioHost: json['radioHost'] ?? '',
        radioPort: json['radioPort'] ?? 8000,
        radioPassword: json['radioPassword'] ?? '',
        ircHost: json['ircHost'] ?? '',
        ircPort: json['ircPort'] ?? 6667,
        ircChannel: json['ircChannel'] ?? '#Radyo',
        djNick: json['djNick'] ?? 'Mobil_DJ',
      );
}
