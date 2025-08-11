import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'supabase_config.dart';

enum AttendanceType { checkIn, checkOut, leave }
enum LeaveType { sick, personal, annual, emergency }

class AttendanceService {
  static final SupabaseClient _client = SupabaseConfig.client;

  // Get current user ID
  static String? getCurrentUserId() {
    return _client.auth.currentUser?.id;
  }

  // Check today's attendance status - COMPLETELY FIXED
  static Future<Map<String, dynamic>> getTodayAttendance() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final response = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', userId)
          .gte('created_at', startOfDay.toIso8601String())
          .lt('created_at', endOfDay.toIso8601String())
          .order('created_at', ascending: true); // Urutkan ascending untuk mendapatkan check-in terlebih dahulu

      final attendances = response as List<dynamic>;

      // Initialize all states
      bool isCheckedIn = false;
      bool hasCheckedOut = false;
      bool hasAttendedToday = false;
      String? checkInTime;
      String? checkOutTime;
      String workingHours = '0 jam 0 menit';

      if (attendances.isNotEmpty) {
        // Find check-in and check-out records
        Map<String, dynamic>? checkInRecord;
        Map<String, dynamic>? checkOutRecord;

        for (var attendance in attendances) {
          if (attendance['type'] == 'check_in' && checkInRecord == null) {
            checkInRecord = attendance;
          } else if (attendance['type'] == 'check_out' && checkOutRecord == null) {
            checkOutRecord = attendance;
          }
        }

        if (checkInRecord != null) {
          hasAttendedToday = true;
          final checkInDateTime = DateTime.parse(checkInRecord['created_at']);
          checkInTime = '${checkInDateTime.hour.toString().padLeft(2, '0')}:${checkInDateTime.minute.toString().padLeft(2, '0')}';

          if (checkOutRecord != null) {
            // User sudah check-in DAN check-out (SELESAI)
            hasCheckedOut = true;
            isCheckedIn = false; // Sudah tidak dalam status kerja

            final checkOutDateTime = DateTime.parse(checkOutRecord['created_at']);
            checkOutTime = '${checkOutDateTime.hour.toString().padLeft(2, '0')}:${checkOutDateTime.minute.toString().padLeft(2, '0')}';

            // Hitung total jam kerja
            final duration = checkOutDateTime.difference(checkInDateTime);
            final hours = duration.inHours;
            final minutes = duration.inMinutes % 60;
            workingHours = '$hours jam $minutes menit';
          } else {
            // User sudah check-in tapi BELUM check-out (SEDANG KERJA)
            isCheckedIn = true;
            hasCheckedOut = false;

            // Hitung jam kerja sampai sekarang
            final now = DateTime.now();
            final duration = now.difference(checkInDateTime);
            final hours = duration.inHours;
            final minutes = duration.inMinutes % 60;
            workingHours = '$hours jam $minutes menit';
          }
        }
      }

      if (kDebugMode) {
        print('=== ATTENDANCE STATUS DEBUG ===');
        print('hasAttendedToday: $hasAttendedToday');
        print('isCheckedIn: $isCheckedIn');
        print('hasCheckedOut: $hasCheckedOut');
        print('checkInTime: $checkInTime');
        print('checkOutTime: $checkOutTime');
        print('workingHours: $workingHours');
        print('===============================');
      }

