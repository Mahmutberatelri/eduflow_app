import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';

class StudentDetailView extends StatefulWidget {
  final Map<String, dynamic> student;
  
  const StudentDetailView({super.key, required this.student});

  @override
  State<StudentDetailView> createState() => _StudentDetailViewState();
}

class _StudentDetailViewState extends State<StudentDetailView> {
  bool _isLoading = true;
  double _mevcutBorc = 0;
  List<Map<String, dynamic>> _odenmeyenDersler = [];
  bool _onBesGundurDersYok = false;
  String _sonDersTarihi = "Hiç ders yapılmadı";

  @override
  void initState() {
    super.initState();
    _verileriGetir();
  }

  Future<void> _verileriGetir() async {
    final int ogrenciId = widget.student['id'];
    final allLessons = await DatabaseHelper.instance.tumDersleriGetir();
    
    // Öğrenciye özel dersleri filtrele
    final studentLessons = allLessons.where((l) => l['ogrenciId'] == ogrenciId).toList();
    
    double borc = 0;
    List<Map<String, dynamic>> borcluDersler = [];
    DateTime now = DateTime.now();
    DateTime? enSonDers;

    for (var l in studentLessons) {
      if (l['durum'] == 'Borçlu') {
        borc += (l['dersBasiUcret'] as num?)?.toDouble() ?? 0.0;
        borcluDersler.add(l);
      }
      
      if (l['tarihSaat'] != null) {
        DateTime lessonDate = DateTime.parse(l['tarihSaat']);
        if (lessonDate.isBefore(now)) {
          if (enSonDers == null || lessonDate.isAfter(enSonDers)) {
            enSonDers = lessonDate;
          }
        }
      }
    }

    bool pasifMi = false;
    if (enSonDers != null) {
      _sonDersTarihi = "${enSonDers.day}.${enSonDers.month}.${enSonDers.year}";
      if (now.difference(enSonDers).inDays >= 15) {
        pasifMi = true;
      }
    }

    if (mounted) {
      setState(() {
        _mevcutBorc = borc;
        _odenmeyenDersler = borcluDersler;
        _onBesGundurDersYok = pasifMi;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(title: Text(widget.student['adSoyad'])),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 15 GÜN UYARISI
                if (_onBesGundurDersYok)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.red)),
                    child: Text("Dikkat: Bu öğrenci ile 15 günden fazladır ders yapılmıyor! En son: $_sonDersTarihi", style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                  ),

                // FİNANSAL ÖZET KARTI
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_wallet, color: Colors.redAccent),
                    title: const Text("Bekleyen Borç"),
                    trailing: Text("${_mevcutBorc.toInt()} ₺", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // ÖDENMEYEN DERSLER LİSTESİ
                const Text("Ödemesi Alınmamış Dersler", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 10),
                ..._odenmeyenDersler.map((d) => Card(
                  child: ListTile(
                    title: Text(d['tarihSaat'].toString().substring(0, 16)),
                    trailing: Text("${(d['dersBasiUcret'] as num?)?.toInt() ?? 0} ₺"),
                  ),
                )),
              ],
            ),
          ),
    );
  }
}