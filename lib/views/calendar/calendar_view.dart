import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../helpers/db_helper.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key});

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  DateTime _selectedDay = DateTime.now();
  DateTime _focusedDay = DateTime.now();
  TimeOfDay _selectedTime = const TimeOfDay(hour: 14, minute: 0);
  List<Map<String, dynamic>> _dayLessons = [];

  @override
  void initState() {
    super.initState();
    _fetchLessonsForDay(_selectedDay);
  }

  Future<void> _fetchLessonsForDay(DateTime day) async {
    try {
      final allLessons = await DatabaseHelper.instance.tumDersleriGetir();
      final filtered = allLessons.where((lesson) {
        if (lesson['tarihSaat'] == null) return false;
        final lessonDate = DateTime.parse(lesson['tarihSaat']);
        return isSameDay(lessonDate, day);
      }).toList();
      
      filtered.sort((a, b) => a['tarihSaat'].toString().compareTo(b['tarihSaat'].toString()));
      
      if (mounted) {
        setState(() { _dayLessons = filtered; });
      }
    } catch (e) {
      debugPrint("Hata: $e");
    }
  }

  void _showLessonActionSheet(Map<String, dynamic> ders) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 20),
            Text(ders['adSoyad'] ?? "Öğrenci", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            ListTile(
              leading: const Icon(Icons.check_circle, color: Colors.green),
              title: const Text("Ders Yapıldı / Ödeme Al"),
              onTap: () async {
                Navigator.pop(context);
                await _askForPayment(ders);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel, color: Colors.red),
              title: const Text("Dersi İptal Et"),
              onTap: () async {
                await DatabaseHelper.instance.dersGuncelle(ders['id'], 'İptal');
                if (mounted) {
                  Navigator.pop(context);
                  _fetchLessonsForDay(_selectedDay);
                }
              },
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Future<void> _askForPayment(Map<String, dynamic> ders) async {
    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Ödeme Onayı"),
        content: Text("${ders['adSoyad']} ödemeyi yaptı mı?"),
        actions: [
          TextButton(
            onPressed: () async {
              await DatabaseHelper.instance.dersGuncelle(ders['id'], 'Borçlu');
              if (mounted) {
                Navigator.pop(context);
                _fetchLessonsForDay(_selectedDay);
              }
            },
            child: const Text("Borç Yaz"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () async {
              await DatabaseHelper.instance.dersGuncelle(ders['id'], 'Tamamlandı');
              double miktar = (ders['dersBasiUcret'] as num?)?.toDouble() ?? 0.0;
              
              await DatabaseHelper.instance.odemeEkle({
                'ogrenciId': ders['ogrenciId'],
                'miktar': miktar,
                'tarih': DateTime.now().toIso8601String(),
                'aciklama': "${ders['adSoyad']} - Ders Ücreti",
              });

              if (mounted) {
                Navigator.pop(context);
                _fetchLessonsForDay(_selectedDay);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Kasa Güncellendi: $miktar TL")));
              }
            },
            child: const Text("Evet, Alındı", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }


  void _showAddLessonDialog() async {
    final ogrenciler = await DatabaseHelper.instance.tumOgrencileriGetir();
    
 
    List<int> secilenOgrenciIdleri = [];
    bool isGrupDersi = false;
    
    final konuController = TextEditingController();
    final odevController = TextEditingController();

    if (!mounted) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Ders Planla"),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    title: const Text("Bu bir grup dersi mi?", style: TextStyle(fontWeight: FontWeight.bold)),
                    value: isGrupDersi,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    onChanged: (v) {
                      setDialogState(() {
                        isGrupDersi = v ?? false;
                        if (!isGrupDersi && secilenOgrenciIdleri.length > 1) {
                          secilenOgrenciIdleri.clear();
                        }
                      });
                    },
                  ),
                  const Divider(),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text("Öğrenci Seçimi", style: TextStyle(color: Colors.grey, fontSize: 13)),
                  ),
                  const SizedBox(height: 5),
                  
                  Container(
                      constraints: const BoxConstraints(maxHeight: 180), 
                      decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: ogrenciler.length,
                      itemBuilder: (context, index) {
                        final o = ogrenciler[index];
                        final id = o['id'] as int;
                        final adSoyad = o['adSoyad'] ?? "İsimsiz";
                        final isChecked = secilenOgrenciIdleri.contains(id);

                        return CheckboxListTile(
                          title: Text(adSoyad),
                          value: isChecked,
                          dense: true,
                          onChanged: (bool? value) {
                            setDialogState(() {
                              if (value == true) {
                                if (!isGrupDersi) {
                                  secilenOgrenciIdleri.clear();
                                }
                                secilenOgrenciIdleri.add(id);
                              } else {
                                secilenOgrenciIdleri.remove(id);
                              }
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextField(controller: konuController, decoration: const InputDecoration(labelText: "İşlenecek Konu")),
                  TextField(controller: odevController, decoration: const InputDecoration(labelText: "Ödev")),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text("Saat: ${_selectedTime.format(context)}"),
                    trailing: const Icon(Icons.access_time),
                    onTap: () async {
                      final t = await showTimePicker(context: context, initialTime: _selectedTime);
                      if (t != null) setDialogState(() => _selectedTime = t);
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("İptal")),
            ElevatedButton(
              onPressed: () async {
                if (secilenOgrenciIdleri.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Lütfen en az bir öğrenci seçin.")),
                  );
                  return;
                }
                
                final dt = DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day, _selectedTime.hour, _selectedTime.minute);
                final yeniTarihSaatString = dt.toIso8601String();

                final tumDersler = await DatabaseHelper.instance.tumDersleriGetir();
                
                final ayniSaattekiDersler = tumDersler.where((ders) => 
                    ders['tarihSaat'] == yeniTarihSaatString && ders['durum'] != 'İptal').toList();

                if (ayniSaattekiDersler.isNotEmpty) {

                  if (!isGrupDersi) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text("HATA: Bu saatte başka bir ders var! Grup dersi yapmak için yukarıdaki seçeneği açın."),
                          backgroundColor: Colors.redAccent,
                        ),
                      );
                    }
                    return;
                  }
                }


                for (int ogrenciId in secilenOgrenciIdleri) {

                  bool zatenEkli = ayniSaattekiDersler.any((d) => d['ogrenciId'] == ogrenciId);
                  if (zatenEkli) continue;

                  await DatabaseHelper.instance.dersEkle({
                    'ogrenciId': ogrenciId,
                    'tarihSaat': yeniTarihSaatString,
                    'durum': 'Planlandı',
                    'islenenKonu': konuController.text.trim(),
                    'odev': odevController.text.trim(),
                  });
                }
                
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Kaydet"),
            ),
          ],
        ),
      ),
    );

    _fetchLessonsForDay(_selectedDay);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Takvim")),
      body: Column(
        children: [
          TableCalendar(
            locale: 'tr_TR',
            firstDay: DateTime.utc(2022, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
            onDaySelected: (s, f) {
              setState(() { _selectedDay = s; _focusedDay = f; });
              _fetchLessonsForDay(s);
            },
          ),
          const Divider(),
          Expanded(
            child: _dayLessons.isEmpty 
              ? const Center(child: Text("Bu gün için ders yok."))
              : ListView.builder(
                  itemCount: _dayLessons.length,
                  itemBuilder: (context, i) {
                    final d = _dayLessons[i];
                    final t = DateTime.parse(d['tarihSaat']);

                    Color cardColor = Colors.white;
                    if (d['durum'] == 'Tamamlandı') cardColor = Colors.green.shade50;
                    else if (d['durum'] == 'Borçlu') cardColor = Colors.orange.shade50;
                    else if (d['durum'] == 'İptal') cardColor = Colors.red.shade50;

                    return Card(
                      color: cardColor,
                      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      child: ListTile(
                        leading: Text(
                          "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}", 
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        title: Text(d['adSoyad'] ?? "Öğrenci"),
                        subtitle: Text("${d['islenenKonu'] ?? 'Konu yok'} (${d['durum']})"),
                        trailing: Icon(
                          d['durum'] == 'Tamamlandı' 
                              ? Icons.check_circle 
                              : (d['durum'] == 'İptal' ? Icons.cancel : Icons.chevron_right),
                          color: d['durum'] == 'Tamamlandı' 
                              ? Colors.green 
                              : (d['durum'] == 'İptal' ? Colors.red : Colors.grey),
                        ),
                        onTap: () => _showLessonActionSheet(d),
                      ),
                    );
                  },
                ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddLessonDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}