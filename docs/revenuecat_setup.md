# RevenueCat integration (FlutterFlow exported app)

This repository now includes a production-oriented RevenueCat service layer and FlutterFlow custom actions.

## 1) Package dependencies

Add these to your `pubspec.yaml`:

```yaml
dependencies:
  firebase_auth: ^5.1.2
  purchases_flutter: ^8.5.1
```

## 2) Runtime configuration (recommended)

Use Dart defines instead of hardcoding keys:

```bash
flutter run \
  --dart-define=RC_IOS_API_KEY=appl_xxx \
  --dart-define=RC_ANDROID_API_KEY=goog_xxx
```

Use the same defines in CI/CD for release builds.

## 3) iOS configuration

- In Xcode, enable **In-App Purchase** capability for Runner target.
- In App Store Connect, create your auto-renewable subscription product and introductory free trial.
- In RevenueCat, create an entitlement named `premium`, create an offering, and attach the iOS product to a package.

## 4) Android configuration

- In Play Console, create your subscription and free trial base plan.
- Activate the product and add test users (license testing).
- In RevenueCat, attach the Android subscription product to the same entitlement (`premium`) and offering/package.

## 5) App bootstrap flow

Call `bootstrapRevenueCat()` during app startup, after Firebase initialization and before showing purchase UI.

```dart
await Firebase.initializeApp();
await bootstrapRevenueCat();
```

## 6) FlutterFlow UI wiring

Expose these custom actions from `lib/flutter_flow/custom_actions/revenuecat_actions.dart`:

- `initRevenueCat`
- `loadCurrentOfferingPackages`
- `purchaseByIdentifier`
- `restoreRevenueCatPurchases`
- `hasPremiumEntitlement`
- `hasActiveTrial`

For UI state-driven controls, read from `RevenueCatService.instance.subscriptionState` through your app state layer.

## 7) Error handling + production notes

- The service stores user-safe error summaries in `subscriptionState.lastError`.
- Purchase cancellation is treated as non-error and is not noisy.
- Firebase Auth user changes are synced to RevenueCat via `logIn`/`logOut`.
- Entitlement checks are centralized by `_premiumEntitlementId = 'premium'` to avoid drift.
