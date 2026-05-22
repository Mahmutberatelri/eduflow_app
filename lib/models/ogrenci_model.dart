class Ogrenci {
  final int? id;
  final String adSoyad;
  final String veliIletisim;
  final double dersBasiUcret;
  final String kayitTarihi;

  Ogrenci({this.id, required this.adSoyad, required this.veliIletisim, required this.dersBasiUcret, required this.kayitTarihi});

  Map<String, dynamic> toMap() {
    return {'id': id, 'adSoyad': adSoyad, 'veliIletisim': veliIletisim, 'dersBasiUcret': dersBasiUcret, 'kayitTarihi': kayitTarihi};
  }

  factory Ogrenci.fromMap(Map<String, dynamic> map) {
    return Ogrenci(
      id: map['id'],
      adSoyad: map['adSoyad'],
      veliIletisim: map['veliIletisim'],
      dersBasiUcret: map['dersBasiUcret'],
      kayitTarihi: map['kayitTarihi'],
    );
  }
}