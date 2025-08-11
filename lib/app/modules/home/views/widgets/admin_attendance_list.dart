import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../services/AdminService.dart';
import '../../theme/app_colors.dart';

class AdminAttendanceList extends StatefulWidget {
  const AdminAttendanceList({super.key});

  @override
  State<AdminAttendanceList> createState() => _AdminAttendanceListState();
}

class _AdminAttendanceListState extends State<AdminAttendanceList> {
  List<Map<String, dynamic>> _attendanceList = [];
  List<Map<String, dynamic>> _employees = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();
  DateTime? _selectedDate;
  String? _selectedEmployee;
  String _selectedType = 'all';
  int _currentOffset = 0;
  final int _limit = 50;
  bool _hasMoreData = true;

  final List<String> _typeOptions = ['all', 'check_in', 'check_out'];

  @override
  void initState() {
    super.initState();
    // Don't set default date - load all recent data first
    _loadEmployeeList();
    _loadAttendanceData();
    _scrollController.addListener(_onScroll);

    // Debug: Test Supabase connection
    if (kDebugMode) {
      _debugSupabaseConnection();
    }
  }

  Future<void> _debugSupabaseConnection() async {
    try {
      if (kDebugMode) {
        print('=== TESTING SUPABASE CONNECTION ===');

        // Test basic connection
        final testResponse = await AdminService.getAllAttendance(limit: 5, offset: 0);
        print('Test query result: ${testResponse.length} records');

        if (testResponse.isNotEmpty) {
          print('Sample record: ${testResponse.first}');
        }

        print('================================');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Debug connection error: $e');
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMoreData) {
        _loadMoreData();
      }
    }
  }

  Future<void> _loadEmployeeList() async {
    try {
      if (kDebugMode) {
        print('Loading employee list...');
      }

      final employees = await AdminService.getAllEmployees(
        limit: 1000,
        offset: 0,
      );

      if (kDebugMode) {
        print('Loaded ${employees.length} employees');
      }

      if (mounted) {
        setState(() {
          _employees = employees;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading employee list: $e');
      }
    }
  }

  Future<void> _loadAttendanceData({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _currentOffset = 0;
        _hasMoreData = true;
        _isLoading = true;
        _attendanceList.clear();
      });
    }

    try {
      if (kDebugMode) {
        print('Loading attendance data...');
        print('Selected date: $_selectedDate');
        print('Selected employee: $_selectedEmployee');
        print('Selected type: $_selectedType');
        print('Offset: ${refresh ? 0 : _currentOffset}');
      }

      // Prepare date filters
      DateTime? startDate;
      DateTime? endDate;

      if (_selectedDate != null) {
        startDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 0, 0, 0);
        endDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 23, 59, 59);
      }

      final data = await AdminService.getAllAttendance(
        limit: _limit,
        offset: refresh ? 0 : _currentOffset,
        startDate: startDate,
        endDate: endDate,
        employeeId: _selectedEmployee,
        type: _selectedType == 'all' ? null : _selectedType,
      );

      if (kDebugMode) {
        print('Received ${data.length} attendance records');
        if (data.isNotEmpty) {
          print('First record: ${data.first}');
        }
      }

