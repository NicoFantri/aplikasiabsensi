import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class AdminService {
  static final SupabaseClient _client = SupabaseConfig.client;

  // Check if current user is admin
  static bool get isAdmin {
    try {
      final user = _client.auth.currentUser;
      if (user == null) return false;

      final metadata = user.userMetadata;
      final role = metadata?['role'];
      final email = user.email;

      if (kDebugMode) {
        print('Checking admin status - User: ${user.email}, Role: $role');
      }

      final adminEmails = [
        'admin@bri.co.id',
        'hrd@bri.co.id',
        'manager@bri.co.id'
      ];

      final isAdminResult = role == 'admin' || adminEmails.contains(email);

      if (kDebugMode) {
        print('Is admin: $isAdminResult');
      }

      return isAdminResult;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking admin status: $e');
      }
      return false;
    }
  }

  // IMPROVED: Get all leave requests with better error handling and validation
  static Future<List<Map<String, dynamic>>> getAllLeaveRequests({
    int limit = 50,
    int offset = 0,
    String? status,
    String? employeeId,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      if (kDebugMode) {
        print('=== GETTING ALL LEAVE REQUESTS ===');
        print('Limit: $limit, Offset: $offset');
        print('Status filter: $status');
        print('Employee ID: $employeeId');
        print('Date range: $startDate to $endDate');
      }

      // Build the query with proper joins
      var query = _client
          .from('leaves')
          .select('''
          id,
          user_id,
          leave_type,
          start_date,
          end_date,
          reason,
          attachment_url,
          status,
          admin_notes,
          approved_by,
          approved_at,
          created_at,
          updated_at,
          users!inner (
            id,
            full_name,
            email,
            position,
            division,
            personal_number
          )
        ''');

      // Apply filters
      if (status != null && status.isNotEmpty && status != 'all') {
        query = query.eq('status', status);
        if (kDebugMode) {
          print('Applied status filter: $status');
        }
      }

      if (employeeId != null && employeeId.isNotEmpty) {
        query = query.eq('user_id', employeeId);
        if (kDebugMode) {
          print('Applied employee filter: $employeeId');
        }
      }

      if (startDate != null) {
        final startStr = startDate.toIso8601String().split('T')[0];
        query = query.gte('start_date', startStr);
        if (kDebugMode) {
          print('Applied start date filter: $startStr');
        }
      }

      if (endDate != null) {
        final endStr = endDate.toIso8601String().split('T')[0];
        query = query.lte('end_date', endStr);
        if (kDebugMode) {
          print('Applied end date filter: $endStr');
        }
      }

      // Execute query with pagination and ordering
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (kDebugMode) {
        print('Leave requests query executed successfully');
        print('Response length: ${response.length}');
        if (response.isNotEmpty) {
          print('Sample leave ID: ${response.first['id']}');
          print('Sample user data: ${response.first['users']}');
        }
      }

      // Process and validate the data
      List<Map<String, dynamic>> leaveRequests = [];

      for (var leave in response) {
        try {
          // Validate required fields
          if (leave['id'] == null || leave['user_id'] == null) {
            if (kDebugMode) {
              print('Skipping invalid leave record: missing ID or user_id');
            }
            continue;
          }

          // Get user data - handle case where join might fail
          Map<String, dynamic> userData = {};
          if (leave['users'] != null) {
            userData = Map<String, dynamic>.from(leave['users']);
          } else {
            // Fallback: fetch user data separately
            try {
              final userResponse = await _client
                  .from('users')
                  .select(
                  'id, full_name, email, position, division, personal_number')
                  .eq('id', leave['user_id'])
                  .limit(1);

              if (userResponse.isNotEmpty) {
                userData = userResponse.first;
              }
            } catch (userError) {
              if (kDebugMode) {
                print(
                    'Error fetching user data for leave ${leave['id']}: $userError');
              }
              // Set default values if user fetch fails
              userData = {
                'id': leave['user_id'],
                'full_name': 'Unknown Employee',
                'email': 'unknown@example.com',
                'position': 'Unknown',
                'division': 'Unknown',
                'personal_number': 'N/A',
              };
            }
          }

          // Create the processed leave record
          final processedLeave = Map<String, dynamic>.from(leave);
          processedLeave['users'] = userData;

          // Ensure all required fields have default values
          processedLeave['leave_type'] ??= 'personal';
          processedLeave['status'] ??= 'pending';
          processedLeave['reason'] ??= '';
          processedLeave['admin_notes'] ??= '';

          leaveRequests.add(processedLeave);
        } catch (processError) {
          if (kDebugMode) {
            print(
                'Error processing leave record ${leave['id']}: $processError');
          }
          // Continue with next record
          continue;
        }
      }

      if (kDebugMode) {
        print('Processed leave requests: ${leaveRequests.length}');
        print('Sample leave request: ${leaveRequests.isNotEmpty ? leaveRequests
            .first['id'] : 'none'}');
        print('=====================================');
      }

      return leaveRequests;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('ERROR in getAllLeaveRequests: $e');
        print('Stack trace: $stackTrace');
      }

      // Try simpler fallback query
      try {
        if (kDebugMode) {
          print('Trying fallback query for leave requests...');
        }

        var fallbackQuery = _client
            .from('leaves')
            .select('*');

        if (status != null && status.isNotEmpty && status != 'all') {
          fallbackQuery = fallbackQuery.eq('status', status);
        }

        if (employeeId != null && employeeId.isNotEmpty) {
          fallbackQuery = fallbackQuery.eq('user_id', employeeId);
        }

        final fallbackResponse = await fallbackQuery
            .order('created_at', ascending: false)
            .range(offset, offset + limit - 1);

        if (kDebugMode) {
          print(
              'Fallback query successful: ${fallbackResponse.length} records');
        }

        // Enrich with user data separately
        List<Map<String, dynamic>> enrichedLeaves = [];

        for (var leave in fallbackResponse) {
          try {
            final userId = leave['user_id'];
            Map<String, dynamic> userData = {};

            // Get user data
            final userResponse = await _client
                .from('users')
                .select(
                'id, full_name, email, position, division, personal_number')
                .eq('id', userId)
                .limit(1);

            if (userResponse.isNotEmpty) {
              userData = userResponse.first;
            } else {
              userData = {
                'id': userId,
                'full_name': 'Unknown Employee',
                'email': 'unknown@example.com',
                'position': 'Unknown',
                'division': 'Unknown',
                'personal_number': 'N/A',
              };
            }

            // Combine leave with user data
            final enrichedLeave = Map<String, dynamic>.from(leave);
            enrichedLeave['users'] = userData;

            enrichedLeaves.add(enrichedLeave);
          } catch (enrichError) {
            if (kDebugMode) {
              print('Error enriching leave ${leave['id']}: $enrichError');
            }
            // Still add the record without user data
            final enrichedLeave = Map<String, dynamic>.from(leave);
            enrichedLeave['users'] = {
              'id': leave['user_id'] ?? 'unknown',
              'full_name': 'Unknown Employee',
              'email': 'unknown@example.com',
              'position': 'Unknown',
              'division': 'Unknown',
              'personal_number': 'N/A',
            };
            enrichedLeaves.add(enrichedLeave);
          }
        }

        return enrichedLeaves;
      } catch (fallbackError) {
        if (kDebugMode) {
          print('Fallback query also failed: $fallbackError');
        }
        return [];
      }
    }
  }

