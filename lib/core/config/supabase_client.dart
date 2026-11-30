import 'package:supabase_flutter/supabase_flutter.dart';

/// Getter global untuk mengakses instance [SupabaseClient].
SupabaseClient get supabase => Supabase.instance.client;
