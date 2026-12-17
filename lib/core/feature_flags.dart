/// Ücretli sürümde açılacak özellikler (yapay zekâ / API maliyeti olanlar).
///
/// Pilot sürümünde kapalıdır. Açmak için:
/// `--dart-define=PAID_FEATURES=true`
abstract final class FeatureFlags {
  static const paidFeatures =
      bool.fromEnvironment('PAID_FEATURES', defaultValue: false);
}
