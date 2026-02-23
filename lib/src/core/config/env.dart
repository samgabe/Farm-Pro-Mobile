class Env {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://farmpro-api-18342609046.us-central1.run.app',
  );
}
