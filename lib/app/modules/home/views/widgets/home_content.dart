import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../services/AttendanceService.dart';
import '../../services/auth_services.dart';
import 'AttendanceChart.dart';

class HomeContent extends StatefulWidget {
  final String currentTime;
  final VoidCallback onAttendancePressed;

  const HomeContent({
    super.key,
    required this.currentTime,
    required this.onAttendancePressed,
  });

  @override
  State<HomeContent> createState() => HomeContentState();
}

class HomeContentState extends State<HomeContent> {
  bool isCheckedIn = false;
  bool hasCheckedOut = false;
  bool hasAttendedToday = false;
  String checkInTime = '';
  String checkOutTime = '';
  String workingHours = '0 jam 0 menit';
  bool isLoadingStatus = false;
  Map<String, int> monthlyStats = {'present': 0, 'leave': 0, 'absent': 0};

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  Future<void> _loadInitialData() async {
    await Future.wait([
      _loadTodayAttendance(),
      _loadMonthlyStats(),
    ]);
  }

  Future<void> _loadTodayAttendance() async {
    if (!mounted) return;

    setState(() {
      isLoadingStatus = true;
    });

    try {
      final attendance = await AttendanceService.getTodayAttendance();

      if (mounted) {
        setState(() {
          isCheckedIn = attendance['isCheckedIn'] ?? false;
          hasCheckedOut = attendance['hasCheckedOut'] ?? false;
          hasAttendedToday = attendance['hasAttendedToday'] ?? false;
          checkInTime = attendance['checkInTime'] ?? '';
          checkOutTime = attendance['checkOutTime'] ?? '';
          workingHours = attendance['workingHours'] ?? '0 jam 0 menit';
          isLoadingStatus = false;
        });
      }

      debugPrint('=== HOME CONTENT STATUS ===');
      debugPrint('hasAttendedToday: $hasAttendedToday');
      debugPrint('isCheckedIn: $isCheckedIn');
      debugPrint('hasCheckedOut: $hasCheckedOut');
      debugPrint('===========================');
    } catch (e) {
      if (mounted) {
        setState(() {
          isLoadingStatus = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading attendance: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _loadMonthlyStats() async {
    try {
      final stats = await AttendanceService.getMonthlyStats();
      if (mounted) {
        setState(() {
          monthlyStats = stats;
        });
      }
    } catch (e) {
      debugPrint('Error loading monthly stats: $e');
      if (mounted) {
        setState(() {
          monthlyStats = {'present': 0, 'leave': 0, 'absent': 0};
        });
      }
    }
  }

  Future<void> refreshData() async {
    if (!mounted) return;
    await _loadInitialData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: refreshData,
          color: AppColors.primary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildGreetingHeader(),
                const SizedBox(height: 16),
                const AttendanceChart(),
                const SizedBox(height: 4),
                _buildAttendanceSection(),
                const SizedBox(height: 20),
                _buildTimeInfo(),
                const SizedBox(height: 20),
                _buildQuickStats(),
                const SizedBox(height: 120), // Space for bottom navigation
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildGreetingHeader() {
    final hour = DateTime
        .now()
        .hour;
    final (greeting, icon, iconColor) = _getGreetingData(hour);

    return Row(
      children: [
        Icon(icon, size: 32, color: iconColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                AuthService.userFullName ?? 'User',
                style: const TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        _buildNotificationButton(),
      ],
    );
  }

  (String, IconData, Color) _getGreetingData(int hour) {
    if (hour >= 5 && hour < 12) {
      return ('Selamat Pagi', Icons.wb_sunny, const Color(0xFFFFB800));
    } else if (hour >= 12 && hour < 15) {
      return ('Selamat Siang', Icons.wb_sunny, const Color(0xFFFF6B35));
    } else if (hour >= 15 && hour < 18) {
      return ('Selamat Sore', Icons.wb_sunny_outlined, const Color(0xFFFF8C42));
    } else {
      return ('Selamat Malam', Icons.nights_stay, const Color(0xFF4A90E2));
    }
  }

  Widget _buildNotificationButton() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: const Icon(
        Icons.notifications_outlined,
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildAttendanceSection() {
    if (isLoadingStatus) {
      return _buildLoadingCard();
    }

    if (hasCheckedOut) {
      return _buildCompletedAttendanceCard();
    }

    return _buildAttendanceCard();
  }

  Widget _buildLoadingCard() {
    return Container(
      height: MediaQuery
          .of(context)
          .size
          .height * 0.25,
      decoration: _cardDecoration(),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 16),
            Text(
              'Memuat status absensi...',
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompletedAttendanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _buildSuccessIcon(),
          const SizedBox(height: 16),
          _buildSuccessMessage(),
          const SizedBox(height: 20),
          _buildTimeSummary(),
        ],
      ),
    );
  }

  Widget _buildSuccessIcon() {
    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.check_circle,
        color: AppColors.success,
        size: 40,
      ),
    );
  }

  Widget _buildSuccessMessage() {
    return Column(
      children: [
        const Text(
          'Absensi Hari Ini Selesai',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        const Text(
          'Terima kasih! Anda sudah menyelesaikan absensi untuk hari ini.',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildTimeSummary() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.success.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.success.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildTimeColumn('Masuk', checkInTime),
              _buildTimeColumn('Keluar', checkOutTime),
            ],
          ),
          const SizedBox(height: 14),
          _buildDivider(),
          const SizedBox(height: 14),
          _buildWorkingHours(),
        ],
      ),
    );
  }

  Widget _buildTimeColumn(String label, String time) {
    return Column(
      crossAxisAlignment: label == 'Masuk'
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          time.isEmpty ? '--:--' : time,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      width: double.infinity,
      height: 1,
      color: AppColors.success.withOpacity(0.2),
    );
  }

  Widget _buildWorkingHours() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.access_time_rounded,
          color: AppColors.success,
          size: 18,
        ),
        const SizedBox(width: 8),
        const Text(
          'Total Kerja: ',
          style: TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          workingHours,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          _buildAttendanceHeader(),
          const SizedBox(height: 24),
          _buildAttendanceButton(),
        ],
      ),
    );
  }

  Widget _buildAttendanceHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Absensi Hari Ini',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: _getStatusColor(),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            _getStatusText(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: widget.onAttendancePressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: _getButtonColor(),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 3,
          shadowColor: _getButtonColor().withOpacity(0.3),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(_getButtonIcon(), color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              _getButtonText(),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: AppColors.shadow,
          blurRadius: 12,
          offset: const Offset(0, 4),
          spreadRadius: 1,
        ),
      ],
    );
  }

  Color _getStatusColor() {
    if (isCheckedIn) return AppColors.primary;
    if (hasAttendedToday && !hasCheckedOut) return AppColors.warning;
    return AppColors.error;
  }

  String _getStatusText() {
    if (isCheckedIn) return 'Sedang Kerja';
    if (hasAttendedToday && !hasCheckedOut) return 'Perlu Check Out';
    return 'Belum Absen';
  }

  Color _getButtonColor() {
    return isCheckedIn ? AppColors.error : AppColors.success;
  }

  IconData _getButtonIcon() {
    return isCheckedIn ? Icons.logout_rounded : Icons.login_rounded;
  }

  String _getButtonText() {
    return isCheckedIn ? 'Check Out' : 'Check In';
  }

  Widget _buildTimeInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Waktu Kerja',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildTimeItem(
                  'Masuk',
                  checkInTime.isEmpty ? '--:--' : checkInTime,
                  Icons.login_rounded,
                  AppColors.success,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildTimeItem(
                  'Keluar',
                  checkOutTime.isEmpty ? '--:--' : checkOutTime,
                  Icons.logout_rounded,
                  AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildWorkingHoursCard(),
        ],
      ),
    );
  }

  Widget _buildWorkingHoursCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.access_time_rounded,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 8),
          const Text(
            'Total Kerja: ',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            workingHours,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeItem(String title, String time, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            time,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistik Bulan Ini',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildStatCard(
                  monthlyStats['present'].toString(),
                  'Hadir',
                  AppColors.success,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  monthlyStats['leave'].toString(),
                  'Izin',
                  AppColors.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildStatCard(
                  monthlyStats['absent'].toString(),
                  'Tidak Hadir',
                  AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String value, String label, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(0.2),
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: color,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}