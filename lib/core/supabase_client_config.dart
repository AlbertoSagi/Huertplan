import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseClientConfig {
  static const String supabaseUrl = 'https://kuhbjsozanziejeovdvw.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Imt1aGJqc296YW56aWVqZW92ZHZ3Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzIwNDMwMzEsImV4cCI6MjA4NzYxOTAzMX0.xQIZuCQR8tWO2neCT4l50qS8EFQGkoNLQlDVB2zY7Jc';

  static Future<void> initialize() async {
    await Supabase.initialize(
      url: supabaseUrl,
      anonKey: supabaseAnonKey,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
