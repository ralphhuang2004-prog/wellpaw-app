import 'dart:async';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../state/subscription_state.dart';

/// Replace these with your RevenueCat public SDK keys.
const String _iosRevenueCatApiKey = String.fromEnvironment('RC_IOS_API_KEY');
const String _androidRevenueCatApiKey =
    String.fromEnvironment('RC_ANDROID_API_KEY');

/// Entitlement ID configured in RevenueCat dashboard.
const String _premiumEntitlementId = 'premium';

class RevenueCatService {
  RevenueCatService._();

  static final RevenueCatService instance = RevenueCatService._();

  final SubscriptionState subscriptionState = SubscriptionState();

  bool _isConfigured = false;
  StreamSubscription<User?>? _authSubscription;

  Future<void> initialize() async {
    if (_isConfigured) return;

    final apiKey = Platform.isIOS ? _iosRevenueCatApiKey : _androidRevenueCatApiKey;
    if (apiKey.isEmpty) {
      throw StateError(
        'RevenueCat API key missing. Pass --dart-define RC_IOS_API_KEY and RC_ANDROID_API_KEY',
      );
    }

    await Purchases.setLogLevel(kReleaseMode ? LogLevel.warn : LogLevel.debug);

    final user = FirebaseAuth.instance.currentUser;
    final configuration = PurchasesConfiguration(apiKey)
      ..appUserID = user?.uid
      ..observerMode = false;

    await Purchases.configure(configuration);

    await _listenForCustomerInfoUpdates();
    await refreshSubscriptionStatus();

    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((user) async {
      try {
        if (user == null) {
          await Purchases.logOut();
        } else {
          await Purchases.logIn(user.uid);
        }
        await refreshSubscriptionStatus();
      } catch (e, st) {
        _recordError('Failed syncing auth user with RevenueCat', e, st);
      }
    });

    _isConfigured = true;
  }

  Future<void> _listenForCustomerInfoUpdates() async {
    Purchases.addCustomerInfoUpdateListener((customerInfo) {
      _mapCustomerInfoToState(customerInfo);
    });
  }

  Future<Offerings> getOfferings() async {
    await _ensureInitialized();
    return Purchases.getOfferings();
  }

  Future<CustomerInfo> purchasePackage(Package package) async {
    await _ensureInitialized();
    subscriptionState.setLoading(true);
    try {
      final purchaserInfo = await Purchases.purchasePackage(package);
      _mapCustomerInfoToState(purchaserInfo.customerInfo);
      return purchaserInfo.customerInfo;
    } on PlatformException catch (e, st) {
      final errorCode = PurchasesErrorHelper.getErrorCode(e);
      if (errorCode != PurchasesErrorCode.purchaseCancelledError) {
        _recordError('Purchase failed', e, st);
      }
      rethrow;
    } finally {
      subscriptionState.setLoading(false);
    }
  }

  Future<CustomerInfo> restorePurchases() async {
    await _ensureInitialized();
    subscriptionState.setLoading(true);
    try {
      final customerInfo = await Purchases.restorePurchases();
      _mapCustomerInfoToState(customerInfo);
      return customerInfo;
    } catch (e, st) {
      _recordError('Restore failed', e, st);
      rethrow;
    } finally {
      subscriptionState.setLoading(false);
    }
  }

  Future<void> refreshSubscriptionStatus() async {
    await _ensureInitialized();
    try {
      final customerInfo = await Purchases.getCustomerInfo();
      _mapCustomerInfoToState(customerInfo);
    } catch (e, st) {
      _recordError('Failed to refresh subscription status', e, st);
      rethrow;
    }
  }

  Future<void> _ensureInitialized() async {
    if (!_isConfigured) {
      await initialize();
    }
  }

  void _mapCustomerInfoToState(CustomerInfo customerInfo) {
    final entitlement = customerInfo.entitlements.active[_premiumEntitlementId];

    subscriptionState.update(
      tier: entitlement == null ? SubscriptionTier.free : SubscriptionTier.premium,
      isTrialActive: entitlement?.periodType == PeriodType.trial,
      expirationDate: entitlement?.expirationDate == null
          ? null
          : DateTime.tryParse(entitlement!.expirationDate!),
    );
  }

  void _recordError(String message, Object error, StackTrace st) {
    final summary = '$message: $error';
    subscriptionState.setError(summary);
    if (!kReleaseMode) {
      debugPrint(summary);
      debugPrintStack(stackTrace: st);
    }
  }

  Future<void> dispose() async {
    await _authSubscription?.cancel();
    subscriptionState.dispose();
  }
}
