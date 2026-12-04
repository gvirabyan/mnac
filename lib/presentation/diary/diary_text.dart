import '../../core/l10n/app_strings.dart';
import '../../core/utils/date_utils.dart';
import '../../domain/entities/soldier_profile.dart';

/// Which day of [soldier]'s service [date] is, e.g. "Day 214 of service";
/// null outside the service.
String? serviceDayText(SoldierProfile soldier, DateTime date) {
  final day = AppDateUtils.daysBetween(soldier.serviceStart, date) + 1;
  if (day < 1 || AppDateUtils.daysBetween(date, soldier.dischargeDate) < 0) {
    return null;
  }
  return AppStrings.customMilestoneServiceDay(day);
}
