/// Connection details for the project's Supabase instance.
///
/// This is a publishable (anon) key: it is designed to sit in client source,
/// the same way `android/app/google-services.json`'s API key does for
/// Firebase. Every table it can reach is protected by its own Row Level
/// Security policies (see the `pyincc-hocthilaixe` project), not by keeping
/// this key secret. Never put the service-role key here.
///
/// Override at build time with `--dart-define=SUPABASE_URL=...` and
/// `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` if the project is ever moved.
abstract final class SupabaseConfig {
  static const url =
      String.fromEnvironment('SUPABASE_URL', defaultValue: 'https://baohtubxbxfkkixfnhss.supabase.co');

  static const publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_4wZs4cSmntqLYoHto5lxzw_DPYV2XHt',
  );
}
