// ignore_for_file: must_be_immutable

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/data_controller.dart';
import '../../booking_history/view/my_bookings_screen.dart';
import '../nav_tabs/cargo_tab.dart';
import '../nav_tabs/home_tab.dart';
import '../nav_tabs/more_tab.dart';

/// FR-HOM-009. The four tabs of the app: Home, My trips, Cargo and More.
class BottomNavScreen extends StatefulWidget {
  BottomNavScreen({this.fromDetails = false, super.key});

  /// Opens on My trips, after a booking.
  final bool? fromDetails;

  @override
  State<BottomNavScreen> createState() => _BottomNavScreenState();
}

class _BottomNavScreenState extends State<BottomNavScreen> {
  final DataController dataController = Get.put(DataController());

  int _index = 0;
  final _homeKey = GlobalKey<HomeTabState>();

  @override
  void initState() {
    super.initState();
    dataController.loadMyData();
    if (widget.fromDetails ?? false) _index = 1;
  }

  void _open(int index) {
    if (index != _index) HapticFeedback.selectionClick();
    setState(() => _index = index);
  }

  static const _tabs = [
    ('nav.home', Icons.home_outlined, Icons.home_rounded),
    ('nav.myTrips', Icons.work_outline_rounded, Icons.work_rounded),
    ('nav.cargo', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
    ('nav.more', Icons.more_horiz_rounded, Icons.more_horiz_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop && _index != 0) _open(0);
      },
      child: Scaffold(
        backgroundColor: Sp.canvas,
        body: IndexedStack(
          index: _index,
          children: [
            HomeTab(key: _homeKey, onOpenTab: _open),
            const BookingScreen(),
            const CargoTab(),
            MoreTab(onOpenTab: _open),
          ],
        ),
        bottomNavigationBar: _bar(),
      ),
    );
  }

  Widget _bar() => Container(
        decoration: const BoxDecoration(
          color: Sp.surface,
          border: Border(top: BorderSide(color: Sp.line)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                for (var i = 0; i < _tabs.length; i++)
                  Expanded(child: _item(i)),
              ],
            ),
          ),
        ),
      );

  Widget _item(int i) {
    final on = _index == i;
    final tab = _tabs[i];
    return InkWell(
      onTap: () => _open(i),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            decoration: BoxDecoration(
              color: on ? Sp.blueTint : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Icon(on ? tab.$3 : tab.$2,
                size: 22, color: on ? Sp.blue : Sp.muted),
          ),
          const SizedBox(height: 3),
          Text(tab.$1.tr,
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                  color: on ? Sp.blue : Sp.muted)),
        ],
      ),
    );
  }
}
