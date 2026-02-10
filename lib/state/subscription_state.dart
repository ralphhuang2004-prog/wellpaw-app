import 'dart:async';

import 'package:flutter/foundation.dart';

/// Canonical subscription state consumed by FlutterFlow UI.
enum SubscriptionTier {
  free,
  premium,
}

class SubscriptionState extends ChangeNotifier {
  SubscriptionTier _tier = SubscriptionTier.free;
  bool _isTrialActive = false;
  DateTime? _expirationDate;
  bool _isLoading = false;
  String? _lastError;

  SubscriptionTier get tier => _tier;
  bool get isPremium => _tier == SubscriptionTier.premium;
  bool get isTrialActive => _isTrialActive;
  DateTime? get expirationDate => _expirationDate;
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  final StreamController<SubscriptionState> _streamController =
      StreamController<SubscriptionState>.broadcast();

  Stream<SubscriptionState> get stream => _streamController.stream;

  void setLoading(bool value) {
    _isLoading = value;
    _publish();
  }

  void setError(String? value) {
    _lastError = value;
    _publish();
  }

  void update({
    required SubscriptionTier tier,
    required bool isTrialActive,
    required DateTime? expirationDate,
  }) {
    _tier = tier;
    _isTrialActive = isTrialActive;
    _expirationDate = expirationDate;
    _lastError = null;
    _publish();
  }

  void _publish() {
    notifyListeners();
    if (!_streamController.isClosed) {
      _streamController.add(this);
    }
  }

  @override
  void dispose() {
    _streamController.close();
    super.dispose();
  }
}
