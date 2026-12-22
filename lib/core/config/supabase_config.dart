/// Secure client-side configuration for SaraLink Supabase instance.
/// NEVER place the service_role key here.
class SupabaseConfig {
  static const String publishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_n4AobeBwTJB9gIQW-PizFw_IgUEFpJ7',
  );

  static String get url {
    const configuredUrl = String.fromEnvironment('SUPABASE_URL');
    if (configuredUrl.isNotEmpty) {
      return configuredUrl;
    }
    return 'https://nxiypfustuqebfqzmrjx.supabase.co';
  }
}
