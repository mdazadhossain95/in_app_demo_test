import 'dart:io';
import 'package:purchases_flutter/purchases_flutter.dart';

class RevenueCatService {
  // This must match your RevenueCat Entitlement Identifier exactly.
  static const String entitlementId = 'Nexovia solution Pro';

  static Future<void> init() async {
    // Use platform-specific API keys (Android and iOS keys are different).
    final String apiKey;
    if (Platform.isIOS) {
      apiKey = 'test_hmKlWEDwBZUvolvmoZUTlNdEkuk';
    } else if (Platform.isAndroid) {
      apiKey = 'test_hmKlWEDwBZUvolvmoZUTlNdEkuk';
    } else {
      throw UnsupportedError('Platform not supported');
    }

    await Purchases.configure(PurchasesConfiguration(apiKey));

    // Optional: enable logs while developing
    await Purchases.setLogLevel(LogLevel.debug);
  }

  static Future<bool> hasPro() async {
    final customerInfo = await Purchases.getCustomerInfo();
    return customerInfo.entitlements.active.containsKey(entitlementId);
  }
}
