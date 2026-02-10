import 'services/revenuecat_service.dart';

/// Call this early in app startup (before first paywall screen).
Future<void> bootstrapRevenueCat() async {
  await RevenueCatService.instance.initialize();
}
