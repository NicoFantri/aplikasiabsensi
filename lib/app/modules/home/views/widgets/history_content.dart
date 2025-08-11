import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import '../../services/AttendanceService.dart';

class HistoryContent extends StatefulWidget {
  const HistoryContent({super.key});

  @override
  State<HistoryContent> createState() => _HistoryContentState();
}

class _HistoryContentState extends State<HistoryContent> {
  List<Map<String, dynamic>> attendanceHistory = [];
  List<Map<String, dynamic>> leaveHistory = [];
  List<Map<String, dynamic>> combinedHistory = [];
  bool isLoading = true;
  String selectedFilter = 'All';
  int currentPage = 0;
  static const int itemsPerPage = 10;
  bool hasMoreData = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Load both attendance and leave history
      final attendanceData = await AttendanceService.getAttendanceHistory(
        limit: 50,
        offset: 0,
      );
      final leaveData = await AttendanceService.getLeaveHistory(
        limit: 50,
        offset: 0,
      );

      // Process attendance data
      List<Map<String, dynamic>> processedAttendance = [];
      Map<String, List<Map<String, dynamic>>> attendanceByDate = {};

      // Group attendance by date
      for (var record in attendanceData) {
        final date = DateTime.parse(record['created_at']);
        final dateKey = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

        if (!attendanceByDate.containsKey(dateKey)) {
          attendanceByDate[dateKey] = [];
        }
        attendanceByDate[dateKey]!.add(record);
      }

      // Process grouped attendance data
      for (var entry in attendanceByDate.entries) {
        final dateStr = entry.key;
        final records = entry.value;

        Map<String, dynamic>? checkInRecord;
        Map<String, dynamic>? checkOutRecord;

        for (var record in records) {
          if (record['type'] == 'check_in' && checkInRecord == null) {
            checkInRecord = record;
          } else if (record['type'] == 'check_out' && checkOutRecord == null) {
            checkOutRecord = record;
          }
        }

        if (checkInRecord != null) {
          final checkInTime = DateTime.parse(checkInRecord['created_at']);
          String checkInStr = '${checkInTime.hour.toString().padLeft(2, '0')}:${checkInTime.minute.toString().padLeft(2, '0')}';

          String checkOutStr = '-';
          String hoursWorked = '0:00';

          if (checkOutRecord != null) {
            final checkOutTime = DateTime.parse(checkOutRecord['created_at']);
            checkOutStr = '${checkOutTime.hour.toString().padLeft(2, '0')}:${checkOutTime.minute.toString().padLeft(2, '0')}';

            final duration = checkOutTime.difference(checkInTime);
            final hours = duration.inHours;
            final minutes = duration.inMinutes % 60;
            hoursWorked = '${hours}:${minutes.toString().padLeft(2, '0')}';
          }

          processedAttendance.add({
            'date': dateStr,
            'checkIn': checkInStr,
            'checkOut': checkOutStr,
            'hours': hoursWorked,
            'status': 'Present',
            'type': 'attendance',
            'location': 'Kantor Pusat',
            'photo_url': checkInRecord['photo_url'],
            'created_at': checkInRecord['created_at'],
          });
        }
      }

      // Process leave data
      List<Map<String, dynamic>> processedLeaves = [];
      for (var leave in leaveData) {
        String leaveTypeStr = _getLeaveTypeString(leave['leave_type']);
        String statusStr = _getLeaveStatusString(leave['status']);

        processedLeaves.add({
          'date': leave['start_date'],
          'checkIn': '-',
          'checkOut': '-',
          'hours': '0:00',
          'status': leave['status'] == 'approved' ? 'Leave' : 'Leave Pending',
          'type': 'leave',
          'location': leaveTypeStr,
          'reason': leave['reason'] ?? '',
          'leave_type': leave['leave_type'],
          'start_date': leave['start_date'],
          'end_date': leave['end_date'],
          'attachment_url': leave['attachment_url'],
          'created_at': leave['created_at'],
        });
      }

      // Combine and sort by date
      List<Map<String, dynamic>> combined = [...processedAttendance, ...processedLeaves];
      combined.sort((a, b) {
        final dateA = DateTime.parse(a['created_at']);
        final dateB = DateTime.parse(b['created_at']);
        return dateB.compareTo(dateA); // Newest first
      });

