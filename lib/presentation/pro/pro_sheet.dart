import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart'
    show Package, PackageType;
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_gradients.dart';
import '../../domain/entities/diary_entry.dart';
import '../../services/pro_service.dart';
import '../shared/widgets/gradient_button.dart';

/// Apple's standard terms, which apply to apps without their own.
final _termsUrl = Uri.parse(
  'https://www.apple.com/legal/internet-services/itunes/dev/stdeula/',
);
final _privacyUrl = Uri.parse(
  'https://gvirabyan.github.io/mnac-support/privacy.html',
);

/// Offers Pro. True when it was bought or restored.
Future<bool> showProSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => const _ProSheet(),
    ) ??
    false;

class _ProSheet extends ConsumerStatefulWidget {
  const _ProSheet();

  @override
  ConsumerState<_ProSheet> createState() => _ProSheetState();
}

class _ProSheetState extends ConsumerState<_ProSheet> {
  List<Package> _plans = const [];

  /// True while the prices load or the store is at work.
  bool _busy = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final plans = await ref.read(proProvider.notifier).loadPlans();
    if (!mounted) return;
    setState(() {
      _plans = plans;
      _busy = false;
      _message = plans.isEmpty ? AppStrings.proStoreUnavailable : null;
    });
  }

  /// Runs [action], then shows the message it ends with, if any.
  Future<void> _run(Future<String?> Function(ProService pro) action) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    final message = await action(ref.read(proProvider.notifier));
    if (!mounted) return;
    setState(() {
      _busy = false;
      _message = message;
    });
  }

  Future<void> _buy(Package plan) => _run(
        (pro) async => switch (await pro.buy(plan)) {
          ProPurchase.bought || ProPurchase.canceled => null,
          ProPurchase.pending => AppStrings.proPending,
          ProPurchase.failed => AppStrings.errorGeneric,
        },
      );

  Future<void> _restore() => _run(
        (pro) async =>
            await pro.restore(askStore: true) ? null : AppStrings.proNotFound,
      );

  static String _label(Package plan) {
    final price = plan.storeProduct.priceString;
    return switch (plan.packageType) {
      PackageType.monthly => AppStrings.proMonthly(price),
      PackageType.annual => AppStrings.proYearly(price),
      _ => '${plan.storeProduct.title} · $price',
    };
  }

  @override
  Widget build(BuildContext context) {
    // However Pro arrives, the sheet has done its job. Not when already on
    // its way out, or the pop would take the screen underneath.
    ref.listen(proProvider, (_, owned) {
      if (owned && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop(true);
      }
    });

    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        AppSizes.screenPadding,
        0,
        AppSizes.screenPadding,
        AppSizes.md + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.proTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSizes.md),
          _Benefit(AppStrings.proNoAds),
          if (DiaryEntry.photosEnabled)
            _Benefit(AppStrings.proPhotos(DiaryEntry.proPhotos)),
          if (_message case final message?) ...[
            const SizedBox(height: AppSizes.sm),
            Text(message, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSizes.md),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(bottom: AppSizes.md),
              child: Center(
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          for (final plan in _plans) ...[
            // In the app's sunset: buying is the one thing this sheet is for.
            GradientButton(
              gradient: AppGradients.sunset,
              label: _label(plan),
              onPressed: _busy ? null : () => _buy(plan),
            ),
            const SizedBox(height: AppSizes.sm),
          ],
          // Apple wants the renewal terms and both links next to the price.
          Text(
            AppStrings.proRenews,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          TextButton(
            onPressed: _busy ? null : _restore,
            child: Text(AppStrings.proRestore),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(
                onPressed: () => launchUrl(_termsUrl),
                child: Text(AppStrings.proTerms),
              ),
              TextButton(
                onPressed: () => launchUrl(_privacyUrl),
                child: Text(AppStrings.settingsPrivacy),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Benefit extends StatelessWidget {
  const _Benefit(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSizes.sm),
      child: Row(
        children: [
          Icon(Icons.check_rounded, color: theme.colorScheme.primary),
          const SizedBox(width: AppSizes.sm),
          Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
