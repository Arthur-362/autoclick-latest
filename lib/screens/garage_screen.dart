import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme.dart';

const garageBrands = [
  'Toyota', 'BMW', 'Volkswagen', 'Hyundai', 'Kia',
  'Nissan', 'Mercedes-Benz', 'Lada', 'Ford', 'Honda',
];

Future<String?> getGarageBrand() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getString('garage_brand');
}

class GarageScreen extends StatefulWidget {
  const GarageScreen({super.key});

  @override
  State<GarageScreen> createState() => _GarageScreenState();
}

class _GarageScreenState extends State<GarageScreen> {
  String? _selected;

  @override
  void initState() {
    super.initState();
    getGarageBrand().then((value) {
      if (mounted) setState(() => _selected = value);
    });
  }

  Future<void> _select(String? brand) async {
    final prefs = await SharedPreferences.getInstance();
    if (brand == null) {
      await prefs.remove('garage_brand');
    } else {
      await prefs.setString('garage_brand', brand);
    }
    setState(() => _selected = brand);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Мой гараж')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Выберите марку своего автомобиля — мы будем подсвечивать подходящие шины, диски и запчасти во всём каталоге.',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 16),
          RadioListTile<String?>(
            value: null,
            groupValue: _selected,
            activeColor: AppColors.accentOrange,
            title: const Text('Без привязки (показывать всё)'),
            onChanged: _select,
          ),
          ...garageBrands.map((b) => RadioListTile<String?>(
                value: b,
                groupValue: _selected,
                activeColor: AppColors.accentOrange,
                title: Text(b),
                onChanged: _select,
              )),
        ],
      ),
    );
  }
}
