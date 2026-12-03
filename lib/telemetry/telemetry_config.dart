/// Analytics and crash reporting settings, injected at build time from
/// `config/firebase.env.json`. Both are optional: an empty value turns that
/// part off.
class TelemetryConfig {
  const TelemetryConfig({
    this.measurementId = '',
    this.apiSecret = '',
    this.errorReporting = false,
  });

  static const fromEnvironment = TelemetryConfig(
    measurementId: String.fromEnvironment('PETECA_GA_MEASUREMENT_ID'),
    apiSecret: String.fromEnvironment('PETECA_GA_API_SECRET'),
    errorReporting: bool.fromEnvironment('PETECA_ERROR_REPORTING'),
  );

  /// GA4 web data stream (`G-XXXXXXX`), used by every platform.
  final String measurementId;

  /// Measurement Protocol API secret of that stream. It ships inside the app,
  /// so it only lets someone send events, never read them.
  final String apiSecret;

  /// Sends crashes to Cloud Error Reporting with the Firebase API key. Needs
  /// the Error Reporting API enabled and allowed for that key.
  final bool errorReporting;

  bool get analyticsEnabled => measurementId.isNotEmpty && apiSecret.isNotEmpty;
}
