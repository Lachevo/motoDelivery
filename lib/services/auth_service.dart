import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/supabase_client.dart';
import '../models/user_model.dart';

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final currentUserProvider = FutureProvider<UserModel?>((ref) async {
  final session = supabase.auth.currentSession;
  if (session == null) return null;
  return AuthService().fetchProfile(session.user.id);
});

class AuthService {
  /// Sign in / sign up with phone OTP (Supabase phone auth)
  Future<void> sendOtp(String phone) async {
    await supabase.auth.signInWithOtp(phone: phone);
  }

  /// Verify OTP code
  Future<AuthResponse> verifyOtp(String phone, String token) async {
    return supabase.auth.verifyOTP(
      phone: phone,
      token: token,
      type: OtpType.sms,
    );
  }

  /// Create / update user profile after first login
  Future<void> upsertProfile({
    required String id,
    required String fullName,
    required String phone,
    required String role,
  }) async {
    await supabase.from('profiles').upsert({
      'id': id,
      'full_name': fullName,
      'phone': phone,
      'role': role,
    });

    // If rider, create rider row too
    if (role == 'rider') {
      await supabase.from('riders').upsert({
        'id': id,
        'is_online': false,
        'rating': 5.0,
      });
    }
  }

  /// Fetch profile from Supabase
  Future<UserModel?> fetchProfile(String userId) async {
    final data =
        await supabase.from('profiles').select().eq('id', userId).maybeSingle();
    if (data == null) return null;
    return UserModel.fromMap(data);
  }

  Future<void> signOut() async {
    await supabase.auth.signOut();
  }

  Stream<AuthState> get authStateChanges =>
      supabase.auth.onAuthStateChange;
}
