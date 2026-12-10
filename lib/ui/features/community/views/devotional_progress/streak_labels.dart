import '../../../../../l10n/locale.dart';

String streakDaysLabel(int days) =>
    days == 1 ? tr('1 día') : tr('{{p0}} días', {'p0': days});
