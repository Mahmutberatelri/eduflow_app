import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';
import 'student_add_view.dart';

class StudentListView extends StatefulWidget {
  const StudentListView({super.key});

  @override
  State<StudentListView> createState() => _StudentListViewState();
}

class _StudentListViewState extends State<StudentListView> {
  List<Map<String, dynamic>> _students = [];

  @override
  void initState() {
    super.initState();
    _refreshStudents(); // Sayfa açıldığında verileri çek
  }

  // Veri tabanını yenileme fonksiyonu
  void _refreshStudents() async {
    final data = await DatabaseHelper.instance.tumOgrencileriGetir();
    setState(() {
      _students = data;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Öğrencilerim"),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: _students.isEmpty
          ? const Center(child: Text("Henüz öğrenci yok. + butonu ile ekleyin."))
          : ListView.builder(
              itemCount: _students.length,
              itemBuilder: (context, index) {
                final s = _students[index];
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: CircleAvatar(child: Text(s['adSoyad'][0])),
                    title: Text(s['adSoyad']),
                    subtitle: Text("Ders Ücreti: ${s['dersBasiUcret']} TL"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      // İleride öğrenci detayına gitmek için
                    },
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Ekleme ekranına git ve dönünce listeyi yenile
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const StudentAddView()),
          );
          if (result == true) _refreshStudents();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}