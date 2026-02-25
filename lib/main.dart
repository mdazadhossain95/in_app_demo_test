import 'package:flutter/material.dart';
import 'package:purchases_ui_flutter/purchases_ui_flutter.dart';
import 'revenuecat_service.dart';
import 'review_prompt.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await RevenueCatService.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'RevenueCat + Review Demo',
      theme: ThemeData(useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  bool _loading = true;
  bool _hasPro = false;

  @override
  void initState() {
    super.initState();
    _refreshEntitlement();
  }

  Future<void> _refreshEntitlement() async {
    setState(() => _loading = true);
    final has = await RevenueCatService.hasPro();
    if (!mounted) return;
    setState(() {
      _hasPro = has;
      _loading = false;
    });
  }

  // Called after a purchase/restore to optionally show the review prompt.
  Future<void> _maybeAskReviewAfterPro() async {
    final has = await RevenueCatService.hasPro();
    if (!mounted) return;

    if (has) {
      setState(() => _hasPro = true);

      final shouldAsk = await ReviewGate.shouldAskOnce();
      if (!mounted) return;

      if (shouldAsk) {
        // Small delay so the UI feels natural after the purchase flow.
        await Future.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        await ReviewUI.showReviewCard(context);
      }
    }
  }

  // Option 1: Present paywall using RevenueCatUI helper.
  Future<void> _openPaywall() async {
    final result = await RevenueCatUI.presentPaywall();

    // Refresh entitlement after the paywall is dismissed.
    await _refreshEntitlement();
    if (!mounted) return;

    // If purchase or restore happened, try to show the review prompt.
    if (result == PaywallResult.purchased || result == PaywallResult.restored) {
      await _maybeAskReviewAfterPro();
    }
  }

  // Option 2: Show paywall as a screen using PaywallView widget.
  Future<void> _openPaywallScreen() async {
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PaywallScreen(
          onDismissed: () async {
            // When dismissed, refresh entitlement and attempt review prompt.
            await _refreshEntitlement();
            await _maybeAskReviewAfterPro();
          },
        ),
      ),
    );
  }

  Future<void> _resetReviewGate() async {
    await ReviewGate.reset();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Review gate reset done.")));
  }

  @override
  Widget build(BuildContext context) {
    final status = _loading
        ? "Checking..."
        : (_hasPro ? "Pro ACTIVE ✅" : "Pro NOT ACTIVE ❌");

    return Scaffold(
      appBar: AppBar(title: const Text("RevenueCat + Review Demo")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              child: ListTile(
                title: const Text("Entitlement Status"),
                subtitle: Text(status),
                trailing: IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _refreshEntitlement,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      "Paywall Options",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _openPaywall,
                      child: const Text(
                        "Present Paywall (RevenueCatUI.presentPaywall)",
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _openPaywallScreen,
                      child: const Text("Open Paywall Screen (PaywallView)"),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _resetReviewGate,
                      child: const Text("Reset review gate (test again)"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  "Notes:\n"
                  "• requestReview() is store-controlled and may not always show a dialog.\n"
                  "• The entitlement ID must match the RevenueCat entitlement identifier exactly.\n"
                  "• Use different API keys for Android and iOS.",
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key, required this.onDismissed});

  final Future<void> Function() onDismissed;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Paywall")),
      body: PaywallView(
        onDismiss: () async {
          Navigator.pop(context);
          await onDismissed();
        },
      ),
    );
  }
}
