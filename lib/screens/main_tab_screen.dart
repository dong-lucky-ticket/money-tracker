import 'package:flutter/material.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';

import 'home_screen.dart';
import 'report_screen.dart';
import 'settings_screen.dart';
import 'add_record_screen.dart';

class MainTabScreen extends StatefulWidget {
  const MainTabScreen({super.key});

  @override
  State<MainTabScreen> createState() => _MainTabScreenState();
}

class _MainTabScreenState extends State<MainTabScreen> {
  int _currentIndex = 0;
  bool _showScrollToTop = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<HomeScreenState> _homeScreenKey =
      GlobalKey<HomeScreenState>();

  late final List<Widget> _pages = [
    HomeScreen(
      key: _homeScreenKey,
      onOpenDrawer: _openDrawer,
      onScrollToTopVisibilityChanged: _setScrollToTopVisibility,
    ),
    const ReportScreen(),
    const SettingsPageScreen(),
  ];

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _setScrollToTopVisibility(bool isVisible) {
    if (_showScrollToTop == isVisible || !mounted) return;
    setState(() => _showScrollToTop = isVisible);
  }

  Future<void> _openDrawerPage(Widget page) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentIndex != 2,
      onPopInvoked: (didPop) {
        if (!didPop && _currentIndex == 2) {
          setState(() => _currentIndex = 0);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: const Color(0xFFF7F9FC),
        drawer: Drawer(
          width: MediaQuery.sizeOf(context).width,
          elevation: 0,
          shape: const RoundedRectangleBorder(),
          child: SettingsScreen(onOpenPage: _openDrawerPage),
        ),
        body: _pages[_currentIndex],
        floatingActionButton: _currentIndex == 0
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (_showScrollToTop)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: FloatingActionButton.small(
                        heroTag: 'scroll-to-top',
                        tooltip: '滚动到顶部',
                        onPressed: _homeScreenKey.currentState?.scrollToTop,
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xFF4A90E2),
                        elevation: 3,
                        child: const Icon(Icons.vertical_align_top),
                      ),
                    ),
                  FloatingActionButton(
                    heroTag: 'add-record',
                    onPressed: () {
                      Navigator.push<String>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AddRecordScreen(),
                        ),
                      ).then((recordId) {
                        if (recordId != null) {
                          _homeScreenKey.currentState?.showRecord(recordId);
                        }
                      });
                    },
                    backgroundColor: const Color(0xFF4A90E2),
                    elevation: 4,
                    shape: const CircleBorder(),
                    child: const Icon(Icons.add, color: Colors.white, size: 32),
                  ),
                ],
              )
            : null,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        bottomNavigationBar: Container(
          height: 80,
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              const SizedBox(width: 10),
              _buildNavItem(0, MdiIcons.formatListBulleted, '账单'),
              const SizedBox(width: 10),
              _buildNavItem(1, MdiIcons.chartPie, '报表'),
              const SizedBox(width: 10),
              _buildNavItem(2, Icons.person_outline, '我的',
                  activeIcon: Icons.person),
              const SizedBox(width: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label,
      {IconData? activeIcon}) {
    final isActive = _currentIndex == index;
    final color = isActive ? const Color(0xFF4A90E2) : const Color(0xFF9CA3AF);
    final displayIcon = isActive && activeIcon != null ? activeIcon : icon;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _currentIndex = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(displayIcon, size: 24, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
