import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../widgets/floating_bottom_dock.dart';
import 'home_screen.dart';
import 'subscriptions_screen.dart';
import 'category_screen.dart';
import 'profile_screen.dart';
import 'nilara_hub_screen.dart';
import '../services/settings_service.dart' as import_settings;

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({Key? key}) : super(key: key);

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _bottomNavIndex = 0;

  @override
  void initState() {
    super.initState();
    import_settings.SettingsService().fetchSettings();
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const SubscriptionsScreen(),
    const CategoryScreen(showBottomCartBar: false),
    const ProfileScreen(),
    const NilaraHubScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          IndexedStack(
            index: _bottomNavIndex,
            children: _screens,
          ),
          // Persistent Floating Bottom UI
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FloatingBottomDock(),
                const SizedBox(height: 12),
                _buildCustomBottomNav(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomBottomNav() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(35),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Expanded(child: _buildNavItem(icon: Icons.home_outlined, selectedIcon: Icons.home, label: "Home", isSelected: _bottomNavIndex == 0, index: 0)),
                Expanded(child: _buildNavItem(icon: Icons.water_drop_outlined, selectedIcon: Icons.water_drop, label: "Subscribe", isSelected: _bottomNavIndex == 1, index: 1)),
                Expanded(child: _buildNavItem(icon: Icons.grid_view_outlined, selectedIcon: Icons.grid_view, label: "Categories", isSelected: _bottomNavIndex == 2, index: 2)),
                Expanded(child: _buildNavItem(icon: Icons.person_outline, selectedIcon: Icons.person, label: "Profile", isSelected: _bottomNavIndex == 3, index: 3)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required IconData selectedIcon,
    required String label,
    required bool isSelected,
    required int index,
  }) {
    return GestureDetector(
      onTap: () => setState(() => _bottomNavIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 64,
        height: 64,
        alignment: Alignment.center,
        color: Colors.transparent,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              color: isSelected ? const Color(0xFF0288D1) : Colors.grey.shade600,
              size: 22,
            ),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.0),
              child: Text(
                label,
                style: GoogleFonts.outfit(
                  fontSize: 10.0,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? const Color(0xFF0288D1) : Colors.grey.shade600,
                ),
                maxLines: 1,
                overflow: TextOverflow.visible,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
