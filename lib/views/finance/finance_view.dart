import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';

class FinanceView extends StatefulWidget {
  const FinanceView({super.key});

  @override
  State<FinanceView> createState() => _FinanceViewState();
}

class _FinanceViewState extends State<FinanceView> {
  List<Map<String, dynamic>> _odemeler = [];
  double _toplamKasa = 0;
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
      final data = await DatabaseHelper.instance.tumOdemeleriGetir();
      double toplam = 0;
      
      for (var item in data) {
        toplam += (item['miktar'] as num?)?.toDouble() ?? 0.0;
      }

      if (mounted) {
        setState(() {
          _odemeler = data;
          _toplamKasa = toplam;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Finans yükleme hatası: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FB),
      appBar: AppBar(
        title: const Text("Finansal Takip", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _verileriYukle,
              child: Column(
                children: [
                  _kasaOzetKarti(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text("İşlem Geçmişi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  Expanded(
                    child: _odemeler.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(height: 100),
                              Center(
                                child: Text("Henüz bir ödeme kaydı bulunmuyor."),
                              ),
                            ],
                          )
                        : ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: _odemeler.length,
                            itemBuilder: (context, index) {
                              final o = _odemeler[index];
                              final DateTime tarih = DateTime.parse(o['tarih']);
                              
                              return Card(
                                margin: const EdgeInsets.only(bottom: 10),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    backgroundColor: Color(0xFFE8F5E9),
                                    child: Icon(Icons.add, color: Colors.green),
                                  ),
                                  title: Text(o['adSoyad'] ?? "Bilinmeyen Öğrenci", style: const TextStyle(fontWeight: FontWeight.bold)),
                                  subtitle: Text("${tarih.day}/${tarih.month}/${tarih.year} - ${o['aciklama'] ?? ''}"),
                                  trailing: Text(
                                    "+${o['miktar'].toStringAsFixed(0)} TL",
                                    style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _kasaOzetKarti() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF43A047)]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Toplam Kasa Dengesi", style: TextStyle(color: Colors.white70, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            "${_toplamKasa.toStringAsFixed(0)} TL",
            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          const Row(
            children: [
              Icon(Icons.trending_up, color: Colors.white, size: 16),
              SizedBox(width: 4),
              Text("Tüm zamanların kazancı", style: TextStyle(color: Colors.white, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }
}