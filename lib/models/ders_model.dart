class Ders {
  final int? id;
  final int ogrenciId;
  final String? ogrenciAd; 
  final DateTime tarihSaat;
  final String durum;
  final String islenenKonu;

  Ders({this.id, required this.ogrenciId, this.ogrenciAd, required this.tarihSaat, required this.durum, required this.islenenKonu});

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'ogrenciId': ogrenciId,
      'tarihSaat': tarihSaat.toIso8601String(),
      'durum': durum,
      'islenenKonu': islenenKonu,
    };
  }

  factory Ders.fromMap(Map<String, dynamic> map) {
    return Ders(
      id: map['id'],
      ogrenciId: map['ogrenciId'],
      ogrenciAd: map['adSoyad'],
      tarihSaat: DateTime.parse(map['tarihSaat']),
      durum: map['durum'],
      islenenKonu: map['islenenKonu'] ?? "",
    );
  }
}