import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/l10n/app_strings.dart';
import '../../domain/entities/diary_entry.dart';
import '../../services/pro_service.dart';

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
  ProductDetails? _product;

  /// True while the price loads or the store is at work.
  bool _busy = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final product = await ref.read(proProvider.notifier).loadProduct();
    if (!mounted) return;
    setState(() {
      _product = product;
      _busy = false;
      _message = product == null ? AppStrings.proStoreUnavailable : null;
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

  Future<void> _buy(ProductDetails product) => _run(
        (pro) async => switch (await pro.buy(product)) {
          ProPurchase.bought || ProPurchase.canceled => null,
          ProPurchase.pending => AppStrings.proPending,
          ProPurchase.failed => AppStrings.errorGeneric,
        },
      );

  Future<void> _restore() => _run(
        (pro) async =>
            await pro.restore(askStore: true) ? null : AppStrings.proNotFound,
      );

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
    final product = _product;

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
          _Benefit(AppStrings.proPhotos(DiaryEntry.proPhotos)),
          _Benefit(AppStrings.proOnce),
          if (_message case final message?) ...[
            const SizedBox(height: AppSizes.sm),
            Text(message, style: theme.textTheme.bodyMedium),
          ],
          const SizedBox(height: AppSizes.md),
          FilledButton(
            onPressed: _busy || product == null ? null : () => _buy(product),
            child: _busy
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    product == null
                        ? AppStrings.proBuy
                        : '${AppStrings.proBuy} · ${product.price}',
                  ),
          ),
          TextButton(
            onPressed: _busy ? null : _restore,
            child: Text(AppStrings.proRestore),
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