      setState(() {
        attendanceHistory = processedAttendance;
        leaveHistory = processedLeaves;
        combinedHistory = combined;
        isLoading = false;
      });

    } catch (e) {
      print('Error loading history: $e');
      setState(() {
        isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading history: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _getLeaveTypeString(String leaveType) {
    switch (leaveType) {
      case 'sick':
        return 'Izin Sakit';
      case 'personal':
        return 'Izin Pribadi';
      case 'annual':
        return 'Cuti Tahunan';
      case 'emergency':
        return 'Izin Darurat';
      default:
        return 'Izin';
    }
  }

  String _getLeaveStatusString(String status) {
    switch (status) {
      case 'approved':
        return 'Disetujui';
      case 'pending':
        return 'Menunggu';
      case 'rejected':
        return 'Ditolak';
      default:
        return status;
    }
  }

  List<Map<String, dynamic>> _getFilteredHistory() {
    List<Map<String, dynamic>> filtered = [];

    switch (selectedFilter) {
      case 'Present':
        filtered = combinedHistory.where((item) => item['status'] == 'Present').toList();
        break;
      case 'Leave':
        filtered = combinedHistory.where((item) => item['status'] == 'Leave' || item['status'] == 'Leave Pending').toList();
        break;
      case 'Attendance':
        filtered = combinedHistory.where((item) => item['type'] == 'attendance').toList();
        break;
      case 'All':
      default:
        filtered = combinedHistory;
        break;
    }

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final filteredHistory = _getFilteredHistory();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Riwayat Absensi',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _loadHistory,
                      icon: const Icon(Icons.refresh, color: AppColors.primary),
                      tooltip: 'Refresh',
                    ),
                    IconButton(
                      onPressed: () => _showFilterOptions(context),
                      icon: const Icon(Icons.filter_list, color: AppColors.primary),
                      tooltip: 'Filter',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filteredHistory.length} records found',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (selectedFilter != 'All')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    ),
                    child: Text(
                      'Filter: $selectedFilter',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Expanded(
              child: isLoading
                  ? const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: AppColors.primary),
                    SizedBox(height: 16),
                    Text(
                      'Loading history...',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
                  : filteredHistory.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                onRefresh: _loadHistory,
                color: AppColors.primary,
                child: ListView.builder(
                  itemCount: filteredHistory.length,
                  itemBuilder: (context, index) {
                    final item = filteredHistory[index];
                    return _buildHistoryCard(item);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.history,
            size: 64,
            color: AppColors.textSecondary.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          const Text(
            'No History Found',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your attendance and leave history will appear here',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDate(item['date']),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: _getStatusColor(item['status']),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  _getStatusLabel(item['status']),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (item['type'] == 'attendance') ...[
            Row(
              children: [
                Expanded(
                  child: _buildHistoryTimeItem(
                      'Check In', item['checkIn'], Icons.login),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildHistoryTimeItem(
                      'Check Out', item['checkOut'], Icons.logout),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.schedule, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      'Working Hours: ${item['hours']}',
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      _getLocationIcon(item['status']),
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item['location'],
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ] else if (item['type'] == 'leave') ...[
            // Leave information
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.warning.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.event_note, size: 16, color: AppColors.warning),
                      const SizedBox(width: 8),
                      Text(
                        item['location'], // Leave type
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                  if (item['start_date'] != item['end_date']) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Period: ${_formatDate(item['start_date'])} - ${_formatDate(item['end_date'])}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (item['reason'] != null && item['reason'].isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Reason: ${item['reason']}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => _showAttendanceDetails(context, item),
                icon: const Icon(Icons.visibility, size: 16),
                label: const Text('View Details'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryTimeItem(String label, String time, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                time,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Present':
        return AppColors.success;
      case 'Leave':
        return AppColors.warning;
      case 'Leave Pending':
        return AppColors.textSecondary;
      case 'Absent':
        return AppColors.error;
      default:
        return AppColors.textSecondary;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'Present':
        return 'Hadir';
      case 'Leave':
        return 'Izin';
      case 'Leave Pending':
        return 'Izin (Pending)';
      case 'Absent':
        return 'Tidak Hadir';
      default:
        return status;
    }
  }

  IconData _getLocationIcon(String status) {
    switch (status) {
      case 'Present':
        return Icons.location_on;
      case 'Leave':
      case 'Leave Pending':
        return Icons.assignment;
      case 'Absent':
        return Icons.location_off;
      default:
        return Icons.location_on;
    }
  }

  void _showFilterOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Options',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              _buildFilterOption('All Records', 'All'),
              _buildFilterOption('Attendance Only', 'Attendance'),
              _buildFilterOption('Present Only', 'Present'),
              _buildFilterOption('Leave Only', 'Leave'),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      child: const Text('Apply'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterOption(String title, String filterValue) {
    final isSelected = selectedFilter == filterValue;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () {
          setState(() {
            selectedFilter = filterValue;
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isSelected ? AppColors.primary : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAttendanceDetails(BuildContext context, Map<String, dynamic> item) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          '${item['type'] == 'leave' ? 'Leave' : 'Attendance'} Details - ${_formatDate(item['date'])}',
          style: const TextStyle(fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildDetailRow('Status', _getStatusLabel(item['status'])),
              if (item['type'] == 'attendance') ...[
                _buildDetailRow('Check In', item['checkIn']),
                _buildDetailRow('Check Out', item['checkOut']),
                _buildDetailRow('Working Hours', item['hours']),
                _buildDetailRow('Location', item['location']),
                if (item['photo_url'] != null) ...[
                  const SizedBox(height: 8),
                  const Text(
                    'Check-in Photo:',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      item['photo_url'],
                      width: double.infinity,
                      height: 150,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 150,
                          color: AppColors.surfaceVariant,
                          child: const Center(
                            child: Icon(
                              Icons.error,
                              color: AppColors.error,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ] else if (item['type'] == 'leave') ...[
                _buildDetailRow('Leave Type', item['location']),
                if (item['start_date'] != item['end_date'])
                  _buildDetailRow('Period', '${_formatDate(item['start_date'])} - ${_formatDate(item['end_date'])}'),
                if (item['reason'] != null && item['reason'].isNotEmpty)
                  _buildDetailRow('Reason', item['reason']),
                if (item['attachment_url'] != null) ...[
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () {
                      // TODO: Implement attachment viewer
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Attachment viewer not implemented yet')),
                      );
                    },
                    icon: const Icon(Icons.attachment),
                    label: const Text('View Attachment'),
                  ),
                ],
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
            ),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}