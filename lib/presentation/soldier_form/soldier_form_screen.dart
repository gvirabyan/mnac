import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/constants/app_sizes.dart';
import '../../core/di/providers.dart';
import '../../core/constants/service_constants.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/soldier_profile.dart';
import '../shared/state/settings_controller.dart';
import '../shared/state/soldiers_controller.dart';
import '../shared/widgets/app_date_picker.dart';
import '../shared/widgets/glass_card.dart';
import '../shared/widgets/gradient_scaffold.dart';
import '../shared/widgets/primary_button.dart';
import 'widgets/photo_picker_tile.dart';

/// A single-screen form to add a new soldier or edit the existing one.
///
/// Captures a profile photo (optional) and the service period as two dates —
/// start and discharge. Picking a start date auto-fills the discharge date to
/// 1.5 years and one day (Armenia's current service length); the discharge
/// date can then be changed freely.
class SoldierFormScreen extends ConsumerStatefulWidget {
  const SoldierFormScreen({super.key, this.existing});

  /// The profile to edit, or null to create a new one.
  final SoldierProfile? existing;

  @override
  ConsumerState<SoldierFormScreen> createState() => _SoldierFormScreenState();
}

class _SoldierFormScreenState extends ConsumerState<SoldierFormScreen> {
  static const _uuid = Uuid();

  final TextEditingController _nameController = TextEditingController();
  late DateTime _startDate;
  late DateTime _endDate;
  late String? _photoPath;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _nameController.text = existing.name ?? '';
      _startDate = existing.serviceStart;
      _endDate = existing.dischargeDate;
      _photoPath = existing.photoPath;
    } else {
      _startDate = DateTime.now();
      _endDate = _defaultDischarge(_startDate);
      _photoPath = null;
    }
  }

  /// The default discharge date: 1.5 years and one day after [start], on the
  /// calendar (so a daylight-saving change can't shift it by an hour into
  /// another day), keeping [start]'s time of day.
  static DateTime _defaultDischarge(DateTime start) {
    final d = AppDateUtils.addMonths(
      start,
      ServiceConstants.defaultServiceMonths,
    );
    return DateTime(
      d.year,
      d.month,
      d.day + ServiceConstants.defaultServiceExtraDays,
      d.hour,
      d.minute,
      d.second,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showAppDatePicker(
      context: context,
      initialDate: _startDate.isAfter(now) ? now : _startDate,
      // The picker needs bounds; these are far enough not to limit anyone.
      firstDate: DateTime(1950),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        // Auto-fill discharge to +1.5 years and a day (still editable
        // below).
        _endDate = _defaultDischarge(picked);
      });
    }
  }

  Future<void> _pickEndDate() async {
    final initial = _endDate.isAfter(_startDate)
        ? _endDate
        : _startDate.add(const Duration(days: 1));
    final picked = await showAppDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _startDate.add(const Duration(days: 1)),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _endDate = picked);
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.errNameRequired)));
      return;
    }
    if (!_endDate.isAfter(_startDate)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.errEndBeforeStart)));
      return;
    }
    // Calendar days, not elapsed ones: a start carrying a time of day (the
    // form's default is "now") would otherwise lose a day on every save, and
    // the discharge date would creep backwards.
    final durationDays = AppDateUtils.daysBetween(_startDate, _endDate);

    final SoldierProfile profile;
    if (_isEdit) {
      profile = widget.existing!.copyWith(
        name: name,
        serviceStart: _startDate,
        serviceDurationDays: durationDays,
        photoPath: _photoPath,
        clearPhoto: _photoPath == null,
      );
    } else {
      profile = SoldierProfile(
        id: _uuid.v4(),
        name: name,
        serviceStart: _startDate,
        serviceDurationDays: durationDays,
        photoPath: _photoPath,
        createdAt: DateTime.now(),
      );
    }

    await ref.read(soldiersControllerProvider.notifier).addOrUpdate(profile);
    final existing = widget.existing;
    if (existing != null &&
        (existing.serviceStart != profile.serviceStart ||
            existing.serviceDurationDays != profile.serviceDurationDays)) {
      // New dates can put already-celebrated milestones back in the future;
      // forget those, or they would pass unannounced when they come round.
      // Done after saving: against the old dates, the pruned set would make
      // the milestones still reached there look new for a moment.
      final progress = ref.read(computeServiceProgressProvider)(
        profile,
        DateTime.now(),
      );
      await ref
          .read(settingsControllerProvider.notifier)
          .forgetMilestonesNotReached(
            profile.id,
            ref.read(computeMilestonesProvider).unlockedIds(progress),
          );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return GradientScaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? AppStrings.settingsEditProfile : AppStrings.formAddTitle,
        ),
      ),
      // One screen, no scrolling: the photo and name, the dates, and the
      // save button held at the bottom (it rises above the keyboard).
      body: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSizes.screenPadding,
            AppSizes.md,
            AppSizes.screenPadding,
            AppSizes.lg,
          ),
          child: Column(
            children: [
              // The photo and the name share one row: who this is, at a glance.
              Row(
                children: [
                  PhotoPickerTile(
                    photoPath: _photoPath,
                    onChanged: (path) => setState(() => _photoPath = path),
                  ),
                  const SizedBox(width: AppSizes.md),
                  Expanded(
                    child: _NameField(
                      controller: _nameController,
                      onSubmitted: (_) => _save(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.lg),
              // Both dates in one card, each labelled in its own row.
              GlassCard(
                padding: EdgeInsets.zero,
                radius: AppSizes.radiusMd,
                child: Column(
                  children: [
                    _DateRow(
                      label: AppStrings.formStartTitle,
                      date: _startDate,
                      onTap: _pickStartDate,
                    ),
                    Divider(
                      height: 1,
                      indent: AppSizes.md,
                      endIndent: AppSizes.md,
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.08),
                    ),
                    _DateRow(
                      label: AppStrings.formEndTitle,
                      date: _endDate,
                      icon: Icons.flag_rounded,
                      onTap: _pickEndDate,
                    ),
                  ],
                ),
              ),
              const Spacer(),
              PrimaryButton(label: AppStrings.save, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}

/// The name, with its label over the field inside one compact glass card.
class _NameField extends StatelessWidget {
  const _NameField({required this.controller, this.onSubmitted});

  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      radius: AppSizes.radiusMd,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.md,
        vertical: AppSizes.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.formNameTitle,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSizes.xxs),
          TextField(
            controller: controller,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted,
            style: theme.textTheme.titleMedium,
            decoration: InputDecoration(
              isCollapsed: true,
              border: InputBorder.none,
              hintText: AppStrings.formNameHint,
            ),
          ),
        ],
      ),
    );
  }
}

/// One date in the dates card: an icon, its label over the date, and a
/// pencil; the whole row opens the date picker.
class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.label,
    required this.date,
    required this.onTap,
    this.icon = Icons.calendar_month_rounded,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSizes.md,
            vertical: AppSizes.sm,
          ),
          child: Row(
            children: [
              Icon(icon, color: theme.colorScheme.primary),
              const SizedBox(width: AppSizes.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppDateUtils.formatLong(date),
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.edit_outlined,
                size: AppSizes.iconSm,
                color: theme.colorScheme.outline,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
