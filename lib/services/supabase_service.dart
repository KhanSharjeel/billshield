import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static bool get isInitialized => _isInitialized;
  static bool _isInitialized = false;

  static Future<void> initialize({
    required String url,
    required String anonKey,
  }) async {
    if (_isInitialized) return;
    try {
      await Supabase.initialize(
        url: url,
        anonKey: anonKey,
      );
      _isInitialized = true;
    } catch (e) {
      debugPrint('Supabase initialization offline/failed: $e');
    }
  }

  static SupabaseClient? get client {
    if (!_isInitialized) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }
}