// IMPROVED: Check if current user is admin with better validation
  static Future<Map<String, bool>> batchUpdateLeaveStatus({
    required List<String> leaveIds,
    required String status,
    String? adminNotes,
  }) async {
    Map<String, bool> results = {};

    for (String leaveId in leaveIds) {
      try {
        final success = await updateLeaveStatus(
          leaveId: leaveId,
          status: status,
          adminNotes: adminNotes,
        );
        results[leaveId] = success;
      } catch (e) {
        if (kDebugMode) {
          print('Error updating leave $leaveId: $e');
        }
        results[leaveId] = false;
      }
    }

    return results;
  }

// NEW: Get leave request details by ID
  static Future<Map<String, dynamic>?> getLeaveRequestById(String leaveId) async {
    try {
      final response = await _client
          .from('leaves')
          .select('''
          *,
          users!inner (
            id,
            full_name,
            email,
            position,
            division,
            personal_number
          )
        ''')
          .eq('id', leaveId)
          .limit(1);

      if (response.isNotEmpty) {
        return response.first;
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave request by ID: $e');
      }
      return null;
    }
  }

// NEW: Get admin approval history
  static Future<List<Map<String, dynamic>>> getAdminApprovalHistory({
    String? adminId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      final currentAdminId = adminId ?? _client.auth.currentUser?.id;
      if (currentAdminId == null) return [];

      final response = await _client
          .from('leaves')
          .select('''
          id,
          status,
          admin_notes,
          approved_at,
          leave_type,
          start_date,
          end_date,
          users!inner (
            full_name,
            email,
            position
          )
        ''')
          .eq('approved_by', currentAdminId)
          .not('approved_at', 'is', null)
          .order('approved_at', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting admin approval history: $e');
      }
      return [];
    }
  }
  // IMPROVED: Update leave request status with better validation
  // FIXED: Update leave request status dengan error handling yang lebih baik
  // FIXED: Update leave request status dengan error handling yang lebih baik
  static Future<bool> updateLeaveStatus({
    required String leaveId,
    required String status,
    String? adminNotes,
  }) async {
    try {
      if (kDebugMode) {
        print('=== UPDATING LEAVE STATUS ===');
        print('Leave ID: $leaveId (type: ${leaveId.runtimeType})');
        print('New Status: $status');
        print('Admin Notes: $adminNotes');
      }

      final adminUser = _client.auth.currentUser;
      if (adminUser == null) {
        throw Exception('No authenticated admin user found');
      }

      // Validate status
      if (!['pending', 'approved', 'rejected'].contains(status.toLowerCase())) {
        throw Exception('Invalid status: $status');
      }

      // Convert leaveId to appropriate type - handle both String and int
      dynamic queryLeaveId;
      if (leaveId is String) {
        // Try to parse as int first, if it fails, use as string
        try {
          queryLeaveId = int.parse(leaveId);
        } catch (e) {
          queryLeaveId = leaveId;
        }
      } else {
        queryLeaveId = leaveId;
      }

      if (kDebugMode) {
        print('Query Leave ID: $queryLeaveId (type: ${queryLeaveId.runtimeType})');
      }

      // Check if leave request exists first
      final existingLeaveResponse = await _client
          .from('leaves')
          .select('id, status, user_id')
          .eq('id', queryLeaveId)
          .limit(1);

      if (existingLeaveResponse.isEmpty) {
        throw Exception('Leave request not found with ID: $leaveId');
      }

      final existingLeave = existingLeaveResponse.first;
      final currentStatus = existingLeave['status'];
      final userId = existingLeave['user_id'];

      if (kDebugMode) {
        print('Found leave request:');
        print('- Current status: $currentStatus');
        print('- User ID: $userId');
        print('- Leave record: $existingLeave');
      }

      // FIXED: Prepare update data - only include columns that exist in the database
      final updateData = <String, dynamic>{
        'status': status.toLowerCase(),
        // Remove 'updated_at' since it doesn't exist in the schema
      };

      // Add admin-specific fields for approved/rejected status
      if (status.toLowerCase() != 'pending') {
        updateData['approved_by'] = adminUser.id;
        updateData['approved_at'] = DateTime.now().toUtc().toIso8601String();

        if (kDebugMode) {
          print('Adding approval fields - Admin ID: ${adminUser.id}');
        }
      } else {
        // If setting back to pending, clear approval fields
        updateData['approved_by'] = null;
        updateData['approved_at'] = null;
      }

      // Add admin notes if provided (only if the column exists)
      if (adminNotes != null && adminNotes.isNotEmpty) {
        // Check if admin_notes column exists before adding
        try {
          // Try to find admin_notes in the existing leave record
          if (existingLeave.containsKey('admin_notes')) {
            updateData['admin_notes'] = adminNotes;
          } else {
            // If column doesn't exist, we can still try to add it
            updateData['admin_notes'] = adminNotes;
          }
        } catch (e) {
          if (kDebugMode) {
            print('Warning: admin_notes column might not exist: $e');
          }
        }
      }

      if (kDebugMode) {
        print('Update data prepared: $updateData');
      }

      // Perform the update with more explicit error handling
      try {
        final updateResponse = await _client
            .from('leaves')
            .update(updateData)
            .eq('id', queryLeaveId)
            .select();

        if (kDebugMode) {
          print('Update response: $updateResponse');
          print('Update response length: ${updateResponse.length}');
        }

        // Check if update was successful by verifying the response
        if (updateResponse.isEmpty) {
          throw Exception('Update operation returned no data - leave request may not exist');
        }

      } catch (updateError) {
        if (kDebugMode) {
          print('Update operation failed: $updateError');
        }

        // FIXED: Try minimal update approach if full update fails
        try {
          if (kDebugMode) {
            print('Trying minimal update approach...');
          }

          // Try with only essential fields that we know exist
          final minimalUpdateData = <String, dynamic>{
            'status': status.toLowerCase(),
          };

          // Only add approved_by and approved_at if not pending
          if (status.toLowerCase() != 'pending') {
            minimalUpdateData['approved_by'] = adminUser.id;
            minimalUpdateData['approved_at'] = DateTime.now().toUtc().toIso8601String();
          }

          await _client
              .from('leaves')
              .update(minimalUpdateData)
              .eq('id', queryLeaveId);

          // If admin notes provided, try to update separately
          if (adminNotes != null && adminNotes.isNotEmpty) {
            try {
              await _client
                  .from('leaves')
                  .update({'admin_notes': adminNotes})
                  .eq('id', queryLeaveId);
            } catch (notesError) {
              if (kDebugMode) {
                print('Could not update admin_notes (column may not exist): $notesError');
              }
              // Continue without admin notes if column doesn't exist
            }
          }

          if (kDebugMode) {
            print('Minimal update successful');
          }
        } catch (alternativeError) {
          if (kDebugMode) {
            print('Alternative update also failed: $alternativeError');
          }
          throw Exception('Failed to update leave status: $updateError');
        }
      }

      // Verify the update was successful
      final verifyResponse = await _client
          .from('leaves')
          .select('id, status, approved_by, approved_at')
          .eq('id', queryLeaveId)
          .limit(1);

      if (verifyResponse.isNotEmpty) {
        final updatedLeave = verifyResponse.first;
        final updatedStatus = updatedLeave['status'];

        if (kDebugMode) {
          print('=== VERIFICATION RESULT ===');
          print('Updated status: $updatedStatus');
          print('Expected status: ${status.toLowerCase()}');
          print('Approved by: ${updatedLeave['approved_by']}');
          print('Approved at: ${updatedLeave['approved_at']}');
          print('===========================');
        }

        if (updatedStatus == status.toLowerCase()) {
          if (kDebugMode) {
            print('✅ Leave status updated successfully');
          }
          return true;
        } else {
          if (kDebugMode) {
            print('❌ Status verification failed - Expected: ${status.toLowerCase()}, Got: $updatedStatus');
          }
          throw Exception('Status update verification failed. Expected: ${status.toLowerCase()}, Got: $updatedStatus');
        }
      } else {
        throw Exception('Cannot verify update - leave request not found after update');
      }

    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ ERROR in updateLeaveStatus: $e');
        print('Stack trace: $stackTrace');
      }

      // Re-throw the exception with more context
      if (e is Exception) {
        rethrow;
      } else {
        throw Exception('Unexpected error updating leave status: $e');
      }
    }
  }

  // IMPROVED: Get leave statistics with better calculations
  static Future<Map<String, dynamic>> getLeaveStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      if (kDebugMode) {
        print('Getting leave statistics from ${start.toIso8601String().split(
            'T')[0]} to ${end.toIso8601String().split('T')[0]}');
      }

      final response = await _client
          .from('leaves')
          .select('status, leave_type, created_at')
          .gte('created_at', start.toIso8601String())
          .lte('created_at', end.toIso8601String());

      final leaves = List<Map<String, dynamic>>.from(response);

      // Calculate statistics
      Map<String, int> statusCount = {
        'pending': 0,
        'approved': 0,
        'rejected': 0
      };
      Map<String, int> typeCount = {
        'sick': 0,
        'personal': 0,
        'annual': 0,
        'emergency': 0
      };

      for (var leave in leaves) {
        final status = leave['status'] as String? ?? 'pending';
        final type = leave['leave_type'] as String? ?? 'personal';

        statusCount[status] = (statusCount[status] ?? 0) + 1;
        typeCount[type] = (typeCount[type] ?? 0) + 1;
      }

      final result = {
        'total': leaves.length,
        'statusBreakdown': statusCount,
        'typeBreakdown': typeCount,
        'period': {
          'start': start.toIso8601String().split('T')[0],
          'end': end.toIso8601String().split('T')[0],
        }
      };

      if (kDebugMode) {
        print('Leave statistics: $result');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave statistics: $e');
      }
      return {
        'total': 0,
        'statusBreakdown': {'pending': 0, 'approved': 0, 'rejected': 0},
        'typeBreakdown': {
          'sick': 0,
          'personal': 0,
          'annual': 0,
          'emergency': 0
        },
        'period': null,
      };
    }
  }

  // IMPROVED: Get pending leave requests count for dashboard
  static Future<int> getPendingLeaveRequestsCount() async {
    try {
      final response = await _client
          .from('leaves')
          .select('id')
          .eq('status', 'pending');

      final count = (response as List).length;

      if (kDebugMode) {
        print('Pending leave requests count: $count');
      }

      return count;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting pending leave requests count: $e');
      }
      return 0;
    }
  }

  // NEW: Get leave requests by employee
  static Future<List<Map<String, dynamic>>> getLeaveRequestsByEmployee({
    required String employeeId,
    int limit = 50,
    int offset = 0,
  }) async {
    return getAllLeaveRequests(
      employeeId: employeeId,
      limit: limit,
      offset: offset,
    );
  }

  // NEW: Get recent leave activity for dashboard
  static Future<List<Map<String, dynamic>>> getRecentLeaveActivity({
    int limit = 5,
  }) async {
    try {
      final response = await _client
          .from('leaves')
          .select('''
            id,
            status,
            leave_type,
            created_at,
            updated_at,
            users!inner (
              full_name,
              email
            )
          ''')
          .order('updated_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting recent leave activity: $e');
      }
      return [];
    }
  }

  // FIXED: Get all employees from users table with attendance summary
  static Future<List<Map<String, dynamic>>> getAllEmployees({
    required int offset,
    String? department,
    required int limit,
    String? searchQuery,
    String? status // Parameter untuk filtering active/inactive berdasarkan apakah pernah absen
  }) async {
    try {
      var query = _client
          .from('users')
          .select(
          'id, full_name, email, position, division, personal_number, created_at');

      if (searchQuery != null && searchQuery.isNotEmpty) {
        query = query.or(
            'full_name.ilike.%$searchQuery%,'
                'email.ilike.%$searchQuery%,'
                'position.ilike.%$searchQuery%,'
                'division.ilike.%$searchQuery%'
        );
      }

      if (department != null && department.isNotEmpty) {
        query = query.eq('division', department);
      }

      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (kDebugMode) {
        print('Raw users data: ${response.length} users found');
        print('Users: ${response.map((u) => u['full_name']).toList()}');
      }

      List<Map<String, dynamic>> employees = [];

      for (var user in response) {
        final userId = user['id'];

        // Check if user has any attendance records
        final attendanceResponse = await _client
            .from('attendances')
            .select('id')
            .eq('user_id', userId)
            .limit(1);

        final hasAttendance = attendanceResponse.isNotEmpty;

        // Determine status based on attendance history
        String userStatus = hasAttendance ? 'active' : 'inactive';

        // Apply status filter AFTER determining status
        if (status != null && status != 'all') {
          if (status == 'active' && !hasAttendance) continue;
          if (status == 'inactive' && hasAttendance) continue;
        }

        // Get today's attendance summary if exists
        final today = DateTime.now();
        final todayString = '${today.year}-${today.month.toString().padLeft(
            2, '0')}-${today.day.toString().padLeft(2, '0')}';

        // Get attendance summary from view (if it exists)
        final summaryResponse = await _client
            .from('admin_attendance_summary')
            .select('*')
            .eq('full_name', user['full_name'] ?? '')
            .eq('date', todayString)
            .limit(1);

        // Get additional attendance stats from today
        int totalCheckIns = 0;
        int totalCheckOuts = 0;
        String? firstCheckIn;
        String? lastCheckOut;

        if (summaryResponse.isNotEmpty) {
          final summary = summaryResponse.first;
          totalCheckIns = summary['check_ins'] as int? ?? 0;
          totalCheckOuts = summary['check_outs'] as int? ?? 0;
          firstCheckIn = summary['first_check_in'] as String?;
          lastCheckOut = summary['last_check_out'] as String?;
        } else {
          // If no summary, get direct attendance data for today
          final todayAttendanceResponse = await _client
              .from('attendances')
              .select('type, created_at')
              .eq('user_id', userId)
              .gte('created_at', '${todayString}T00:00:00')
              .lt('created_at', '${todayString}T23:59:59')
              .order('created_at', ascending: true);

          if (todayAttendanceResponse.isNotEmpty) {
            for (var att in todayAttendanceResponse) {
              if (att['type'] == 'check_in') {
                totalCheckIns++;
                if (firstCheckIn == null) {
                  final checkInTime = DateTime.parse(att['created_at']);
                  firstCheckIn =
                  '${checkInTime.hour.toString().padLeft(2, '0')}:${checkInTime
                      .minute.toString().padLeft(2, '0')}';
                }
              } else if (att['type'] == 'check_out') {
                totalCheckOuts++;
                final checkOutTime = DateTime.parse(att['created_at']);
                lastCheckOut =
                '${checkOutTime.hour.toString().padLeft(2, '0')}:${checkOutTime
                    .minute.toString().padLeft(2, '0')}';
              }
            }
          }
        }

        employees.add({
          'id': user['id'],
          'full_name': user['full_name'] ?? 'Unknown',
          'email': user['email'] ?? 'No Email',
          'position': user['position'] ?? 'No Position',
          'division': user['division'] ?? 'No Division',
          'department': user['division'] ?? 'No Division',
          // Alias untuk division
          'personal_number': user['personal_number'] ?? 'N/A',
          'created_at': user['created_at'],
          'status': userStatus,
          // Set status berdasarkan attendance history
          'total_check_ins': totalCheckIns,
          'total_check_outs': totalCheckOuts,
          'first_check_in': firstCheckIn,
          'last_check_out': lastCheckOut,
        });
      }

      if (kDebugMode) {
        print('Processed employees: ${employees.length}');
        print('Employee statuses: ${employees.map((
            e) => '${e['full_name']}: ${e['status']}').toList()}');
      }

      return employees;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting all employees: $e');
        print('Stack trace: ${StackTrace.current}');
      }
      return [];
    }
  }

  // FIXED: Get employee by ID from users table
  static Future<Map<String, dynamic>?> getEmployeeById(
      String employeeId) async {
    try {
      final response = await _client
          .from('users')
          .select('*')
          .eq('id', employeeId)
          .limit(1);

      if (response.isNotEmpty) {
        final user = response.first;

        // Check if user has any attendance records
        final attendanceResponse = await _client
            .from('attendances')
            .select('id')
            .eq('user_id', employeeId)
            .limit(1);

        final hasAttendance = attendanceResponse.isNotEmpty;

        // Get today's attendance summary if exists
        final today = DateTime.now();
        final todayString = '${today.year}-${today.month.toString().padLeft(
            2, '0')}-${today.day.toString().padLeft(2, '0')}';

        final summaryResponse = await _client
            .from('admin_attendance_summary')
            .select('*')
            .eq('full_name', user['full_name'])
            .eq('date', todayString)
            .limit(1);

        int totalCheckIns = 0;
        int totalCheckOuts = 0;
        String? firstCheckIn;
        String? lastCheckOut;

        if (summaryResponse.isNotEmpty) {
          final summary = summaryResponse.first;
          totalCheckIns = summary['check_ins'] as int? ?? 0;
          totalCheckOuts = summary['check_outs'] as int? ?? 0;
          firstCheckIn = summary['first_check_in'] as String?;
          lastCheckOut = summary['last_check_out'] as String?;
        }

        return {
          'id': user['id'],
          'full_name': user['full_name'],
          'email': user['email'],
          'position': user['position'],
          'division': user['division'],
          'status': hasAttendance ? 'active' : 'inactive',
          'total_check_ins': totalCheckIns,
          'total_check_outs': totalCheckOuts,
          'first_check_in': firstCheckIn,
          'last_check_out': lastCheckOut,
        };
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting employee by ID: $e');
      }
      return null;
    }
  }

  // Get employee by name - for backward compatibility
  static Future<Map<String, dynamic>?> getEmployeeByName(
      String employeeName) async {
    try {
      final response = await _client
          .from('users')
          .select('*')
          .eq('full_name', employeeName)
          .limit(1);

      if (response.isNotEmpty) {
        final user = response.first;
        return await getEmployeeById(user['id']);
      }
      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting employee by name: $e');
      }
      return null;
    }
  }

  // FIXED: Get attendance summary - improved calculation
  static Future<Map<String, dynamic>> getTodayAttendanceSummary() async {
    try {
      final today = DateTime.now();
      final todayString = '${today.year}-${today.month.toString().padLeft(
          2, '0')}-${today.day.toString().padLeft(2, '0')}';

      // Get all users first
      final allUsersResponse = await _client
          .from('users')
          .select('id, full_name')
          .order('created_at', ascending: false);

      final totalEmployees = allUsersResponse.length;

      if (kDebugMode) {
        print('Total employees in database: $totalEmployees');
        print('All users: ${allUsersResponse.map((u) => u['full_name'])
            .toList()}');
      }

      // Get today's attendance data
      final attendanceResponse = await _client
          .from('attendances')
          .select('user_id, type, created_at')
          .gte('created_at', '${todayString}T00:00:00')
          .lt('created_at', '${todayString}T23:59:59');

      if (kDebugMode) {
        print('Today\'s attendance records: ${attendanceResponse.length}');
      }

      // Process attendance data
      Map<String, Map<String, dynamic>> userAttendance = {};
      for (var attendance in attendanceResponse) {
        final userId = attendance['user_id'];
        final type = attendance['type'];

        if (!userAttendance.containsKey(userId)) {
          userAttendance[userId] = {'check_in': false, 'check_out': false};
        }

        if (type == 'check_in') {
          userAttendance[userId]!['check_in'] = true;
        } else if (type == 'check_out') {
          userAttendance[userId]!['check_out'] = true;
        }
      }

      int presentCount = 0;
      int completedCount = 0;
      int stillWorkingCount = 0;

      for (var userData in userAttendance.values) {
        final hasCheckIn = userData['check_in'] as bool;
        final hasCheckOut = userData['check_out'] as bool;

        if (hasCheckIn) {
          presentCount++;
          if (hasCheckOut) {
            completedCount++;
          } else {
            stillWorkingCount++;
          }
        }
      }

      final absentCount = totalEmployees - presentCount;

      final result = {
        'totalEmployees': totalEmployees,
        'presentToday': presentCount,
        'completed': completedCount,
        'stillWorking': stillWorkingCount,
        'absent': absentCount > 0 ? absentCount : 0,
      };

      if (kDebugMode) {
        print('Attendance summary: $result');
      }

      return result;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting today attendance summary: $e');
      }
      return {
        'totalEmployees': 0, 'presentToday': 0, 'completed': 0,
        'stillWorking': 0, 'absent': 0,
      };
    }
  }

  // UPDATED: Get all attendance records - using user ID properly
  static Future<List<Map<String, dynamic>>> getAllAttendance({
    int limit = 50,
    int offset = 0,
    DateTime? startDate,
    DateTime? endDate,
    String? employeeId,
    String? type,
  }) async {
    try {
      if (kDebugMode) {
        print('=== GETTING ALL ATTENDANCE ===');
        print('Limit: $limit, Offset: $offset');
        print('Start Date: $startDate');
        print('End Date: $endDate');
        print('Employee ID: $employeeId');
        print('Type: $type');
      }

      // Build the base query
      var query = _client
          .from('attendances')
          .select('''
          id,
          user_id,
          type,
          photo_url,
          created_at,
          users!inner (
            id,
            full_name,
            email,
            position,
            division,
            personal_number
          )
        ''');

      // Apply filters
      if (startDate != null) {
        final startStr = startDate.toIso8601String();
        query = query.gte('created_at', startStr);
        if (kDebugMode) {
          print('Applied start date filter: $startStr');
        }
      }

      if (endDate != null) {
        final endStr = endDate.toIso8601String();
        query = query.lte('created_at', endStr);
        if (kDebugMode) {
          print('Applied end date filter: $endStr');
        }
      }

      if (employeeId != null && employeeId.isNotEmpty && employeeId != 'null') {
        query = query.eq('user_id', employeeId);
        if (kDebugMode) {
          print('Applied employee filter: $employeeId');
        }
      }

      if (type != null && type.isNotEmpty) {
        query = query.eq('type', type);
        if (kDebugMode) {
          print('Applied type filter: $type');
        }
      }

      // Execute query with pagination and ordering
      final response = await query
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      if (kDebugMode) {
        print('Query executed successfully');
        print('Response length: ${response.length}');
        if (response.isNotEmpty) {
          print('First record: ${response.first}');
          print('Sample user data: ${response.first['users']}');
        }
      }

      // Convert response to List<Map<String, dynamic>>
      final attendanceList = List<Map<String, dynamic>>.from(response);

      if (kDebugMode) {
        print('Final attendance list length: ${attendanceList.length}');
        print('===============================');
      }

      return attendanceList;
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('ERROR in getAllAttendance: $e');
        print('Stack trace: $stackTrace');
      }

      // Try simpler query if the complex one fails
      try {
        if (kDebugMode) {
          print('Trying simpler query as fallback...');
        }

        var simpleQuery = _client
            .from('attendances')
            .select('*');

        if (startDate != null) {
          simpleQuery =
              simpleQuery.gte('created_at', startDate.toIso8601String());
        }
        if (endDate != null) {
          simpleQuery =
              simpleQuery.lte('created_at', endDate.toIso8601String());
        }
        if (employeeId != null && employeeId.isNotEmpty) {
          simpleQuery = simpleQuery.eq('user_id', employeeId);
        }
        if (type != null) {
          simpleQuery = simpleQuery.eq('type', type);
        }

        final simpleResponse = await simpleQuery
            .order('created_at', ascending: false)
            .range(offset, offset + limit - 1);

        if (kDebugMode) {
          print('Simple query successful: ${simpleResponse.length} records');
        }

        // For each attendance record, get user data separately
        List<Map<String, dynamic>> enrichedData = [];

        for (var attendance in simpleResponse) {
          final userId = attendance['user_id'];

          // Get user data
          try {
            final userResponse = await _client
                .from('users')
                .select(
                'id, full_name, email, position, division, personal_number')
                .eq('id', userId)
                .limit(1);

            Map<String, dynamic> userData = {};
            if (userResponse.isNotEmpty) {
              userData = userResponse.first;
            }

            // Combine attendance with user data
            final enrichedRecord = Map<String, dynamic>.from(attendance);
            enrichedRecord['users'] = userData;

            enrichedData.add(enrichedRecord);
          } catch (userError) {
            if (kDebugMode) {
              print('Error getting user data for $userId: $userError');
            }
            // Still add the record without user data
            final enrichedRecord = Map<String, dynamic>.from(attendance);
            enrichedRecord['users'] = {};
            enrichedData.add(enrichedRecord);
          }
        }

        if (kDebugMode) {
          print('Enriched data length: ${enrichedData.length}');
        }

        return enrichedData;
      } catch (fallbackError) {
        if (kDebugMode) {
          print('Fallback query also failed: $fallbackError');
        }
        return [];
      }
    }
  }

  // FIXED: Get department statistics
  static Future<Map<String, dynamic>> getDepartmentStats() async {
    try {
      // Get all users grouped by division
      final allUsersResponse = await _client
          .from('users')
          .select('division, full_name, id');

      // Group all employees by division
      Map<String, Set<String>> allEmployeesByDivision = {};
      for (var user in allUsersResponse) {
        final division = user['division'] ?? 'Unknown';
        if (!allEmployeesByDivision.containsKey(division)) {
          allEmployeesByDivision[division] = <String>{};
        }
        allEmployeesByDivision[division]!.add(user['id']);
      }

      final today = DateTime.now();
      final todayString = '${today.year}-${today.month.toString().padLeft(
          2, '0')}-${today.day.toString().padLeft(2, '0')}';

      // Get today's attendance data
      final todayAttendanceResponse = await _client
          .from('attendances')
          .select('''
            user_id,
            type,
            users (
              division
            )
          ''')
          .eq('type', 'check_in')
          .gte('created_at', '${todayString}T00:00:00')
          .lt('created_at', '${todayString}T23:59:59');

      // Count present employees by division
      Map<String, Set<String>> presentEmployeesByDivision = {};
      for (var attendance in todayAttendanceResponse) {
        final userId = attendance['user_id'];
        final userInfo = attendance['users'] as Map<String, dynamic>?;
        final division = userInfo?['division'] ?? 'Unknown';

        if (!presentEmployeesByDivision.containsKey(division)) {
          presentEmployeesByDivision[division] = <String>{};
        }
        presentEmployeesByDivision[division]!.add(userId);
      }

      // Build division stats
      Map<String, Map<String, int>> divisionStats = {};
      for (var division in allEmployeesByDivision.keys) {
        final totalEmployees = allEmployeesByDivision[division]!.length;
        final presentEmployees = presentEmployeesByDivision[division]?.length ??
            0;

        divisionStats[division] = {
          'total': totalEmployees,
          'present': presentEmployees
        };
      }

      if (kDebugMode) {
        print('Division stats result: $divisionStats');
      }

      return {'divisionStats': divisionStats};
    } catch (e) {
      if (kDebugMode) {
        print('Error getting department stats: $e');
      }
      return {'divisionStats': {}};
    }
  }

  // FIXED: Get late arrivals
  static Future<List<Map<String, dynamic>>> getLateArrivals({
    DateTime? date,
    int workStartHour = 8,
    int workStartMinute = 30,
  }) async {
    try {
      final targetDate = date ?? DateTime.now();
      final dateString = '${targetDate.year}-${targetDate.month.toString()
          .padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
      final workStartTime = DateTime(
          targetDate.year, targetDate.month, targetDate.day, workStartHour,
          workStartMinute);

      // Get all check-ins for the target date
      final response = await _client
          .from('attendances')
          .select('''
            id,
            user_id,
            type,
            created_at,
            users (
              id,
              full_name,
              email,
              position,
              division
            )
          ''')
          .eq('type', 'check_in')
          .gte('created_at', '${dateString}T00:00:00')
          .lt('created_at', '${dateString}T23:59:59');

      List<Map<String, dynamic>> lateArrivals = [];

      for (var attendance in response) {
        final checkInTime = DateTime.parse(attendance['created_at']);

        if (checkInTime.isAfter(workStartTime)) {
          lateArrivals.add({
            'id': attendance['id'],
            'created_at': attendance['created_at'],
            'type': 'check_in',
            'users': attendance['users']
          });
        }
      }

      // Sort by check-in time
      lateArrivals.sort((a, b) => a['created_at'].compareTo(b['created_at']));

      if (kDebugMode) {
        print('Late arrivals found: ${lateArrivals.length} records');
      }

      return lateArrivals;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting late arrivals: $e');
      }
      return [];
    }
  }

  // Get attendance statistics - keep existing implementation
  static Future<Map<String, dynamic>> getAttendanceStats({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      final startString = '${start.year}-${start.month.toString().padLeft(
          2, '0')}-${start.day.toString().padLeft(2, '0')}';
      final endString = '${end.year}-${end.month.toString().padLeft(
          2, '0')}-${end.day.toString().padLeft(2, '0')}';

      if (kDebugMode) {
        print('Getting attendance stats from $startString to $endString');
      }

      final response = await _client
          .from('admin_attendance_summary')
          .select('*')
          .gte('date', startString)
          .lte('date', endString)
          .order('date', ascending: true);

      final summaries = List<Map<String, dynamic>>.from(response);

      if (kDebugMode) {
        print('Attendance stats: ${summaries.length} records found');
      }

      // Group by date and calculate daily trends
      Map<String, Map<String, int>> dailyStats = {};

      for (var summary in summaries) {
        final date = summary['date'] as String;
        final checkIns = summary['check_ins'] as int? ?? 0;
        final checkOuts = summary['check_outs'] as int? ?? 0;

        if (!dailyStats.containsKey(date)) {
          dailyStats[date] = {'present': 0, 'completed': 0};
        }

        if (checkIns > 0) {
          dailyStats[date]!['present'] = dailyStats[date]!['present']! + 1;
        }

        if (checkIns > 0 && checkOuts > 0) {
          dailyStats[date]!['completed'] = dailyStats[date]!['completed']! + 1;
        }
      }

      // Convert to trends format
      List<Map<String, dynamic>> dailyTrends = [];
      dailyStats.forEach((date, data) {
        dailyTrends.add({
          'date': date,
          'present': data['present']!,
          'completed': data['completed']!,
        });
      });

      dailyTrends.sort((a, b) => a['date'].compareTo(b['date']));

      return {
        'dailyTrends': dailyTrends,
        'totalDays': dailyStats.length,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting attendance stats: $e');
      }
      return {'dailyTrends': [], 'totalDays': 0};
    }
  }

  // Export attendance data - keep existing implementation
  static Future<List<Map<String, dynamic>>> exportAttendanceData({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now();

      final startString = '${start.year}-${start.month.toString().padLeft(
          2, '0')}-${start.day.toString().padLeft(2, '0')}';
      final endString = '${end.year}-${end.month.toString().padLeft(
          2, '0')}-${end.day.toString().padLeft(2, '0')}';

      final response = await _client
          .from('admin_attendance_summary')
          .select('*')
          .gte('date', startString)
          .lte('date', endString)
          .order('date', ascending: false);

      if (kDebugMode) {
        print('Exporting attendance data: ${response.length} records');
      }

      // Transform data for export
      List<Map<String, dynamic>> exportData = [];
      for (var summary in response) {
        exportData.add({
          'id': '${summary['full_name']}_${summary['date']}',
          'date': summary['date'],
          'employee_name': summary['full_name'],
          'email': summary['email'],
          'position': summary['position'],
          'division': summary['division'],
          'check_ins': summary['check_ins'],
          'check_outs': summary['check_outs'],
          'first_check_in': summary['first_check_in'],
          'last_check_out': summary['last_check_out'],
          'users': {
            'id': summary['full_name'],
            'full_name': summary['full_name'],
            'email': summary['email'],
            'position': summary['position'],
            'division': summary['division'],
          }
        });
      }

      return exportData;
    } catch (e) {
      if (kDebugMode) {
        print('Error exporting attendance data: $e');
      }
      return [];
    }
  }

  // FIXED: Search employees from users table
  static Future<List<Map<String, dynamic>>> searchEmployees(
      String query) async {
    try {
      var searchQuery = _client
          .from('users')
          .select(
          'id, full_name, email, position, division, personal_number, created_at');

      if (query.isNotEmpty) {
        searchQuery = searchQuery.or(
            'full_name.ilike.%$query%,email.ilike.%$query%,position.ilike.%$query%,division.ilike.%$query%');
      }

      final response = await searchQuery
          .order('created_at', ascending: false)
          .limit(20);

      if (kDebugMode) {
        print('Search employees result: ${response.length} records found');
      }

      // Transform data and get attendance status for each user
      List<Map<String, dynamic>> employees = [];
      for (var user in response) {
        // Check if user has any attendance records
        final attendanceResponse = await _client
            .from('attendances')
            .select('id')
            .eq('user_id', user['id'])
            .eq('type', 'check_in')
            .limit(1);

        final hasAttendance = attendanceResponse.isNotEmpty;

        employees.add({
          'id': user['id'], // Use actual user ID
          'full_name': user['full_name'],
          'email': user['email'],
          'position': user['position'],
          'division': user['division'],
          'status': hasAttendance ? 'active' : 'inactive',
        });
      }

      return employees;
    } catch (e) {
      if (kDebugMode) {
        print('Error searching employees: $e');
      }
      return [];
    }
  }

  // Get employee attendance history - using user ID
  static Future<List<Map<String, dynamic>>> getEmployeeAttendanceHistory({
    required String employeeId,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 100,
  }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now().add(const Duration(days: 1));

      final response = await _client
          .from('attendances')
          .select('id, user_id, type, photo_url, created_at')
          .eq('user_id', employeeId)
          .gte('created_at', start.toIso8601String())
          .lt('created_at', end.toIso8601String())
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting employee attendance history: $e');
      }
      return [];
    }
  }

  // Get attendance summary by employee ID
  static Future<Map<String, dynamic>> getAttendanceSummaryByEmployee(
      String employeeId, {
        DateTime? startDate,
        DateTime? endDate,
      }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 30));
      final end = endDate ?? DateTime.now().add(const Duration(days: 1));

      // Get employee basic info
      final employeeResponse = await _client
          .from('users')
          .select('*')
          .eq('id', employeeId)
          .limit(1);

      Map<String, dynamic>? employee;
      if (employeeResponse.isNotEmpty) {
        employee = employeeResponse.first;
      }

      // Get attendance data
      final attendanceResponse = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', employeeId)
          .gte('created_at', start.toIso8601String())
          .lt('created_at', end.toIso8601String());

      final attendances = List<Map<String, dynamic>>.from(attendanceResponse);

      // Count attendance days (unique days with check-in)
      Set<String> attendanceDates = {};
      for (var attendance in attendances) {
        if (attendance['type'] == 'check_in') {
          final attendanceDate = DateTime.parse(attendance['created_at']);
          final dateString = '${attendanceDate.year}-${attendanceDate.month
              .toString().padLeft(2, '0')}-${attendanceDate.day.toString()
              .padLeft(2, '0')}';
          attendanceDates.add(dateString);
        }
      }

      int attendanceDays = attendanceDates.length;
      int totalAttendanceRecords = attendances.length;

      // Get leave data
      int leaveDays = 0;
      final leaveResponse = await _client
          .from('leaves')
          .select('start_date, end_date, status')
          .eq('user_id', employeeId)
          .eq('status', 'approved')
          .gte('start_date', start.toIso8601String().split('T')[0])
          .lte('end_date', end.toIso8601String().split('T')[0]);

      final leaves = List<Map<String, dynamic>>.from(leaveResponse);

      for (var leave in leaves) {
        final leaveStart = DateTime.parse(leave['start_date']);
        final leaveEnd = DateTime.parse(leave['end_date']);
        leaveDays += leaveEnd
            .difference(leaveStart)
            .inDays + 1;
      }

      return {
        'employee': employee,
        'attendanceDays': attendanceDays,
        'totalAttendanceRecords': totalAttendanceRecords,
        'leaveDays': leaveDays,
        'period': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        }
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting attendance summary by employee: $e');
      }
      return {
        'employee': null,
        'attendanceDays': 0,
        'totalAttendanceRecords': 0,
        'leaveDays': 0,
        'period': null,
      };
    }
  }

  // Get leave summary by employee - using user ID
  static Future<Map<String, dynamic>> getLeaveSummaryByEmployee(
      String employeeId, {
        DateTime? startDate,
        DateTime? endDate,
      }) async {
    try {
      final start = startDate ??
          DateTime.now().subtract(const Duration(days: 365));
      final end = endDate ?? DateTime.now().add(const Duration(days: 1));

      // Get employee info
      final userResponse = await _client
          .from('users')
          .select('id, full_name, email, position, division')
          .eq('id', employeeId)
          .limit(1);

      if (userResponse.isEmpty) {
        return {
          'employee': null,
          'totalLeaves': 0,
          'statusBreakdown': {'pending': 0, 'approved': 0, 'rejected': 0},
          'typeBreakdown': {
            'sick': 0,
            'personal': 0,
            'annual': 0,
            'emergency': 0
          },
          'leaves': [],
          'period': null,
        };
      }

      final user = userResponse.first;

      // Get leave data
      final leaveResponse = await _client
          .from('leaves')
          .select(
          'leave_type, start_date, end_date, status, reason, created_at')
          .eq('user_id', employeeId)
          .gte('created_at', start.toIso8601String())
          .lt('created_at', end.toIso8601String());

      final leaves = List<Map<String, dynamic>>.from(leaveResponse);

      // Group by status and type
      Map<String, int> statusCount = {
        'pending': 0,
        'approved': 0,
        'rejected': 0
      };
      Map<String, int> typeCount = {
        'sick': 0,
        'personal': 0,
        'annual': 0,
        'emergency': 0
      };

      for (var leave in leaves) {
        final status = leave['status'] as String;
        final type = leave['leave_type'] as String;

        statusCount[status] = (statusCount[status] ?? 0) + 1;
        typeCount[type] = (typeCount[type] ?? 0) + 1;
      }

      return {
        'employee': user,
        'totalLeaves': leaves.length,
        'statusBreakdown': statusCount,
        'typeBreakdown': typeCount,
        'leaves': leaves,
        'period': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        }
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave summary by employee: $e');
      }
      return {
        'employee': null,
        'totalLeaves': 0,
        'statusBreakdown': {'pending': 0, 'approved': 0, 'rejected': 0},
        'typeBreakdown': {
          'sick': 0,
          'personal': 0,
          'annual': 0,
          'emergency': 0
        },
        'leaves': [],
        'period': null,
      };
    }
  }
}