// Update untuk home_view.dart - Opsional: hapus tombol admin karena admin tidak akan masuk ke home

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import 'widgets/home_content.dart';
import 'widgets/calendar_content.dart';
import 'widgets/history_content.dart';
import 'widgets/profile_content.dart';
import 'widgets/attendance_bottom_sheet.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _navAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<double> _navIconScale;

  int _selectedIndex = 0;
  String _currentTime = '';

  // PERBAIKAN: Menggunakan GlobalKey<HomeContentState> yang spesifik
  final GlobalKey<HomeContentState> _homeContentKey = GlobalKey<HomeContentState>();

  final List<NavItem> _navItems = [
    NavItem(Icons.home_rounded, Icons.home_outlined, 'Home'),
    NavItem(Icons.calendar_month_rounded, Icons.calendar_month_outlined, 'Calendar'),
    NavItem(Icons.history_rounded, Icons.history_outlined, 'History'),
    NavItem(Icons.person_rounded, Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _navAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _navAnimationController,
      curve: Curves.elasticOut,
    ));

    _navIconScale = Tween<double>(
      begin: 1.0,
      end: 1.1,
    ).animate(CurvedAnimation(
      parent: _navAnimationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
    _navAnimationController.forward();
    _updateTime();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _navAnimationController.dispose();
    super.dispose();
  }

  void _updateTime() {
    setState(() {
      final now = DateTime.now();
      _currentTime = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    });

    Future.delayed(const Duration(seconds: 1), _updateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      // HAPUS: AppBar dengan tombol admin karena admin tidak akan masuk ke HomeView
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppColors.backgroundGradient,
        ),
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                HomeContent(
                  key: _homeContentKey,
                  currentTime: _currentTime,
                  onAttendancePressed: _showAttendanceDialog,
                ),
                const CalendarContent(),
                HistoryContent(),
                const ProfileContent(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildModernBottomNavigation(),
    );
  }

  Widget _buildModernBottomNavigation() {
    final screenWidth = MediaQuery.of(context).size.width;
    final navWidth = screenWidth - 32; // Total width minus margins
    final itemWidth = navWidth / 4; // Width per navigation item

    return Container(
      height: 85,
      margin: const EdgeInsets.only(left: 16, right: 16, bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            Colors.white.withOpacity(0.95),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.15),
            blurRadius: 25,
            offset: const Offset(0, 8),
            spreadRadius: 0,
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 3),
            spreadRadius: 0,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: Stack(
          children: [
            // Animated selection indicator
            AnimatedPositioned(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOutCubic,
              left: (_selectedIndex * itemWidth) + (itemWidth - 50) / 2,
              top: 17.5, // Centered vertically (85-50)/2
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOutCubic,
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.primary,
                      AppColors.primary.withOpacity(0.8),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                      spreadRadius: 1,
                    ),
                  ],
                ),
              ),
            ),
            // Navigation items
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: _navItems.asMap().entries.map((entry) {
                int index = entry.key;
                NavItem item = entry.value;
                return _buildNavItem(index, item);
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, NavItem item) {
    final isSelected = _selectedIndex == index;

    return GestureDetector(
      onTap: () => _onNavItemTapped(index),
      child: Container(
        width: (MediaQuery.of(context).size.width - 32) / 4,
        height: 85,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icon with smooth transition
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOutCubic,
              padding: const EdgeInsets.all(2),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (Widget child, Animation<double> animation) {
                  return ScaleTransition(
                    scale: animation,
                    child: child,
                  );
                },
                child: Icon(
                  isSelected ? item.activeIcon : item.inactiveIcon,
                  key: ValueKey('${index}_${isSelected}'),
                  color: isSelected ? Colors.white : AppColors.textSecondary.withOpacity(0.7),
                  size: isSelected ? 24 : 22,
                ),
              ),
            ),
            const SizedBox(height: 2),
            // Label with smooth color transition
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              style: TextStyle(
                fontSize: isSelected ? 10 : 9,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                color: isSelected ? Colors.white : AppColors.textSecondary.withOpacity(0.8),
                letterSpacing: isSelected ? 0.2 : 0.1,
              ),
              child: Text(
                item.label,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onNavItemTapped(int index) {
    if (_selectedIndex != index) {
      HapticFeedback.selectionClick();

      setState(() {
        _selectedIndex = index;
      });

      // Smooth animation replay
      _navAnimationController.reset();
      _navAnimationController.forward();
    }
  }

  void _showAttendanceDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => AttendanceBottomSheet(
        onAttendanceSuccess: _processAttendanceSuccess,
      ),
    );
  }

  // PERBAIKAN: Cara yang benar untuk memanggil refreshData
  void _processAttendanceSuccess() {
    // Refresh data di HomeContent dengan cara yang aman
    final homeContentState = _homeContentKey.currentState;
    if (homeContentState != null) {
      // Panggil refreshData langsung karena homeContentState sudah bertipe HomeContentState
      homeContentState.refreshData();
    }
  }
}

class NavItem {
  final IconData activeIcon;
  final IconData inactiveIcon;
  final String label;

  NavItem(this.activeIcon, this.inactiveIcon, this.label);
}