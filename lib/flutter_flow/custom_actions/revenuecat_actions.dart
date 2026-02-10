import 'package:purchases_flutter/models/offerings_wrapper.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../services/revenuecat_service.dart';

Future<void> initRevenueCat() async {
  await RevenueCatService.instance.initialize();
}

Future<List<Package>> loadCurrentOfferingPackages() async {
  final Offerings offerings = await RevenueCatService.instance.getOfferings();
  return offerings.current?.availablePackages ?? [];
}

Future<void> purchaseByIdentifier(String packageIdentifier) async {
  final packages = await loadCurrentOfferingPackages();
  final package = packages.firstWhere((p) => p.identifier == packageIdentifier);
  await RevenueCatService.instance.purchasePackage(package);
}

Future<void> restoreRevenueCatPurchases() async {
  await RevenueCatService.instance.restorePurchases();
}

Future<bool> hasPremiumEntitlement() async {
  await RevenueCatService.instance.refreshSubscriptionStatus();
  return RevenueCatService.instance.subscriptionState.isPremium;
}

Future<bool> hasActiveTrial() async {
  await RevenueCatService.instance.refreshSubscriptionStatus();
  return RevenueCatService.instance.subscriptionState.isTrialActive;
}
