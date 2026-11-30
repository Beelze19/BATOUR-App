import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/tour_cart.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'homestay_screen.dart';
import 'profile_screen.dart';
import 'tour_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final count = context.watch<TourCart>().items.length;
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: const [
          HomeScreen(),
          TourScreen(),
          HomestayScreen(),
          HistoryScreen(),
          ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (i) => setState(() => _i = i),
        destinations: [
          const NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Beranda'),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.map_outlined),
            ),
            label: 'Tour',
          ),
          const NavigationDestination(
              icon: Icon(Icons.bed_outlined), label: 'Homestay'),
          const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), label: 'Pesanan'),
          const NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profil'),
        ],
      ),
    );
  }
}
