import 'package:supabase_flutter/supabase_flutter.dart';

/// Convenience getter — use anywhere: `supabase.from(...)`
SupabaseClient get supabase => Supabase.instance.client;
