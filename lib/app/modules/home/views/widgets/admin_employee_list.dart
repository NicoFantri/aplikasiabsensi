import 'package:flutter/material.dart';
import '../../services/AdminService.dart';
import '../../theme/app_colors.dart';

class AdminEmployeeList extends StatefulWidget {
  const AdminEmployeeList({super.key});

  @override
  State<AdminEmployeeList> createState() => _AdminEmployeeListState();
}

class _AdminEmployeeListState extends State<AdminEmployeeList> {
  List<Map<String, dynamic>> _employees = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = '';
  String _selectedStatus = 'all';
  int _currentOffset = 0;
  final int _limit = 20;
  bool _hasMoreData = true;

  final TextEditingController _searchController = TextEditingController();
  final List<String> _statusOptions = ['all', 'active', 'inactive'];

  @override
  void initState() {
    super.initState();
    _loadEmployees();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMoreData) {
        _loadMoreData();
      }
    }
  }

  Future<void> _loadEmployees({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _currentOffset = 0;
        _hasMoreData = true;
        _isLoading = true;
      });
    }

    try {
      final data = await AdminService.getAllEmployees(
        limit: _limit,
        offset: refresh ? 0 : _currentOffset,
        searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
        status: _selectedStatus,
      );

      setState(() {
        if (refresh) {
          _employees = data;
        } else {
          _employees.addAll(data);
        }
        _isLoading = false;
        _hasMoreData = data.length == _limit;
        _currentOffset += data.length;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading employees: $e'),
            backgroundColor: Colors.red.shade400,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        );
      }
    }
  }

  Future<void> _loadMoreData() async {
    setState(() {
      _isLoadingMore = true;
    });

    try {
      final data = await AdminService.getAllEmployees(
        limit: _limit,
        offset: _currentOffset,
        searchQuery: _searchQuery.isNotEmpty ? _searchQuery : null,
        status: _selectedStatus,
      );

      setState(() {
        _employees.addAll(data);
        _isLoadingMore = false;
        _hasMoreData = data.length == _limit;
        _currentOffset += data.length;
      });
    } catch (e) {
      setState(() {
        _isLoadingMore = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
    });
    // Debounce search
    Future.delayed(const Duration(milliseconds: 500), () {
      if (_searchQuery == value) {
        _loadEmployees(refresh: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchAndFilters(),
            if (_employees.isNotEmpty) _buildQuickStats(),
            Expanded(child: _buildEmployeeList()),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search employees by name...',
                hintStyle: TextStyle(color: Colors.grey.shade600),
                prefixIcon: Icon(Icons.search, color: Colors.grey.shade600),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                  icon: Icon(Icons.clear, color: Colors.grey.shade600),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedStatus,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down),
                      onChanged: (value) {
                        setState(() {
                          _selectedStatus = value!;
                        });
                        _loadEmployees(refresh: true);
                      },
                      items: _statusOptions.map((status) {
                        String displayText;
                        switch (status) {
                          case 'all':
                            displayText = 'All Status';
                            break;
                          case 'active':
                            displayText = 'ACTIVE (Ever attended)';
                            break;
                          case 'inactive':
                            displayText = 'INACTIVE (Never attended)';
                            break;
                          default:
                            displayText = status.toUpperCase();
                        }
                        return DropdownMenuItem(
                          value: status,
                          child: Text(
                            displayText,
                            style: const TextStyle(fontSize: 14),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Material(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _searchQuery = '';
                      _selectedStatus = 'all';
                    });
                    _searchController.clear();
                    _loadEmployees(refresh: true);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.clear_all, size: 18, color: Colors.grey.shade700),
                        const SizedBox(width: 4),
                        Text(
                          'Clear',
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickStats() {
    final active = _employees.where((emp) => emp['status'] == 'active').length;
    final inactive = _employees.where((emp) => emp['status'] == 'inactive').length;

    return Container(
      margin: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(child: _buildStatCard('Total', _employees.length.toString(), Colors.blue.shade400, Icons.people)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Active', active.toString(), Colors.green.shade400, Icons.check_circle)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('Inactive', inactive.toString(), Colors.orange.shade400, Icons.pause_circle)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'active':
        return Colors.green.shade400;
      case 'inactive':
        return Colors.orange.shade400;
      default:
        return Colors.grey.shade400;
    }
  }

  Widget _buildEmployeeCard(Map<String, dynamic> employee) {
    final fullName = employee['full_name'] as String? ?? 'Unknown';
    final email = employee['email'] as String? ?? 'N/A';
    final position = employee['position'] as String? ?? 'N/A';
    final division = employee['division'] as String? ?? 'N/A';
    final status = employee['status'] as String? ?? 'unknown';
    final personalNumber = employee['personal_number'] as String? ?? 'N/A';

    // Data attendance summary
    final totalCheckIns = employee['total_check_ins'] as int? ?? 0;
    final totalCheckOuts = employee['total_check_outs'] as int? ?? 0;
    final firstCheckIn = employee['first_check_in'] as String?;
    final lastCheckOut = employee['last_check_out'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showEmployeeDetails(employee),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    // Avatar dengan warna status
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_getStatusColor(status).withOpacity(0.8), _getStatusColor(status)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Center(
                        child: Text(
                          fullName.isNotEmpty ? fullName[0].toUpperCase() : '?',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Info Karyawan
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  fullName,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              _buildStatusBadge(status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            position,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            division,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey.shade500,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            email,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue.shade600,
                            ),
                          ),
                          if (personalNumber != 'N/A') ...[
                            const SizedBox(height: 2),
                            Text(
                              'ID: $personalNumber',
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                // Attendance stats
                if (totalCheckIns > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: _buildAttendanceInfo('Check-ins', totalCheckIns.toString(), Icons.login, Colors.green.shade600),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildAttendanceInfo('Check-outs', totalCheckOuts.toString(), Icons.logout, Colors.red.shade600),
                            ),
                          ],
                        ),
                        if (firstCheckIn != null || lastCheckOut != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (firstCheckIn != null)
                                Expanded(
                                  child: Text(
                                    'First: $firstCheckIn',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ),
                              if (lastCheckOut != null)
                                Expanded(
                                  child: Text(
                                    'Last: $lastCheckOut',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAttendanceInfo(String label, String value, IconData icon, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = _getStatusColor(status);
    String displayText;
    switch (status) {
      case 'active':
        displayText = 'ACTIVE';
        break;
      case 'inactive':
        displayText = 'INACTIVE';
        break;
      default:
        displayText = status.toUpperCase();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        displayText,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  void _showEmployeeDetails(Map<String, dynamic> employee) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        maxChildSize: 0.9,
        minChildSize: 0.4,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 20),

              // Employee header
              Row(
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [_getStatusColor(employee['status']).withOpacity(0.8), _getStatusColor(employee['status'])],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Center(
                      child: Text(
                        (employee['full_name'] as String? ?? '?')[0].toUpperCase(),
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          employee['full_name'] ?? 'Unknown',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          employee['position'] ?? 'N/A',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.grey.shade600,
                          ),
                        ),
                        _buildStatusBadge(employee['status']),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Employee details
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    _buildDetailItem('User ID', employee['id'] ?? 'N/A', Icons.badge),
                    _buildDetailItem('Email', employee['email'] ?? 'N/A', Icons.email),
                    _buildDetailItem('Division', employee['division'] ?? 'N/A', Icons.business),
                    _buildDetailItem('Personal Number', employee['personal_number'] ?? 'N/A', Icons.numbers),
                    const SizedBox(height: 20),

                    // Attendance summary
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Today\'s Attendance Summary',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildSummaryItem(
                                  'Total Check-ins',
                                  (employee['total_check_ins'] ?? 0).toString(),
                                  Colors.green.shade600,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildSummaryItem(
                                  'Total Check-outs',
                                  (employee['total_check_outs'] ?? 0).toString(),
                                  Colors.red.shade600,
                                ),
                              ),
                            ],
                          ),
                          if (employee['first_check_in'] != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              'First Check-in: ${employee['first_check_in']}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                          if (employee['last_check_out'] != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Last Check-out: ${employee['last_check_out']}',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailItem(String label, String value, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildEmployeeList() {
    if (_isLoading && _employees.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_employees.isEmpty) {
      return _buildEmptyState();
    }
    return RefreshIndicator(
      onRefresh: () => _loadEmployees(refresh: true),
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _employees.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _employees.length) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildEmployeeCard(_employees[index]);
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 80,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'No employees found',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try adjusting your search or filters',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
          ),
        ],
      ),
    );
  }
}