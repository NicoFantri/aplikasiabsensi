import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../services/AttendanceService.dart';

class CalendarContent extends StatefulWidget {
  const CalendarContent({super.key});

  @override
  State<CalendarContent> createState() => _CalendarContentState();
}

class _CalendarContentState extends State<CalendarContent> {
  DateTime _currentDate = DateTime.now();
  String _currentMonth = '';
  Map<int, Map<String, dynamic>> _attendanceMap = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _updateCurrentMonth();
    _loadMonthlyAttendance();
  }

  void _updateCurrentMonth() {
    final months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];

    _currentMonth = '${months[_currentDate.month - 1]} ${_currentDate.year}';
  }

  Future<void> _loadMonthlyAttendance() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final attendanceData = await AttendanceService.getMonthlyAttendanceData(_currentDate);

      setState(() {
        _attendanceMap = attendanceData;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading monthly attendance: $e');
      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error memuat data kehadiran: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kalender Absensi',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: _isLoading ? _buildLoadingView() : _buildCalendarView(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primary),
          SizedBox(height: 16),
          Text(
            'Memuat data kehadiran...',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarView() {
    return Column(
      children: [
        // Calendar Header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            IconButton(
              onPressed: _previousMonth,
              icon: const Icon(Icons.chevron_left, color: AppColors.primary),
            ),
            Text(
              _currentMonth,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            IconButton(
              onPressed: _nextMonth,
              icon: const Icon(Icons.chevron_right, color: AppColors.primary),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // Days of week
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab']
              .map((day) => Text(
            day,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              // PERBAIKAN: Highlight weekend di header
              color: (day == 'Sab' || day == 'Min')
                  ? AppColors.error.withOpacity(0.7)
                  : AppColors.textSecondary,
            ),
          ))
              .toList(),
        ),
        const SizedBox(height: 16),

        // Calendar Grid
        Expanded(
          child: _buildCalendarGrid(),
        ),

        // Legend - PERBAIKAN: Tambahkan legend untuk weekend
        const SizedBox(height: 20),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 16,
          runSpacing: 8,
          children: [
            _buildLegendItem(AppColors.success, 'Hadir'),
            _buildLegendItem(AppColors.warning, 'Izin'),
            _buildLegendItem(AppColors.error, 'Tidak Hadir'),
            _buildLegendItem(AppColors.primary, 'Hari Ini'),
            _buildLegendItem(Colors.grey[400]!, 'Libur'),
          ],
        ),
      ],
    );
  }

  Widget _buildCalendarGrid() {
    final daysInMonth = DateTime(_currentDate.year, _currentDate.month + 1, 0).day;
    final firstDayOfMonth = DateTime(_currentDate.year, _currentDate.month, 1);
    final firstWeekday = firstDayOfMonth.weekday;

    // Calculate how many empty cells we need at the beginning
    final leadingEmptyCells = firstWeekday == 7 ? 0 : firstWeekday;

    // Total cells needed
    final totalCells = leadingEmptyCells + daysInMonth;

    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        childAspectRatio: 1,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: totalCells,
      itemBuilder: (context, index) {
        if (index < leadingEmptyCells) {
          // Empty cell
          return Container();
        }

        final day = index - leadingEmptyCells + 1;
        final date = DateTime(_currentDate.year, _currentDate.month, day);
        final isToday = _isToday(date);
        final attendanceData = _attendanceMap[day];

        // PERBAIHAN: Check if it's weekend
        final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

        if (attendanceData == null) {
          return Container();
        }

        Color backgroundColor = Colors.transparent;
        Color textColor = AppColors.textPrimary;

        if (isToday) {
          backgroundColor = AppColors.primary;
          textColor = Colors.white;
        } else {
          switch (attendanceData['status']) {
            case 'present':
              backgroundColor = AppColors.success.withOpacity(0.2);
              textColor = AppColors.success;
              break;
            case 'leave':
              backgroundColor = AppColors.warning.withOpacity(0.2);
              textColor = AppColors.warning;
              break;
            case 'absent':
              backgroundColor = AppColors.error.withOpacity(0.2);
              textColor = AppColors.error;
              break;
            case 'weekend':
            // PERBAIKAN: Weekend styling yang lebih jelas
              backgroundColor = Colors.grey[400]!.withOpacity(0.3);
              textColor = Colors.grey[600]!;
              break;
            case 'future':
              backgroundColor = Colors.transparent;
              textColor = AppColors.textSecondary.withOpacity(0.5);
              break;
            case 'not_started':
              backgroundColor = Colors.transparent;
              textColor = AppColors.textSecondary.withOpacity(0.3);
              break;
          }
        }

        return GestureDetector(
          onTap: () => _showDayDetails(day, date, attendanceData, isWeekend),
          child: Container(
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              // PERBAIKAN: Border untuk weekend
              border: isWeekend && !isToday ? Border.all(
                color: Colors.grey[400]!,
                width: 1.5,
              ) : null,
            ),
            child: Center(
              child: Text(
                day.toString(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.normal,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildLegendItem(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color.withOpacity(0.3),
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  void _previousMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month - 1);
      _updateCurrentMonth();
    });
    _loadMonthlyAttendance();
  }

  void _nextMonth() {
    setState(() {
      _currentDate = DateTime(_currentDate.year, _currentDate.month + 1);
      _updateCurrentMonth();
    });
    _loadMonthlyAttendance();
  }

  // PERBAIKAN: Tambahkan parameter isWeekend dan cegah absen di weekend
  void _showDayDetails(int day, DateTime date, Map<String, dynamic> attendanceData, bool isWeekend) {
    String status = 'Tidak Ada Data';
    String checkIn = '-';
    String checkOut = '-';
    String hours = '-';
    String location = '-';
    Color statusColor = AppColors.textSecondary;
    String reason = '';
    bool canCheckIn = false;

    switch (attendanceData['status']) {
      case 'present':
        status = 'Hadir';
        statusColor = AppColors.success;
        checkIn = attendanceData['checkIn'] ?? '-';
        checkOut = attendanceData['checkOut'] ?? '-';
        hours = attendanceData['hours'] ?? '-';
        location = attendanceData['location'] ?? 'Kantor Pusat';
        break;
      case 'leave':
        status = 'Izin';
        statusColor = AppColors.warning;
        location = attendanceData['location'] ?? 'Izin';
        reason = attendanceData['reason'] ?? '';
        break;
      case 'absent':
        status = 'Tidak Hadir';
        statusColor = AppColors.error;
        break;
      case 'weekend':
        status = 'Hari Libur (Weekend)';
        statusColor = Colors.grey[600]!;
        location = 'Weekend';
        break;
      case 'future':
        status = 'Belum Terjadi';
        statusColor = AppColors.textSecondary;
        // PERBAIKAN: Cek apakah bisa check-in (bukan weekend dan hari ini)
        if (_isToday(date) && !isWeekend) {
          canCheckIn = true;
        }
        break;
      case 'not_started':
        status = 'Belum Mulai Kerja';
        statusColor = AppColors.textSecondary;
        location = 'Belum bergabung';
        break;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: statusColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Detail Absensi - $day $_currentMonth',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow('Status', status, statusColor),

            // PERBAIKAN: Tampilkan peringatan untuk weekend
            if (isWeekend) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange[700], size: 16),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Absensi tidak diperlukan pada hari libur',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (attendanceData['status'] == 'present') ...[
              const SizedBox(height: 8),
              _buildDetailRow('Check In', checkIn),
              const SizedBox(height: 8),
              _buildDetailRow('Check Out', checkOut),
              const SizedBox(height: 8),
              _buildDetailRow('Jam Kerja', hours),
              const SizedBox(height: 8),
              _buildDetailRow('Lokasi', location),
            ] else if (attendanceData['status'] == 'leave') ...[
              const SizedBox(height: 8),
              _buildDetailRow('Jenis Izin', location),
              if (reason.isNotEmpty) ...[
                const SizedBox(height: 8),
                _buildDetailRow('Alasan', reason),
              ],
            ] else if (attendanceData['status'] == 'weekend') ...[
              const SizedBox(height: 8),
              _buildDetailRow('Keterangan', location),
            ] else if (attendanceData['status'] == 'not_started') ...[
              const SizedBox(height: 8),
              _buildDetailRow('Keterangan', location),
              const SizedBox(height: 8),
              _buildDetailRow('Info', 'User belum mulai bekerja pada tanggal ini'),
            ],
          ],
        ),
        actions: [
          // PERBAIKAN: Tampilkan tombol absen hanya jika bisa (bukan weekend)
          if (canCheckIn && !isWeekend) ...[
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _showCheckInOption();
              },
              style: TextButton.styleFrom(
                foregroundColor: AppColors.success,
                backgroundColor: AppColors.success.withOpacity(0.1),
              ),
              child: const Text('Check In'),
            ),
          ],
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
            ),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  // TAMBAHAN: Method untuk menampilkan opsi check-in
  void _showCheckInOption() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text('Absensi Hari Ini'),
        content: const Text(
          'Apakah Anda ingin melakukan check-in sekarang?',
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Navigate to attendance/check-in page
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Mengarahkan ke halaman absensi...'),
                  backgroundColor: AppColors.success,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
            ),
            child: const Text('Check In'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, [Color? valueColor]) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 80,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              fontSize: 14,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? AppColors.textPrimary,
              fontSize: 14,
              fontWeight: valueColor != null ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
}