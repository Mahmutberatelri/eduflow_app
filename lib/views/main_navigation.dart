import 'package:flutter/material.dart';

import 'home/home_view.dart';
import 'calendar/calendar_view.dart';
import 'students/students_view.dart';
import 'finance/finance_view.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // const ifadelerini kaldırarak dinamik yenilenmeye izin verdik
  final List<Widget> _pages = [
    HomeView(),
    CalendarView(),
    StudentsView(),
    FinanceView(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.blue[900],
        unselectedItemColor: Colors.grey,
        showUnselectedLabels: true,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard_rounded), label: "Özet"),
          BottomNavigationBarItem(icon: Icon(Icons.calendar_month_rounded), label: "Takvim"),
          BottomNavigationBarItem(icon: Icon(Icons.group_rounded), label: "Öğrenciler"),
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet_rounded), label: "Finans"),
        ],
      ),
    );
  }
}