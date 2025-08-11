import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../theme/app_colors.dart';
import '../../services/AttendanceService.dart';

class AttendanceChart extends StatefulWidget {
  const AttendanceChart({super.key});

  @override
  State<AttendanceChart> createState() => _AttendanceChartState();
}

class _AttendanceChartState extends State<AttendanceChart> {
  int selectedTabIndex = 0;
  List<Map<String, dynamic>> weeklyData = [];
  Map<String, int> monthlyData = {'present': 0, 'leave': 0, 'absent': 0};
  bool isLoading = true;
  DateTime currentWeekStart = DateTime.now();

  @override
  void initState() {
    super.initState();
    _setCurrentWeekStart(DateTime.now());
    _loadChartData();
  }

  void _setCurrentWeekStart(DateTime date) {
    final weekday = date.weekday;
    currentWeekStart = date.subtract(Duration(days: weekday - 1));
  }

  Future<void> _loadChartData() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
    });

    try {
      await Future.wait([
        _loadWeeklyData(),
        _loadMonthlyData(),
      ]);
    } catch (e) {
      debugPrint('Error loading chart data: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal memuat data grafik: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> _loadWeeklyData() async {
    try {
      List<Map<String, dynamic>> weekly = [];
      final firstAttendanceDate = await AttendanceService.getUserFirstAttendanceDate();

      for (int i = 0; i < 7; i++) {
        final date = currentWeekStart.add(Duration(days: i));
        final dayData = await _getDayAttendanceStatus(date, firstAttendanceDate);

        weekly.add({
          'day': i,
          'date': date,
          'status': dayData['status'],
          'dayName': _getDayName(i),
        });
      }

      if (mounted) {
        setState(() {
          weeklyData = weekly;
        });
      }
    } catch (e) {
      debugPrint('Error loading weekly data: $e');
      rethrow;
    }
  }

  Future<void> _loadMonthlyData() async {
    try {
      final stats = await AttendanceService.getMonthlyStats();
      if (mounted) {
        setState(() {
          monthlyData = stats;
        });
      }
    } catch (e) {
      debugPrint('Error loading monthly data: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getDayAttendanceStatus(DateTime date, DateTime? firstAttendanceDate) async {
    try {
      // Skip future dates
      if (date.isAfter(DateTime.now())) {
        return {'status': -1}; // Future date
      }

      // Handle weekends
      if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
        return {'status': 3}; // Holiday (weekend)
      }

      // Check if user started working on this date
      if (firstAttendanceDate != null) {
        final dateOnly = DateTime(date.year, date.month, date.day);
        final firstAttendanceDateOnly = DateTime(firstAttendanceDate.year, firstAttendanceDate.month, firstAttendanceDate.day);

        if (dateOnly.isBefore(firstAttendanceDateOnly)) {
          return {'status': -1}; // Not started working yet
        }
      } else {
        return {'status': -1}; // Not started working yet
      }

      final userId = AttendanceService.getCurrentUserId();
      if (userId == null) return {'status': 0};

      // Check attendance
      final attendanceResponse = await AttendanceService.getAttendanceByDate(date);
      if (attendanceResponse.isNotEmpty) {
        final hasCheckIn = attendanceResponse.any((record) => record['type'] == 'check_in');
        if (hasCheckIn) {
          return {'status': 1}; // Present
        }
      }

      // Check if there's an approved leave
      final leaveResponse = await AttendanceService.getLeaveByDate(date);
      if (leaveResponse.isNotEmpty) {
        return {'status': 2}; // Leave
      }

      return {'status': 0}; // Absent
    } catch (e) {
      debugPrint('Error getting day attendance status: $e');
      return {'status': 0};
    }
  }

  String _getDayName(int day) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    return days[day];
  }

  void _previousWeek() {
    setState(() {
      currentWeekStart = currentWeekStart.subtract(const Duration(days: 7));
    });
    _loadWeeklyData();
  }

  void _nextWeek() {
    // Prevent navigation to future weeks
    final nextWeekStart = currentWeekStart.add(const Duration(days: 7));
    final today = DateTime.now();
    if (nextWeekStart.isAfter(today)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tidak dapat melihat minggu yang akan datang'),
            backgroundColor: AppColors.warning,
          ),
        );
      }
      return;
    }

    setState(() {
      currentWeekStart = nextWeekStart;
    });
    _loadWeeklyData();
  }

  String _getWeekRangeString() {
    final endOfWeek = currentWeekStart.add(const Duration(days: 6));
    final startDay = currentWeekStart.day.toString().padLeft(2, '0');
    final startMonth = currentWeekStart.month.toString().padLeft(2, '0');
    final endDay = endOfWeek.day.toString().padLeft(2, '0');
    final endMonth = endOfWeek.month.toString().padLeft(2, '0');

    if (currentWeekStart.month == endOfWeek.month) {
      return '$startDay-$endDay/$startMonth/${currentWeekStart.year}';
    } else {
      return '$startDay/$startMonth-$endDay/$endMonth/${currentWeekStart.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          if (selectedTabIndex == 0) _buildWeekNavigation(),
          const SizedBox(height: 20),
          _buildChart(),
          const SizedBox(height: 16),
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Grafik Kehadiran',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTabButton('Minggu', 0),
              _buildTabButton('Bulan', 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWeekNavigation() {
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: _previousWeek,
            icon: const Icon(Icons.chevron_left, color: AppColors.primary),
            tooltip: 'Minggu Sebelumnya',
          ),
          Text(
            _getWeekRangeString(),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          IconButton(
            onPressed: _nextWeek,
            icon: const Icon(Icons.chevron_right, color: AppColors.primary),
            tooltip: 'Minggu Berikutnya',
          ),
        ],
      ),
    );
  }

  Widget _buildChart() {
    if (isLoading) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    return SizedBox(
      height: 200,
      child: selectedTabIndex == 0 ? _buildWeeklyChart() : _buildMonthlyChart(),
    );
  }

  Widget _buildTabButton(String title, int index) {
    final isSelected = selectedTabIndex == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedTabIndex = index;
        });
        if (index == 0) {
          _loadWeeklyData();
        } else {
          _loadMonthlyData();
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: isSelected ? Colors.white : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    if (weeklyData.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada data minggu ini',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    // Create spots for chart
    List<FlSpot> spots = [];
    for (var data in weeklyData) {
      final status = data['status'];
      if (status >= 0) { // Only show valid data (not future/not started)
        spots.add(FlSpot(data['day'].toDouble(), status.toDouble()));
      }
    }

    if (spots.isEmpty) {
      return const Center(
        child: Text(
          'Belum ada data kehadiran minggu ini',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1.0,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: AppColors.textSecondary.withOpacity(0.1),
              strokeWidth: 1,
            );
          },
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 30,
              interval: 1.0,
              getTitlesWidget: (double value, TitleMeta meta) {
                const style = TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 12,
                );

                final dayIndex = value.toInt();
                if (dayIndex >= 0 && dayIndex < 7) {
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(_getDayName(dayIndex), style: style),
                  );
                }

                return const SideTitleWidget(
                  axisSide: AxisSide.bottom,
                  child: Text('', style: style),
                );
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 1.0,
              getTitlesWidget: (double value, TitleMeta meta) {
                const style = TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 10,
                );

                switch (value.toInt()) {
                  case 0:
                    return const Text('Tidak', style: style);
                  case 1:
                    return const Text('Hadir', style: style);
                  case 2:
                    return const Text('Izin', style: style);
                  case 3:
                    return const Text('Libur', style: style);
                  default:
                    return const Text('', style: style);
                }
              },
              reservedSize: 32,
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        minX: 0.0,
        maxX: 6.0,
        minY: 0.0,
        maxY: 3.5,
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            gradient: LinearGradient(
              colors: [
                AppColors.primary.withOpacity(0.8),
                AppColors.primary,
              ],
            ),
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (spot, percent, barData, index) {
                Color color;
                switch (spot.y.toInt()) {
                  case 0:
                    color = AppColors.error;
                    break;
                  case 1:
                    color = AppColors.success;
                    break;
                  case 2:
                    color = AppColors.warning;
                    break;
                  case 3:
                    color = Colors.grey[400]!;
                    break;
                  default:
                    color = AppColors.primary;
                }
                return FlDotCirclePainter(
                  radius: 4,
                  color: color,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                );
              },
            ),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                colors: [
                  AppColors.primary.withOpacity(0.1),
                  AppColors.primary.withOpacity(0.05),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart() {
    final maxY = [
      monthlyData['present']!.toDouble(),
      monthlyData['leave']!.toDouble(),
      monthlyData['absent']!.toDouble()
    ].reduce((a, b) => a > b ? a : b);

    final chartMaxY = maxY > 0 ? maxY + 2.0 : 5.0;

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: chartMaxY,
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            tooltipBgColor: AppColors.textPrimary,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              String label;
              switch (groupIndex) {
                case 0:
                  label = 'Hadir';
                  break;
                case 1:
                  label = 'Izin';
                  break;
                case 2:
                  label = 'Tidak Hadir';
                  break;
                default:
                  label = '';
              }
              return BarTooltipItem(
                '$label\n${rod.toY.round()} hari',
                const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              );
            },
          ),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (double value, TitleMeta meta) {
                const style = TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                );

                switch (value.toInt()) {
                  case 0:
                    return const SideTitleWidget(
                      axisSide: AxisSide.bottom,
                      child: Text('Hadir', style: style),
                    );
                  case 1:
                    return const SideTitleWidget(
                      axisSide: AxisSide.bottom,
                      child: Text('Izin', style: style),
                    );
                  case 2:
                    return const SideTitleWidget(
                      axisSide: AxisSide.bottom,
                      child: Text('T. Hadir', style: style),
                    );
                  default:
                    return const SideTitleWidget(
                      axisSide: AxisSide.bottom,
                      child: Text('', style: style),
                    );
                }
              },
              reservedSize: 38,
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              interval: chartMaxY > 10 ? 5.0 : 1.0,
              getTitlesWidget: (double value, TitleMeta meta) {
                const style = TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                  fontSize: 10,
                );
                return Text(value.toInt().toString(), style: style);
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        barGroups: [
          BarChartGroupData(
            x: 0,
            barRods: [
              BarChartRodData(
                toY: monthlyData['present']!.toDouble(),
                color: AppColors.success,
                width: 40,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          ),
          BarChartGroupData(
            x: 1,
            barRods: [
              BarChartRodData(
                toY: monthlyData['leave']!.toDouble(),
                color: AppColors.warning,
                width: 40,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          ),
          BarChartGroupData(
            x: 2,
            barRods: [
              BarChartRodData(
                toY: monthlyData['absent']!.toDouble(),
                color: AppColors.error,
                width: 40,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          ),
        ],
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: chartMaxY > 10 ? 5.0 : 1.0,
          getDrawingHorizontalLine: (value) {
            return FlLine(
              color: AppColors.textSecondary.withOpacity(0.1),
              strokeWidth: 1,
            );
          },
        ),
      ),
    );
  }

  Widget _buildLegend() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildLegendItem('Hadir', AppColors.success),
        _buildLegendItem('Izin', AppColors.warning),
        _buildLegendItem('Tidak Hadir', AppColors.error),
        _buildLegendItem('Libur', Colors.grey[400]!),
      ],
    );
  }

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}