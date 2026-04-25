abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static void assertConfigured() {
    assert(supabaseUrl.isNotEmpty, 'SUPABASE_URL not provided');
    assert(supabaseAnonKey.isNotEmpty, 'SUPABASE_ANON_KEY not provided');
  }
}
