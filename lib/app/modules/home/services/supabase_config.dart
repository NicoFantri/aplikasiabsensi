import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  // Ganti dengan URL dan Anon Key dari Supabase Dashboard Anda
  static const String supabaseUrl = 'https://wabqpdlisxqhbgzvtbcf.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndhYnFwZGxpc3hxaGJnenZ0YmNmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NTM3NzU4MzAsImV4cCI6MjA2OTM1MTgzMH0.tm-sH2q8LNa0fnT8RjGGcM-P2FE0o9BVPGTag3NJVpQ';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
      debug: true, // Set false untuk production
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
  static GoTrueClient get auth => client.auth;
}