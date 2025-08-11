import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';

class AuthService {
  static final SupabaseClient _client = SupabaseConfig.client;

  // Get current user
  static User? get currentUser => _client.auth.currentUser;

  // Check if user is logged in
  static bool get isLoggedIn => currentUser != null;

  // Register with email, password, and additional info (dengan personal number)
  static Future<AuthResponse> register({
    required String email,
    required String password,
    required String fullName,
    required String personalNumber, // Parameter baru
    required String position,
    required String division,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
          'display_name': fullName,
          'personal_number': personalNumber, // Tambahkan personal number
          'position': position,
          'division': division,
        },
      );

      if (response.user != null) {
        // Update user metadata with additional info
        await _client.auth.updateUser(
          UserAttributes(
            data: {
              'full_name': fullName,
              'display_name': fullName,
              'personal_number': personalNumber, // Tambahkan personal number
              'position': position,
              'division': division,
            },
          ),
        );
      }

      return response;
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('Auth Error: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('Unexpected Error: $e');
      }
      throw AuthException('Terjadi kesalahan yang tidak terduga');
    }
  }

  // Login with email and password
  static Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response;
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('Auth Error: ${e.message}');
      }
      rethrow;
    } catch (e) {
      if (kDebugMode) {
        print('Unexpected Error: $e');
      }
      throw AuthException('Terjadi kesalahan yang tidak terduga');
    }
  }

  // Logout
  static Future<void> logout() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      if (kDebugMode) {
        print('Logout Error: $e');
      }
      rethrow;
    }
  }

  // Reset password
  static Future<void> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
    } on AuthException catch (e) {
      if (kDebugMode) {
        print('Reset Password Error: ${e.message}');
      }
      rethrow;
    }
  }

  // Listen to auth state changes
  static Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  // Get user profile
  static Map<String, dynamic>? get userMetadata => currentUser?.userMetadata;

  // Get user email
  static String? get userEmail => currentUser?.email;

  // Get user full name
  static String? get userFullName => userMetadata?['full_name'] ?? userMetadata?['display_name'];

  // Get user personal number (method baru)
  static String? get userPersonalNumber => userMetadata?['personal_number'];

  // Get user position
  static String? get userPosition => userMetadata?['position'];

  // Get user division
  static String? get userDivision => userMetadata?['division'];

  // Get user from database with additional info
  static Future<Map<String, dynamic>?> getUserProfile() async {
    try {
      if (currentUser == null) return null;

      final response = await _client
          .from('users')
          .select('*')
          .eq('id', currentUser!.id)
          .single();

      return response;
    } catch (e) {
      if (kDebugMode) {
        print('Get User Profile Error: $e');
      }
      return null;
    }
  }

  // Update user profile in database (dengan personal number)
  static Future<bool> updateUserProfile({
    String? fullName,
    String? personalNumber, // Parameter baru
    String? position,
    String? division,
  }) async {
    try {
      if (currentUser == null) return false;

      final updates = <String, dynamic>{};
      if (fullName != null) updates['full_name'] = fullName;
      if (personalNumber != null) updates['personal_number'] = personalNumber; // Tambahkan personal number
      if (position != null) updates['position'] = position;
      if (division != null) updates['division'] = division;

      if (updates.isNotEmpty) {
        updates['updated_at'] = DateTime.now().toIso8601String();

        await _client
            .from('users')
            .update(updates)
            .eq('id', currentUser!.id);

        // Also update auth metadata if needed
        final authUpdates = <String, dynamic>{};
        if (fullName != null) {
          authUpdates['full_name'] = fullName;
          authUpdates['display_name'] = fullName;
        }
        if (personalNumber != null) authUpdates['personal_number'] = personalNumber; // Tambahkan personal number
        if (position != null) authUpdates['position'] = position;
        if (division != null) authUpdates['division'] = division;

        if (authUpdates.isNotEmpty) {
          await _client.auth.updateUser(UserAttributes(data: authUpdates));
        }
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Update User Profile Error: $e');
      }
      return false;
    }
  }
}