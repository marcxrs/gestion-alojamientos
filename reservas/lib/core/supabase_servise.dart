import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseClient client = Supabase.instance.client;

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: 'https://ayrbkkeryawxamhxymmw.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImF5cmJra2VyeWF3eGFtaHh5bW13Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzE5NTU2MjksImV4cCI6MjA4NzUzMTYyOX0.O-LCm7E20MV1vbAkrHoVrR7bfcIl9hJ_u78RcEoLrKg',
    );
  }
}