      if (mounted) {
        setState(() {
          if (refresh) {
            _attendanceList = data;
          } else {
            _attendanceList.addAll(data);
          }
          _isLoading = false;
          _hasMoreData = data.length == _limit;
          _currentOffset += data.length;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading attendance data: $e');
      }
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showSnackBar('Error loading attendance data: $e', isError: true);
      }
    }
  }

  Future<void> _loadMoreData() async {
    if (!_hasMoreData || _isLoadingMore) return;

    setState(() {
      _isLoadingMore = true;
    });

    try {
      if (kDebugMode) {
        print('Loading more data at offset: $_currentOffset');
      }

      DateTime? startDate;
      DateTime? endDate;

      if (_selectedDate != null) {
        startDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 0, 0, 0);
        endDate = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day, 23, 59, 59);
      }

      final data = await AdminService.getAllAttendance(
        limit: _limit,
        offset: _currentOffset,
        startDate: startDate,
        endDate: endDate,
        employeeId: _selectedEmployee,
        type: _selectedType == 'all' ? null : _selectedType,
      );

      if (mounted) {
        setState(() {
          _attendanceList.addAll(data);
          _isLoadingMore = false;
          _hasMoreData = data.length == _limit;
          _currentOffset += data.length;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading more data: $e');
      }
      if (mounted) {
        setState(() {
          _isLoadingMore = false;
        });
        _showSnackBar('Error loading more data: $e', isError: true);
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _loadAttendanceData(refresh: true);
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? Colors.red : Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          margin: const EdgeInsets.all(16),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          _buildFilters(),
          _buildQuickStats(),
          Expanded(
            child: _isLoading && _attendanceList.isEmpty
                ? _buildLoadingState()
                : _buildAttendanceList(),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading attendance records...'),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey, width: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Filter Absensi',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              // Debug button (only show in debug mode)
              if (kDebugMode)
                TextButton(
                  onPressed: () async {
                    _showSnackBar('Running debug test...', isError: false);
                    await _debugSupabaseConnection();
                    _showSnackBar('Debug test completed - check console', isError: false);
                  },
                  child: const Text('DEBUG', style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildDateFilter()),
              const SizedBox(width: 8),
              Expanded(child: _buildEmployeeFilter()),
              const SizedBox(width: 8),
              Expanded(child: _buildTypeFilter()),
              const SizedBox(width: 8),
              _buildClearButton(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDateFilter() {
    return InkWell(
      onTap: _selectDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                _selectedDate != null
                    ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                    : 'Semua Tanggal',
                style: const TextStyle(fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployeeFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedEmployee,
          isExpanded: true,
          isDense: true,
          hint: const Text('Semua Karyawan', style: TextStyle(fontSize: 13)),
          items: [
            const DropdownMenuItem<String>(
              value: null,
              child: Text('Semua Karyawan', style: TextStyle(fontSize: 13)),
            ),
            ..._employees.map((employee) {
              final id = employee['id']?.toString();
              final name = employee['full_name']?.toString() ?? 'Unknown';
              if (id == null) return null;
              return DropdownMenuItem<String>(
                value: id,
                child: Text(name, style: const TextStyle(fontSize: 13)),
              );
            }).where((item) => item != null).cast<DropdownMenuItem<String>>(),
          ],
          onChanged: (value) {
            setState(() {
              _selectedEmployee = value;
            });
            _loadAttendanceData(refresh: true);
          },
        ),
      ),
    );
  }

  Widget _buildTypeFilter() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedType,
          isExpanded: true,
          isDense: true,
          items: _typeOptions.map((type) {
            return DropdownMenuItem<String>(
              value: type,
              child: Text(
                type == 'all' ? 'Semua Tipe' :
                type == 'check_in' ? 'Check In' : 'Check Out',
                style: const TextStyle(fontSize: 13),
              ),
            );
          }).toList(),
          onChanged: (value) {
            setState(() {
              _selectedType = value!;
            });
            _loadAttendanceData(refresh: true);
          },
        ),
      ),
    );
  }

  Widget _buildClearButton() {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedDate = null; // Clear date filter to show all data
          _selectedEmployee = null;
          _selectedType = 'all';
        });
        _loadAttendanceData(refresh: true);
      },
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Icon(Icons.clear, size: 16, color: Colors.red.shade600),
      ),
    );
  }

  Widget _buildQuickStats() {
    final checkIns = _attendanceList.where((item) => item['type'] == 'check_in').length;
    final checkOuts = _attendanceList.where((item) => item['type'] == 'check_out').length;
    final uniqueEmployees = _attendanceList.map((item) => item['user_id']).toSet().length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Ringkasan Absensi',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStatItem('Total', _attendanceList.length.toString(), Colors.blue)),
              Expanded(child: _buildStatItem('Check In', checkIns.toString(), Colors.green)),
              Expanded(child: _buildStatItem('Check Out', checkOuts.toString(), Colors.red)),
              Expanded(child: _buildStatItem('Karyawan', uniqueEmployees.toString(), Colors.orange)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String title, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildAttendanceList() {
    if (kDebugMode) {
      print('Building attendance list with ${_attendanceList.length} items');
    }

    if (_attendanceList.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.schedule_outlined, size: 60, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('Tidak ada data absensi', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Coba ubah filter atau periksa koneksi'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => _loadAttendanceData(refresh: true),
              child: const Text('Muat Ulang'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadAttendanceData(refresh: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _attendanceList.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _attendanceList.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final attendance = _attendanceList[index];
          return _buildSimpleAttendanceCard(attendance);
        },
      ),
    );
  }

  Widget _buildSimpleAttendanceCard(Map<String, dynamic> attendance) {
    if (kDebugMode) {
      print('Building card for attendance: $attendance');
    }

    // Safely extract data with null checks
    final user = attendance['users'];
    final type = attendance['type']?.toString() ?? '';
    final createdAtStr = attendance['created_at']?.toString() ?? '';
    final photoUrl = attendance['photo_url']?.toString();
    final attendanceId = attendance['id']?.toString() ?? '';

    // Handle both nested users object and direct user data
    String userName = 'Karyawan Tidak Dikenal';
    String division = 'Divisi Tidak Dikenal';
    String position = 'Posisi Tidak Dikenal';
    String personalNumber = '';

    if (user != null) {
      if (user is Map<String, dynamic>) {
        userName = user['full_name']?.toString() ?? 'Karyawan Tidak Dikenal';
        division = user['division']?.toString() ?? user['department']?.toString() ?? 'Divisi Tidak Dikenal';
        position = user['position']?.toString() ?? 'Posisi Tidak Dikenal';
        personalNumber = user['personal_number']?.toString() ?? '';
      }
    }

    if (createdAtStr.isEmpty) {
      if (kDebugMode) {
        print('Skipping attendance record with empty created_at');
      }
      return const SizedBox.shrink();
    }

    DateTime createdAt;
    try {
      createdAt = DateTime.parse(createdAtStr);
    } catch (e) {
      if (kDebugMode) {
        print('Error parsing date: $createdAtStr, error: $e');
      }
      return const SizedBox.shrink();
    }

    final isCheckIn = type == 'check_in';
    final isLate = isCheckIn && _isLateArrival(createdAt);
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty && isCheckIn;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: isLate ? Border.all(color: Colors.orange, width: 1) : null,
        ),
        child: Row(
          children: [
            // Avatar/Icon
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCheckIn ? Colors.green.shade100 : Colors.red.shade100,
              ),
              child: Icon(
                isCheckIn ? Icons.login : Icons.logout,
                color: isCheckIn ? Colors.green : Colors.red,
                size: 20,
              ),
            ),

            const SizedBox(width: 12),

            // Main Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and Type
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          userName,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isCheckIn ? Colors.green : Colors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isCheckIn ? 'MASUK' : 'KELUAR',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Personal Number (if available)
                  if (personalNumber.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'NIP: $personalNumber',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],

                  // Division and Position
                  Text(
                    '$position • $division',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  ),

                  const SizedBox(height: 6),

                  // Time and Date with Late indicator
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade50,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${createdAt.day}/${createdAt.month}/${createdAt.year}',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                      ),
                      if (isLate) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                          decoration: BoxDecoration(
                            color: Colors.orange,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          child: const Text(
                            'TERLAMBAT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Photo Button (only for check-in with photo)
            if (hasPhoto) ...[
              const SizedBox(width: 8),
              InkWell(
                onTap: () => _showPhotoDialog(photoUrl!, userName),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: const Icon(
                    Icons.photo_camera,
                    size: 18,
                    color: Colors.blue,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  bool _isLateArrival(DateTime checkInTime) {
    final lateThreshold = DateTime(
      checkInTime.year,
      checkInTime.month,
      checkInTime.day,
      9, // 9 AM
      0,
    );
    return checkInTime.isAfter(lateThreshold);
  }

  void _showPhotoDialog(String photoUrl, String employeeName) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Colors.blue,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.photo_camera, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Foto Check-in',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          employeeName,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  ),
                ],
              ),
            ),

            // Photo
            Flexible(
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.7,
                  maxWidth: MediaQuery.of(context).size.width * 0.9,
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                  child: Image.network(
                    photoUrl,
                    fit: BoxFit.contain,
                    width: double.infinity,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return Container(
                        height: 300,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            const Text('Memuat foto...'),
                          ],
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        height: 300,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.error_outline, size: 50, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            const Text('Gagal memuat foto', style: TextStyle(fontSize: 16)),
                            const SizedBox(height: 8),
                            const Text('Foto mungkin tidak tersedia atau rusak',
                                style: TextStyle(fontSize: 12, color: Colors.grey)),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Tutup'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),

            // Footer with close button
            Container(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Tutup'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}