/// The Supabase project of the app (feature 6).
///
/// Both values are public by design: they are shipped inside every app and
/// web page, and access is limited on the server by row-level security
/// (RLS). Secret keys (service role, Gemini) never appear in the app or in
/// this repository (NFR-3); they live only as server secrets.
abstract final class SupabaseConfig {
  // Can be changed at build time (--dart-define) to demo the error states.
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wqfnhygttdqiosrenbid.supabase.co',
  );

  static const String publishableKey =
      'sb_publishable_NDX38LO6zFxHq7xFhd-oWw_JXLT8KZw';
}
