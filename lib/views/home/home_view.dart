import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  List<Map<String, dynamic>> _aktifDersler = [];
  List<Map<String, dynamic>> _borcluDersler = [];
  List<Map<String, dynamic>> _pasifOgrenciler = [];
  double _alinanToplam = 0;
  double _beklenenToplam = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _verileriYukle();
  }

  Future<void> _verileriYukle() async {
    try {
      final dersler = await DatabaseHelper.instance.tumDersleriGetir();
      final odemeler = await DatabaseHelper.instance.tumOdemeleriGetir();
      final ogrenciler = await DatabaseHelper.instance.tumOgrencileriGetir();

      double alinan = 0;
      double beklenen = 0;
      List<Map<String, dynamic>> aktif = [];
      List<Map<String, dynamic>> borclular = [];
      List<Map<String, dynamic>> pasifler = [];

      DateTime now = DateTime.now();

      for (var o in odemeler) {
        alinan += (o['miktar'] as num?)?.toDouble() ?? 0.0;
      }

      Map<int, DateTime> sonDersTarihleri = {};

      for (var d in dersler) {
        final int? ogrenciId = d['ogrenciId'];

        if (d['durum'] == 'Borçlu') {
          beklenen += (d['dersBasiUcret'] as num?)?.toDouble() ?? 0.0;
          borclular.add(d);
        }
        if (d['durum'] == 'Planlandı') {
          aktif.add(d);
        }

        if (d['durum'] != 'İptal' && d['tarihSaat'] != null && ogrenciId != null) {
          DateTime lessonDate = DateTime.parse(d['tarihSaat']);
          if (lessonDate.isBefore(now)) {
            if (sonDersTarihleri[ogrenciId] == null ||
                lessonDate.isAfter(sonDersTarihleri[ogrenciId]!)) {
              sonDersTarihleri[ogrenciId] = lessonDate;
            }
          }
        }
      }

      for (var ogrenci in ogrenciler) {
        final int? id = ogrenci['id'];
        if (id != null) {
          DateTime? sonDers = sonDersTarihleri[id];
          if (sonDers != null) {
            int gecenGun = now.difference(sonDers).inDays;
            if (gecenGun >= 15) {
              var oCopy = Map<String, dynamic>.from(ogrenci);
              oCopy['gecenGun'] = gecenGun;
              oCopy['sonDersTarihi'] =
                  "${sonDers.day.toString().padLeft(2, '0')}.${sonDers.month.toString().padLeft(2, '0')}.${sonDers.year}";
              pasifler.add(oCopy);
            }
          }
        }
      }

      borclular.sort((a, b) =>
          DateTime.parse(b['tarihSaat']).compareTo(DateTime.parse(a['tarihSaat'])));

      if (mounted) {
        setState(() {
          _alinanToplam = alinan;
          _beklenenToplam = beklenen;
          _aktifDersler = aktif;
          _borcluDersler = borclular;
          _pasifOgrenciler = pasifler;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Home veri yükleme hatası: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _odemeAlindi(Map<String, dynamic> ders) async {
    final dersId = ders['id'] as int?;
    if (dersId == null) return;

    final ucret = (ders['dersBasiUcret'] as num?)?.toDouble() ?? 0.0;

    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ödeme Onayı"),
        content: Text(
          "${ders['adSoyad'] ?? 'Öğrenci'} için ${ucret.toInt()} ₺ ödeme alındı olarak işaretlensin mi?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Evet"),
          ),
        ],
      ),
    );

    if (onay != true) return;

    try {
      await DatabaseHelper.instance.dersGuncelle(dersId, 'Tamamlandı');
      await DatabaseHelper.instance.odemeEkle({
        'ogrenciId': ders['ogrenciId'],
        'miktar': ucret,
        'tarih': DateTime.now().toIso8601String(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ödeme kaydedildi.")),
        );
        _verileriYukle();
      }
    } catch (e) {
      debugPrint("Ödeme güncelleme hatası: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  Future<void> _dersYapildi(Map<String, dynamic> ders) async {
    final dersId = ders['id'] as int?;
    if (dersId == null) return;

    final onay = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Ders Onayı"),
        content: Text(
          "${ders['adSoyad'] ?? 'Öğrenci'} ile ders yapıldı olarak işaretlensin mi?",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("İptal"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Evet"),
          ),
        ],
      ),
    );

    if (onay != true) return;

    try {
      await DatabaseHelper.instance.dersGuncelle(dersId, 'Borçlu');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ders tamamlandı olarak işaretlendi.")),
        );
        _verileriYukle();
      }
    } catch (e) {
      debugPrint("Ders güncelleme hatası: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Hata: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text("Özet Panel"),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _verileriYukle,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _verileriYukle,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Finans Kartları
                    Row(
                      children: [
                        _finansKart("Kasadaki Tutar", "${_alinanToplam.toInt()} ₺", Colors.teal),
                        const SizedBox(width: 12),
                        _finansKart("Bekleyen Tahsilat", "${_beklenenToplam.toInt()} ₺", Colors.orange),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Pasif Öğrenciler
                    if (_pasifOgrenciler.isNotEmpty) ...[
                      _bolumBasligi("Uzun Süredir Ders Yapılmayanlar", Colors.red),
                      const SizedBox(height: 8),
                      ..._pasifOgrenciler.map((o) => _pasifOgrenciKarti(o)),
                      const SizedBox(height: 24),
                    ],

                    // Borçlu Dersler
                    _bolumBasligi("Ödemesi Bekleyen Dersler", Colors.blueGrey),
                    const SizedBox(height: 8),
                    if (_borcluDersler.isEmpty)
                      _bosUyari("Ödemesi geciken ders yok.")
                    else
                      ..._borcluDersler.map((d) => _borcluDersKarti(d)),
                    const SizedBox(height: 24),

                    // Planlanan Dersler
                    _bolumBasligi("Planlanan Dersler", Colors.black87),
                    const SizedBox(height: 8),
                    if (_aktifDersler.isEmpty)
                      _bosUyari("Planlanmış ders yok.")
                    else
                      ..._aktifDersler.map((d) => _planliDersKarti(d)),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _finansKart(String baslik, String miktar, Color renk) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: renk.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: renk.withOpacity(0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(baslik, style: TextStyle(fontSize: 12, color: renk, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(miktar, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: renk)),
          ],
        ),
      ),
    );
  }

  Widget _bolumBasligi(String baslik, Color renk) {
    return Text(
      baslik,
      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: renk),
    );
  }

  Widget _bosUyari(String mesaj) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(mesaj, style: const TextStyle(color: Colors.grey, fontSize: 13)),
    );
  }

  Widget _pasifOgrenciKarti(Map<String, dynamic> o) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline, color: Colors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(o['adSoyad'] ?? "Öğrenci",
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text("Son ders: ${o['sonDersTarihi']}",
                    style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Text("${o['gecenGun']} gün",
              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _borcluDersKarti(Map<String, dynamic> d) {
    String ts = d['tarihSaat'] ?? '';
    String tarih = ts.length > 16 ? ts.substring(0, 16) : ts;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.schedule, color: Colors.orange, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['adSoyad'] ?? "Öğrenci",
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(tarih, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          Text(
            "${(d['dersBasiUcret'] as num?)?.toInt() ?? 0} ₺",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          ),
          const SizedBox(width: 10),
          TextButton(
            onPressed: () => _odemeAlindi(d),
            style: TextButton.styleFrom(
              foregroundColor: Colors.teal,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text("Ödeme\nAldın", textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.3)),
          ),
        ],
      ),
    );
  }

  Widget _planliDersKarti(Map<String, dynamic> d) {
    String ts = d['tarihSaat']?.toString() ?? '';
    String tarih = ts.length > 16 ? ts.substring(0, 16) : ts;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          const Icon(Icons.calendar_today_outlined, color: Colors.blue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d['adSoyad'] ?? "Öğrenci",
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(tarih, style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
          TextButton(
            onPressed: () => _dersYapildi(d),
            style: TextButton.styleFrom(
              foregroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text("Ders\nYapıldı", textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, height: 1.3)),
          ),
        ],
      ),
    );
  }
}