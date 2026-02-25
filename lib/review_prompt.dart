import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ReviewGate {
  static const String _askedKey = "asked_review_once";

  // Best practice: do not ask for reviews too often.
  // This implementation asks only once per installed user.
  static Future<bool> shouldAskOnce() async {
    final sp = await SharedPreferences.getInstance();
    final already = sp.getBool(_askedKey) ?? false;
    if (already) return false;
    await sp.setBool(_askedKey, true);
    return true;
  }

  // Helper to reset the gate for testing.
  static Future<void> reset() async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_askedKey);
  }
}

class ReviewUI {
  static Future<void> showReviewCard(BuildContext context) async {
    final inAppReview = InAppReview.instance;

    await showModalBottomSheet(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Enjoying Pro?",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              const Text("A quick rating helps us a lot. Would you like to rate?"),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Not now"),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () async {
                        Navigator.pop(context);

                        // requestReview is store-controlled (it may not always show a dialog).
                        final available = await inAppReview.isAvailable();
                        if (available) {
                          await inAppReview.requestReview();
                        } else {
                          // Fallback: open the store listing.
                          await inAppReview.openStoreListing(
                            // iOS requires your App Store ID.
                            appStoreId: "YOUR_IOS_APPSTORE_ID",
                          );
                        }
                      },
                      child: const Text("Rate now"),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}