      return {
        'isCheckedIn': isCheckedIn,
        'hasCheckedOut': hasCheckedOut,
        'hasAttendedToday': hasAttendedToday,
        'checkInTime': checkInTime ?? '',
        'checkOutTime': checkOutTime ?? '',
        'workingHours': workingHours,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting today attendance: $e');
      }
      rethrow;
    }
  }

  // Get user's first attendance date (when they started working)
  static Future<DateTime?> getUserFirstAttendanceDate() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _client
          .from('attendances')
          .select('created_at')
          .eq('user_id', userId)
          .eq('type', 'check_in')
          .order('created_at', ascending: true)
          .limit(1);

      final attendances = response as List<dynamic>;

      if (attendances.isNotEmpty) {
        final firstAttendanceDate = DateTime.parse(attendances.first['created_at']);
        return DateTime(firstAttendanceDate.year, firstAttendanceDate.month, firstAttendanceDate.day);
      }

      return null;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting user first attendance date: $e');
      }
      return null;
    }
  }

  // Get attendance by specific date
  static Future<List<Map<String, dynamic>>> getAttendanceByDate(DateTime date) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      final response = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', userId)
          .gte('created_at', startOfDay.toIso8601String())
          .lt('created_at', endOfDay.toIso8601String())
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting attendance by date: $e');
      }
      return [];
    }
  }

  // Get attendance by date range
  static Future<List<Map<String, dynamic>>> getAttendanceByDateRange(
      DateTime startDate,
      DateTime endDate
      ) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', userId)
          .gte('created_at', startDate.toIso8601String())
          .lt('created_at', endDate.toIso8601String())
          .order('created_at', ascending: true);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting attendance by date range: $e');
      }
      return [];
    }
  }

  // Get leave by specific date
  static Future<List<Map<String, dynamic>>> getLeaveByDate(DateTime date) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final dateString = date.toIso8601String().split('T')[0];

      final response = await _client
          .from('leaves')
          .select('*')
          .eq('user_id', userId)
          .eq('status', 'approved')
          .lte('start_date', dateString)
          .gte('end_date', dateString);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave by date: $e');
      }
      return [];
    }
  }

  // Get leave by date range
  static Future<List<Map<String, dynamic>>> getLeaveByDateRange(
      DateTime startDate,
      DateTime endDate
      ) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final startDateString = startDate.toIso8601String().split('T')[0];
      final endDateString = endDate.toIso8601String().split('T')[0];

      final response = await _client
          .from('leaves')
          .select('*')
          .eq('user_id', userId)
          .eq('status', 'approved')
          .or('start_date.lte.$endDateString,end_date.gte.$startDateString');

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave by date range: $e');
      }
      return [];
    }
  }

  // Get monthly attendance data for calendar
  static Future<Map<int, Map<String, dynamic>>> getMonthlyAttendanceData(DateTime month) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final startOfMonth = DateTime(month.year, month.month, 1);
      final endOfMonth = DateTime(month.year, month.month + 1, 1);
      final daysInMonth = DateTime(month.year, month.month + 1, 0).day;

      // PERBAIKAN: Dapatkan tanggal mulai kerja user
      final firstAttendanceDate = await getUserFirstAttendanceDate();

      // Get all attendance records for the month
      final attendanceResponse = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', userId)
          .gte('created_at', startOfMonth.toIso8601String())
          .lt('created_at', endOfMonth.toIso8601String())
          .order('created_at', ascending: true);

      final attendances = List<Map<String, dynamic>>.from(attendanceResponse);

      // Get all approved leaves for the month
      final leaveResponse = await _client
          .from('leaves')
          .select('*')
          .eq('user_id', userId)
          .eq('status', 'approved')
          .or('start_date.lte.${endOfMonth.toIso8601String().split('T')[0]},end_date.gte.${startOfMonth.toIso8601String().split('T')[0]}');

      final leaves = List<Map<String, dynamic>>.from(leaveResponse);

      // Process data for each day of the month
      Map<int, Map<String, dynamic>> monthlyData = {};

      for (int day = 1; day <= daysInMonth; day++) {
        final date = DateTime(month.year, month.month, day);

        // PERBAIKAN: Cek apakah tanggal ini sebelum user mulai bekerja
        if (firstAttendanceDate != null && date.isBefore(firstAttendanceDate)) {
          monthlyData[day] = {
            'status': 'not_started', // Status baru untuk belum mulai kerja
            'checkIn': null,
            'checkOut': null,
            'hours': null,
            'location': null,
          };
          continue;
        }

        final dayAttendances = attendances.where((att) {
          final attDate = DateTime.parse(att['created_at']);
          return attDate.day == day;
        }).toList();

        // Check if day has leave
        final dayLeave = leaves.where((leave) {
          final startDate = DateTime.parse(leave['start_date']);
          final endDate = DateTime.parse(leave['end_date']);
          return date.isAfter(startDate.subtract(const Duration(days: 1))) &&
              date.isBefore(endDate.add(const Duration(days: 1)));
        }).firstOrNull;

        if (dayLeave != null) {
          // Day has approved leave
          String leaveTypeStr = _getLeaveTypeString(dayLeave['leave_type']);
          monthlyData[day] = {
            'status': 'leave',
            'checkIn': '-',
            'checkOut': '-',
            'hours': '-',
            'location': leaveTypeStr,
            'reason': dayLeave['reason'] ?? '',
          };
        } else if (dayAttendances.isNotEmpty) {
          // Day has attendance records
          Map<String, dynamic>? checkInRecord;
          Map<String, dynamic>? checkOutRecord;

          for (var att in dayAttendances) {
            if (att['type'] == 'check_in' && checkInRecord == null) {
              checkInRecord = att;
            } else if (att['type'] == 'check_out' && checkOutRecord == null) {
              checkOutRecord = att;
            }
          }

          if (checkInRecord != null) {
            final checkInTime = DateTime.parse(checkInRecord['created_at']);
            String checkInStr = '${checkInTime.hour.toString().padLeft(2, '0')}:${checkInTime.minute.toString().padLeft(2, '0')}';

            String checkOutStr = '-';
            String hoursWorked = '-';

            if (checkOutRecord != null) {
              final checkOutTime = DateTime.parse(checkOutRecord['created_at']);
              checkOutStr = '${checkOutTime.hour.toString().padLeft(2, '0')}:${checkOutTime.minute.toString().padLeft(2, '0')}';

              final duration = checkOutTime.difference(checkInTime);
              final hours = duration.inHours;
              final minutes = duration.inMinutes % 60;
              hoursWorked = '${hours}:${minutes.toString().padLeft(2, '0')}';
            }

            monthlyData[day] = {
              'status': 'present',
              'checkIn': checkInStr,
              'checkOut': checkOutStr,
              'hours': hoursWorked,
              'location': 'Kantor Pusat',
            };
          }
        } else {
          // No attendance or leave record
          if (date.isAfter(DateTime.now())) {
            monthlyData[day] = {
              'status': 'future',
              'checkIn': null,
              'checkOut': null,
              'hours': null,
              'location': null,
            };
          } else if (date.weekday == DateTime.saturday || date.weekday == DateTime.sunday) {
            monthlyData[day] = {
              'status': 'weekend',
              'checkIn': null,
              'checkOut': null,
              'hours': null,
              'location': 'Weekend',
            };
          } else {
            // PERBAIKAN: Hanya tandai absent jika sudah mulai bekerja
            monthlyData[day] = {
              'status': 'absent',
              'checkIn': '-',
              'checkOut': '-',
              'hours': '-',
              'location': '-',
            };
          }
        }
      }

      return monthlyData;
    } catch (e) {
      if (kDebugMode) {
        print('Error getting monthly attendance data: $e');
      }
      return {};
    }
  }

  // Helper method to get leave type string
  static String _getLeaveTypeString(String leaveType) {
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

  // Upload image to Supabase Storage
  static Future<String?> uploadImage(File imageFile, String fileName) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final filePath = '$userId/$timestamp-$fileName';

      if (kDebugMode) {
        print('Uploading image to path: $filePath');
        print('File exists: ${await imageFile.exists()}');
        print('File size: ${await imageFile.length()} bytes');
      }

      // Upload file dengan retry mechanism
      String? uploadPath;
      for (int i = 0; i < 3; i++) {
        try {
          uploadPath = await _client.storage
              .from('attendance-photos')
              .upload(filePath, imageFile, fileOptions: const FileOptions(
            cacheControl: '3600',
            upsert: false,
          ));
          break;
        } catch (e) {
          if (kDebugMode) {
            print('Upload attempt ${i + 1} failed: $e');
          }
          if (i == 2) rethrow;
          await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
        }
      }

      if (uploadPath != null) {
        final imageUrl = _client.storage
            .from('attendance-photos')
            .getPublicUrl(filePath);

        if (kDebugMode) {
          print('Image uploaded successfully. URL: $imageUrl');
        }

        return imageUrl;
      } else {
        throw Exception('Failed to upload image');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading image: $e');
      }
      rethrow;
    }
  }

  // Check in - FIXED with perfect validation
  static Future<void> checkIn({
    File? selfieImage,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Check current attendance status
      final todayStatus = await getTodayAttendance();

      // Jika sudah check-out (selesai absen), tidak bisa check-in lagi
      if (todayStatus['hasCheckedOut'] == true) {
        throw Exception('Anda sudah menyelesaikan absensi hari ini');
      }

      // Jika masih dalam status check-in (sedang kerja), tidak bisa check-in lagi
      if (todayStatus['isCheckedIn'] == true) {
        throw Exception('Anda sudah melakukan check in hari ini');
      }

      // Jika sudah pernah absen hari ini tapi statusnya aneh, cek lebih detail
      if (todayStatus['hasAttendedToday'] == true && !todayStatus['isCheckedIn'] && !todayStatus['hasCheckedOut']) {
        throw Exception('Status absensi tidak valid. Silakan hubungi admin.');
      }

      // Selfie image wajib untuk check-in
      if (selfieImage == null) {
        throw Exception('Foto selfie diperlukan untuk check in');
      }

      // Upload selfie image
      if (kDebugMode) {
        print('Starting check-in image upload...');
      }
      final imageUrl = await uploadImage(selfieImage, 'checkin.jpg');
      if (kDebugMode) {
        print('Check-in image upload completed. URL: $imageUrl');
      }

      // Insert check-in record
      final attendanceData = {
        'user_id': userId,
        'type': 'check_in',
        'photo_url': imageUrl,
        'created_at': DateTime.now().toIso8601String(),
      };

      if (kDebugMode) {
        print('Inserting check-in data: $attendanceData');
      }

      final result = await _client.from('attendances').insert(attendanceData).select();

      if (kDebugMode) {
        print('Check in successful: $result');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error checking in: $e');
      }
      rethrow;
    }
  }

  // Check out - FIXED with perfect validation
  static Future<void> checkOut() async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      // Check current attendance status
      final todayStatus = await getTodayAttendance();

      // Jika belum pernah absen hari ini
      if (!todayStatus['hasAttendedToday']) {
        throw Exception('Anda belum melakukan check in hari ini');
      }

      // Jika sudah check-out (sudah selesai)
      if (todayStatus['hasCheckedOut']) {
        throw Exception('Anda sudah melakukan check out hari ini');
      }

      // Jika tidak dalam status check-in (tidak sedang kerja)
      if (!todayStatus['isCheckedIn']) {
        throw Exception('Anda belum dalam status check in untuk hari ini');
      }

      // Insert check-out record
      final attendanceData = {
        'user_id': userId,
        'type': 'check_out',
        'created_at': DateTime.now().toIso8601String(),
      };

      if (kDebugMode) {
        print('Inserting check-out data: $attendanceData');
      }

      final result = await _client.from('attendances').insert(attendanceData).select();

      if (kDebugMode) {
        print('Check out successful: $result');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error checking out: $e');
      }
      rethrow;
    }
  }

  // Submit leave request
  static Future<void> submitLeave({
    required LeaveType leaveType,
    required DateTime startDate,
    required DateTime endDate,
    required String reason,
    File? attachmentFile,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      String? attachmentUrl;
      if (attachmentFile != null) {
        if (kDebugMode) {
          print('Starting attachment upload...');
        }
        final fileName = 'leave_${leaveType.name}_${DateTime.now().millisecondsSinceEpoch}${_getFileExtension(attachmentFile.path)}';
        attachmentUrl = await uploadAttachment(attachmentFile, fileName);
        if (kDebugMode) {
          print('Attachment upload completed. URL: $attachmentUrl');
        }
      }

      final leaveData = {
        'user_id': userId,
        'leave_type': leaveType.name,
        'start_date': startDate.toIso8601String().split('T')[0],
        'end_date': endDate.toIso8601String().split('T')[0],
        'reason': reason,
        'attachment_url': attachmentUrl,
        'status': 'pending',
        'created_at': DateTime.now().toIso8601String(),
      };

      if (kDebugMode) {
        print('Inserting leave data: $leaveData');
      }

      final result = await _client.from('leaves').insert(leaveData).select();

      if (kDebugMode) {
        print('Leave request submitted successfully: $result');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error submitting leave: $e');
      }
      rethrow;
    }
  }

  // Upload attachment to Supabase Storage
  static Future<String?> uploadAttachment(File file, String fileName) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final filePath = '$userId/$fileName';

      if (kDebugMode) {
        print('Uploading attachment to path: $filePath');
        print('File exists: ${await file.exists()}');
        print('File size: ${await file.length()} bytes');
      }

      // Upload file dengan retry mechanism
      String? uploadPath;
      for (int i = 0; i < 3; i++) {
        try {
          uploadPath = await _client.storage
              .from('leave-attachments')
              .upload(filePath, file, fileOptions: const FileOptions(
            cacheControl: '3600',
            upsert: false,
          ));
          break;
        } catch (e) {
          if (kDebugMode) {
            print('Upload attempt ${i + 1} failed: $e');
          }
          if (i == 2) rethrow;
          await Future.delayed(Duration(milliseconds: 500 * (i + 1)));
        }
      }

      if (uploadPath != null) {
        final fileUrl = _client.storage
            .from('leave-attachments')
            .getPublicUrl(filePath);

        if (kDebugMode) {
          print('Attachment uploaded successfully. URL: $fileUrl');
        }

        return fileUrl;
      } else {
        throw Exception('Failed to upload attachment');
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error uploading attachment: $e');
      }
      rethrow;
    }
  }

  // Get file extension
  static String _getFileExtension(String path) {
    return path.substring(path.lastIndexOf('.'));
  }

  // FIXED: Get monthly statistics - properly calculate based on working period
  static Future<Map<String, int>> getMonthlyStats([DateTime? month]) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final targetMonth = month ?? DateTime.now();
      final startOfMonth = DateTime(targetMonth.year, targetMonth.month, 1);
      final endOfMonth = DateTime(targetMonth.year, targetMonth.month + 1, 1);

      // PERBAIKAN: Get user's first attendance date (when they started working)
      final firstAttendanceDate = await getUserFirstAttendanceDate();

      // PERBAIKAN: Jika belum pernah absen sama sekali, return 0 semua
      if (firstAttendanceDate == null) {
        return {'present': 0, 'leave': 0, 'absent': 0};
      }

      // PERBAIKAN: Tentukan tanggal mulai perhitungan
      DateTime calculationStartDate;
      if (firstAttendanceDate.isAfter(endOfMonth.subtract(const Duration(days: 1)))) {
        // Jika mulai kerja setelah bulan target, return 0 semua
        return {'present': 0, 'leave': 0, 'absent': 0};
      } else if (firstAttendanceDate.isAfter(startOfMonth)) {
        // Jika mulai kerja di tengah bulan target
        calculationStartDate = firstAttendanceDate;
      } else {
        // Jika mulai kerja sebelum bulan target
        calculationStartDate = startOfMonth;
      }

      // Don't count future dates
      final now = DateTime.now();
      final calculationEndDate = endOfMonth.isBefore(now.add(const Duration(days: 1)))
          ? endOfMonth
          : DateTime(now.year, now.month, now.day + 1);

      if (kDebugMode) {
        print('=== MONTHLY STATS CALCULATION (FIXED) ===');
        print('Target month: ${targetMonth.month}/${targetMonth.year}');
        print('First attendance date: $firstAttendanceDate');
        print('Calculation start: $calculationStartDate');
        print('Calculation end: $calculationEndDate');
      }

      // PERBAIKAN: Jika tanggal mulai sudah melewati tanggal akhir, return 0
      if (calculationStartDate.isAfter(calculationEndDate.subtract(const Duration(days: 1)))) {
        return {'present': 0, 'leave': 0, 'absent': 0};
      }

      // Get attendance data - hanya hitung hari yang ada check-in
      final attendanceResponse = await _client
          .from('attendances')
          .select('created_at, type')
          .eq('user_id', userId)
          .eq('type', 'check_in')
          .gte('created_at', calculationStartDate.toIso8601String())
          .lt('created_at', calculationEndDate.toIso8601String());

      final attendances = attendanceResponse as List<dynamic>;

      // Count unique attendance days
      Set<String> attendanceDates = {};
      for (var attendance in attendances) {
        final attendanceDate = DateTime.parse(attendance['created_at']);
        final dateString = '${attendanceDate.year}-${attendanceDate.month.toString().padLeft(2, '0')}-${attendanceDate.day.toString().padLeft(2, '0')}';
        attendanceDates.add(dateString);
      }
      final presentDays = attendanceDates.length;

      // Get approved leaves for the calculation period
      final startDateString = calculationStartDate.toIso8601String().split('T')[0];
      final endDateString = calculationEndDate.subtract(const Duration(days: 1)).toIso8601String().split('T')[0];

      final leaveResponse = await _client
          .from('leaves')
          .select('start_date, end_date')
          .eq('user_id', userId)
          .eq('status', 'approved')
          .or('start_date.lte.$endDateString,end_date.gte.$startDateString');

      final leaves = leaveResponse as List<dynamic>;

      // Calculate leave days within the calculation period
      int leaveDays = 0;
      for (var leave in leaves) {
        final leaveStart = DateTime.parse(leave['start_date']);
        final leaveEnd = DateTime.parse(leave['end_date']);

        // Find overlap with calculation period
        final overlapStart = leaveStart.isAfter(calculationStartDate) ? leaveStart : calculationStartDate;
        final overlapEnd = leaveEnd.isBefore(calculationEndDate.subtract(const Duration(days: 1)))
            ? leaveEnd
            : calculationEndDate.subtract(const Duration(days: 1));

        if (overlapStart.isBefore(overlapEnd.add(const Duration(days: 1)))) {
          // Count only working days (exclude weekends) in the leave period
          DateTime currentDate = overlapStart;
          while (currentDate.isBefore(overlapEnd.add(const Duration(days: 1)))) {
            if (currentDate.weekday != DateTime.saturday && currentDate.weekday != DateTime.sunday) {
              leaveDays++;
            }
            currentDate = currentDate.add(const Duration(days: 1));
          }
        }
      }

      // PERBAIKAN: Calculate working days hanya dari tanggal mulai kerja
      int workingDays = 0;
      DateTime currentDate = calculationStartDate;
      while (currentDate.isBefore(calculationEndDate)) {
        if (currentDate.weekday != DateTime.saturday && currentDate.weekday != DateTime.sunday) {
          workingDays++;
        }
        currentDate = currentDate.add(const Duration(days: 1));
      }

      // Calculate absent days
      final absentDays = workingDays - presentDays - leaveDays;

      if (kDebugMode) {
        print('Working days (from start date): $workingDays');
        print('Present days: $presentDays');
        print('Leave days: $leaveDays');
        print('Absent days: $absentDays');
        print('=========================================');
      }

      return {
        'present': presentDays,
        'leave': leaveDays,
        'absent': absentDays > 0 ? absentDays : 0,
      };
    } catch (e) {
      if (kDebugMode) {
        print('Error getting monthly stats: $e');
      }
      return {'present': 0, 'leave': 0, 'absent': 0};
    }
  }

  // Get attendance history
  static Future<List<Map<String, dynamic>>> getAttendanceHistory({
    int limit = 30,
    int offset = 0,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _client
          .from('attendances')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting attendance history: $e');
      }
      return [];
    }
  }

  // Get leave history
  static Future<List<Map<String, dynamic>>> getLeaveHistory({
    int limit = 30,
    int offset = 0,
  }) async {
    try {
      final userId = _client.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final response = await _client
          .from('leaves')
          .select('*')
          .eq('user_id', userId)
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      if (kDebugMode) {
        print('Error getting leave history: $e');
      }
      return [];
    }
  }
}