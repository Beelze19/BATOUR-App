import 'package:flutter/material.dart';

import 'admin_calendar_screen.dart';
import 'admin_dashboard_screen.dart';
import 'admin_destinations_screen.dart';
import 'admin_homestays_screen.dart';
import 'admin_orders_screen.dart';

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: const [
          AdminDashboardScreen(),
          AdminOrdersScreen(),
          AdminDestinationsScreen(),
          AdminHomestaysScreen(),
          AdminCalendarScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          NavigationDestination(
              icon: Icon(Icons.place_outlined), label: 'Destinasi'),
          NavigationDestination(
              icon: Icon(Icons.bed_outlined), label: 'Homestay'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), label: 'Kalender'),
        ],
      ),
    );
  }
}
