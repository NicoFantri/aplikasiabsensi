import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../services/AdminService.dart';
import '../../theme/app_colors.dart';

class AdminLeaveRequests extends StatefulWidget {
  const AdminLeaveRequests({super.key});

  @override
  State<AdminLeaveRequests> createState() => _AdminLeaveRequestsState();
}

class _AdminLeaveRequestsState extends State<AdminLeaveRequests> {
  List<Map<String, dynamic>> _leaveRequests = [];
  bool _isLoading = true;
  String _selectedStatus = 'all';
  final List<String> _statusOptions = [
    'all',
    'pending',
    'approved',
    'rejected'
  ];

  @override
  void initState() {
    super.initState();
    _loadLeaveRequests();
  }

  Future<void> _loadLeaveRequests() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final data = await AdminService.getAllLeaveRequests(
        status: _selectedStatus == 'all' ? null : _selectedStatus,
        limit: 100,
      );

      if (mounted) {
        setState(() {
          _leaveRequests = data;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading leave requests: $e');
      }

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        _showMessage('Failed to load requests: $e', Colors.red);
      }
    }
  }

  void _showMessage(String message, Color color) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Column(
        children: [
          _buildHeader(),
          _buildFilterBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final pendingCount = _leaveRequests
        .where((req) => req['status'] == 'pending')
        .length;

    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Row(
        children: [
          Icon(Icons.assignment_outlined, size: 28, color: Colors.blue[600]),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Leave Requests',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Manage employee leave applications',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
          if (pendingCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.orange[100],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$pendingCount pending',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.orange[700],
                ),
              ),
            ),
          const SizedBox(width: 8),
          IconButton(
            onPressed: _loadLeaveRequests,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.white,
      child: Row(
        children: [
          const Text('Filter: ', style: TextStyle(fontWeight: FontWeight.w500)),
          const SizedBox(width: 8),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _statusOptions.map((status) {
                  final isSelected = status == _selectedStatus;
                  final count = status == 'all'
                      ? _leaveRequests.length
                      : _leaveRequests
                      .where((req) => req['status'] == status)
                      .length;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text('${_getStatusName(status)} ($count)'),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          _selectedStatus = status;
                        });
                        _loadLeaveRequests();
                      },
                      backgroundColor: Colors.grey[100],
                      selectedColor: _getStatusColor(status).withOpacity(0.2),
                      checkmarkColor: _getStatusColor(status),
                      labelStyle: TextStyle(
                        color: isSelected ? _getStatusColor(status) : Colors
                            .grey[700],
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight
                            .normal,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading requests...'),
          ],
        ),
      );
    }

    if (_leaveRequests.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            const Text(
              'No leave requests found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            Text(
              _selectedStatus == 'all'
                  ? 'No requests have been submitted yet'
                  : 'No $_selectedStatus requests found',
              style: TextStyle(color: Colors.grey[600]),
            ),
            if (_selectedStatus != 'all') ...[
              const SizedBox(height: 16),
              TextButton(
                onPressed: () {
                  setState(() {
                    _selectedStatus = 'all';
                  });
                  _loadLeaveRequests();
                },
                child: const Text('Show All Requests'),
              ),
            ],
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadLeaveRequests,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _leaveRequests.length,
        itemBuilder: (context, index) {
          return _buildLeaveCard(_leaveRequests[index]);
        },
      ),
    );
  }

  Widget _buildLeaveCard(Map<String, dynamic> request) {
    final user = request['users'] as Map<String, dynamic>? ?? {};
    final status = request['status'] as String? ?? 'pending';
    final leaveType = request['leave_type'] as String? ?? 'personal';
    final startDate = request['start_date'] as String? ?? '';
    final endDate = request['end_date'] as String? ?? '';
    final reason = request['reason'] as String? ?? '';
    final adminNotes = request['admin_notes'] as String?;
    final leaveId = request['id'];

    final userName = user['full_name'] as String? ?? 'Unknown';
    final position = user['position'] as String? ?? '';

    // Debug logging
    if (kDebugMode) {
      print('Leave card data - ID: $leaveId, Status: $status, User: $userName');
      print('User data: $user');
      print('Request data keys: ${request.keys.toList()}');
    }

    int leaveDays = 1;
    if (startDate.isNotEmpty && endDate.isNotEmpty) {
      try {
        final start = DateTime.parse(startDate);
        final end = DateTime.parse(endDate);
        leaveDays = end
            .difference(start)
            .inDays + 1;
      } catch (e) {
        // Keep default value
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _getLeaveTypeColor(leaveType).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        _getLeaveTypeIcon(leaveType),
                        color: _getLeaveTypeColor(leaveType),
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            userName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (position.isNotEmpty)
                            Text(
                              position,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          // Debug info
                          if (kDebugMode) ...[
                            Text(
                              'ID: $leaveId',
                              style: TextStyle(
                                fontSize: 10,
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: _getStatusColor(status),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Leave info
                Row(
                  children: [
                    Expanded(
                      child: _buildInfoItem(
                          'Type', _getLeaveTypeName(leaveType)),
                    ),
                    Expanded(
                      child: _buildInfoItem('Duration',
                          '$leaveDays day${leaveDays > 1 ? 's' : ''}'),
                    ),
                  ],
                ),

                if (startDate.isNotEmpty && endDate.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildInfoItem('Period',
                      '${_formatDate(startDate)} - ${_formatDate(endDate)}'),
                ],

                if (reason.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _buildInfoItem('Reason', reason),
                ],

                // Admin notes for processed requests
                if (adminNotes != null && adminNotes.isNotEmpty &&
                    status != 'pending') ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: _getStatusColor(status).withOpacity(0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Admin Notes:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _getStatusColor(status),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          adminNotes,
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Action buttons for pending requests
          if (status == 'pending')
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: Colors.grey[200]!),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextButton.icon(
                      onPressed: leaveId != null
                          ? () =>
                          _updateLeaveStatus(leaveId, 'rejected', userName)
                          : null,
                      icon: const Icon(Icons.close, size: 16),
                      label: const Text('Reject'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  Container(width: 1, height: 40, color: Colors.grey[200]),
                  Expanded(
                    child: TextButton.icon(
                      onPressed: leaveId != null
                          ? () =>
                          _updateLeaveStatus(leaveId, 'approved', userName)
                          : null,
                      icon: const Icon(Icons.check, size: 16),
                      label: const Text('Approve'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  String _getStatusName(String status) {
    switch (status) {
      case 'all':
        return 'All';
      case 'pending':
        return 'Pending';
      case 'approved':
        return 'Approved';
      case 'rejected':
        return 'Rejected';
      default:
        return status;
    }
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
      case 'all':
        return Colors.orange;
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      default:
        return Colors.blue;
    }
  }

  Color _getLeaveTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'sick':
        return Colors.red;
      case 'annual':
      case 'vacation':
        return Colors.blue;
      case 'personal':
        return Colors.orange;
      case 'emergency':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getLeaveTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'sick':
        return Icons.local_hospital;
      case 'annual':
      case 'vacation':
        return Icons.beach_access;
      case 'personal':
        return Icons.person;
      case 'emergency':
        return Icons.warning;
      default:
        return Icons.event_busy;
    }
  }

  String _getLeaveTypeName(String type) {
    switch (type.toLowerCase()) {
      case 'sick':
        return 'Sick Leave';
      case 'annual':
        return 'Annual Leave';
      case 'vacation':
        return 'Vacation';
      case 'personal':
        return 'Personal Leave';
      case 'emergency':
        return 'Emergency Leave';
      default:
        return 'Leave';
    }
  }

  String _formatDate(String dateStr) {
    try {
      final date = DateTime.parse(dateStr);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateStr;
    }
  }

  // FIXED: _updateLeaveStatus method dengan error handling yang lebih baik
  Future<void> _updateLeaveStatus(dynamic leaveId, String newStatus,
      String employeeName) async {
    if (kDebugMode) {
      print('=== UPDATE LEAVE STATUS ATTEMPT ===');
      print('Leave ID: $leaveId (type: ${leaveId.runtimeType})');
      print('New Status: $newStatus');
      print('Employee: $employeeName');
      print('====================================');
    }

    if (leaveId == null) {
      _showMessage('Error: Leave ID is null', Colors.red);
      return;
    }

    try {
      // Show confirmation dialog with notes input
      final result = await showDialog<Map<String, dynamic>>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          final notesController = TextEditingController();
          bool isProcessing = false;
          String? errorMessage;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text('${newStatus == 'approved'
                    ? 'Approve'
                    : 'Reject'} Request'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${newStatus == 'approved'
                          ? 'Approve'
                          : 'Reject'} leave request from $employeeName?',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: notesController,
                      decoration: InputDecoration(
                        labelText: newStatus == 'approved'
                            ? 'Notes (optional)'
                            : 'Reason for rejection *',
                        border: const OutlineInputBorder(),
                        helperText: newStatus == 'rejected'
                            ? 'Please provide reason'
                            : null,
                        errorText: errorMessage,
                      ),
                      maxLines: 3,
                      enabled: !isProcessing,
                    ),
                    if (isProcessing) ...[
                      const SizedBox(height: 16),
                      const Center(
                        child: CircularProgressIndicator(),
                      ),
                      const SizedBox(height: 8),
                      const Center(
                        child: Text(
                          'Processing request...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ),
                    ],
                    if (errorMessage != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ],
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: isProcessing ? null : () =>
                        Navigator.pop(context, null),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: isProcessing ? null : () async {
                      final notes = notesController.text.trim();

                      if (newStatus == 'rejected' && notes.isEmpty) {
                        setDialogState(() {
                          errorMessage = 'Please provide reason for rejection';
                        });
                        return;
                      }

                      setDialogState(() {
                        isProcessing = true;
                        errorMessage = null;
                      });

                      try {
                        // Convert leaveId to string for consistent handling
                        String leaveIdString = leaveId.toString();

                        if (kDebugMode) {
                          print('Calling AdminService.updateLeaveStatus with:');
                          print('- leaveId: $leaveIdString');
                          print('- status: $newStatus');
                          print('- adminNotes: $notes');
                        }

                        final success = await AdminService.updateLeaveStatus(
                          leaveId: leaveIdString,
                          status: newStatus,
                          adminNotes: notes.isNotEmpty ? notes : null,
                        );

                        if (kDebugMode) {
                          print(
                              'AdminService.updateLeaveStatus result: $success');
                        }

                        if (success) {
                          Navigator.pop(context, {
                            'success': true,
                            'notes': notes,
                            'status': newStatus,
                          });
                        } else {
                          setDialogState(() {
                            isProcessing = false;
                            errorMessage =
                            'Failed to update leave status. Please try again.';
                          });
                        }
                      } catch (e) {
                        if (kDebugMode) {
                          print('Error in dialog update: $e');
                        }
                        setDialogState(() {
                          isProcessing = false;
                          errorMessage = 'Error: ${e.toString().replaceAll(
                              'Exception: ', '')}';
                        });
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: newStatus == 'approved'
                          ? Colors.green
                          : Colors.red,
                      foregroundColor: Colors.white,
                    ),
                    child: isProcessing
                        ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                        : Text(newStatus == 'approved' ? 'Approve' : 'Reject'),
                  ),
                ],
              );
            },
          );
        },
      );

      // Handle dialog result
      if (result == null) return;

      final success = result['success'] as bool? ?? false;

      if (success) {
        _showMessage(
          'Request ${newStatus == 'approved'
              ? 'approved'
              : 'rejected'} successfully',
          newStatus == 'approved' ? Colors.green : Colors.orange,
        );

        // Reload data to reflect changes
        await _loadLeaveRequests();
      } else {
        _showMessage('Failed to update request status', Colors.red);
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('ERROR in _updateLeaveStatus: $e');
        print('Stack trace: $stackTrace');
      }
      _showMessage('Error updating status: ${e.toString().replaceAll(
          'Exception: ', '')}', Colors.red);
    }
  }
}