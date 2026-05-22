import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';
import 'student_detail_view.dart';

class StudentsView extends StatefulWidget {
  const StudentsView({super.key});

  @override
  State<StudentsView> createState() => _StudentsViewState();
}

class _StudentsViewState extends State<StudentsView> {
  List<Map<String, dynamic>> _students = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshStudents();
  }

  Future<void> _refreshStudents() async {
    final data = await DatabaseHelper.instance.tumOgrencileriGetir();
    if (mounted) setState(() { _students = data; _isLoading = false; });
  }

  // Modern Dialog: Öğrenci Ekle/Düzenle
  void _showStudentDialog({Map<String, dynamic>? student}) {
    final nameC = TextEditingController(text: student?['adSoyad'] ?? '');
    final phoneC = TextEditingController(text: student?['veliIletisim'] ?? '');
    final priceC = TextEditingController(text: student?['dersBasiUcret']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(student == null ? "Yeni Öğrenci" : "Düzenle"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: nameC, decoration: const InputDecoration(labelText: "Ad Soyad", prefixIcon: Icon(Icons.person))),
          TextField(controller: phoneC, decoration: const InputDecoration(labelText: "Telefon", prefixIcon: Icon(Icons.phone)), keyboardType: TextInputType.phone),
          TextField(controller: priceC, decoration: const InputDecoration(labelText: "Ders Ücreti", prefixIcon: Icon(Icons.attach_money)), keyboardType: TextInputType.number),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
          ElevatedButton(
            onPressed: () async {
              final row = {'adSoyad': nameC.text.trim(), 'veliIletisim': phoneC.text.trim(), 'dersBasiUcret': double.tryParse(priceC.text) ?? 0.0};
              if (student == null) await DatabaseHelper.instance.ogrenciEkle({...row, 'kayitTarihi': DateTime.now().toIso8601String()});
              else await DatabaseHelper.instance.ogrenciGuncelle(student['id'], row);
              if (mounted) { Navigator.pop(context); _refreshStudents(); }
            },
            child: const Text("Kaydet"),
          ),
        ],
      ),
    );
  }

  // Modern Alt Menü
  void _showActionMenu(Map<String, dynamic> student) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(leading: const Icon(Icons.edit, color: Colors.blue), title: const Text("Düzenle"), onTap: () { Navigator.pop(context); _showStudentDialog(student: student); }),
        ListTile(leading: const Icon(Icons.delete, color: Colors.red), title: const Text("Sil"), onTap: () {
          Navigator.pop(context);
          showDialog(context: context, builder: (ctx) => AlertDialog(title: const Text("Silinsin mi?"), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hayır")), ElevatedButton(onPressed: () async { await DatabaseHelper.instance.ogrenciSil(student['id']); _refreshStudents(); Navigator.pop(ctx); }, child: const Text("Evet"))]));
        }),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Öğrencilerim", style: TextStyle(fontWeight: FontWeight.bold))),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView.builder(
        padding: const EdgeInsets.all(10),
        itemCount: _students.length,
        itemBuilder: (context, i) {
          final s = _students[i];
          return Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.blue.shade100, child: Text(s['adSoyad'][0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold))),
              title: Text(s['adSoyad'], style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text("${s['dersBasiUcret']} ₺ / Ders"),
              trailing: IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _showActionMenu(s)),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => StudentDetailView(student: s))),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(onPressed: () => _showStudentDialog(), child: const Icon(Icons.add)),
    );
  }
}