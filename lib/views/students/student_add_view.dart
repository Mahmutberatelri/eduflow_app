import 'package:flutter/material.dart';
import '../../helpers/db_helper.dart';

class StudentAddView extends StatefulWidget {
  const StudentAddView({super.key});

  @override
  State<StudentAddView> createState() => _StudentAddViewState();
}

class _StudentAddViewState extends State<StudentAddView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _priceController = TextEditingController();

  void _save() async {
    if (_formKey.currentState!.validate()) {
      await DatabaseHelper.instance.ogrenciEkle({
        'adSoyad': _nameController.text,
        'veliIletisim': _phoneController.text,
        'dersBasiUcret': double.parse(_priceController.text),
        'kayitTarihi': DateTime.now().toIso8601String(),
      });
      if (mounted) Navigator.pop(context, true); // Kayıt başarılı uyarısı gönder ve geri dön
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Yeni Öğrenci")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: "Ad Soyad", border: OutlineInputBorder()),
                validator: (v) => v!.isEmpty ? "Zorunlu alan" : null,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _phoneController,
                decoration: const InputDecoration(labelText: "Veli Telefon", border: OutlineInputBorder()),
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 15),
              TextFormField(
                controller: _priceController,
                decoration: const InputDecoration(labelText: "Ders Başı Ücret (TL)", border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
                validator: (v) => v!.isEmpty ? "Ücret giriniz" : null,
              ),
              const SizedBox(height: 30),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _save,
                  child: const Text("ÖĞRENCİYİ KAYDET"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}