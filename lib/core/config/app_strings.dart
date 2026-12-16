import '../../features/converter/domain/unit_model.dart';

/// Centralized UI strings supporting English (default) and Myanmar (`မြန်မာ`).
class AppStrings {
  AppStrings._();

  static bool isMyanmar = false;

  // Calculator & History
  static String get viewHistory => isMyanmar ? 'မှတ်တမ်းကြည့်ရန်' : 'View History';
  static String get saleHistory => isMyanmar ? 'အရောင်းမှတ်တမ်း' : 'Sale History';
  static String get clearAllHistory => isMyanmar ? 'မှတ်တမ်းအကုန်ဖျက်ရန်' : 'Clear All History';
  static String get searchByDate => isMyanmar ? 'ရက်စွဲဖြင့်ရှာရန်' : 'Search by date';
  static String get today => isMyanmar ? 'ယနေ့' : 'Today';
  static String get yesterday => isMyanmar ? 'မနေ့' : 'Yesterday';
  static String get total => isMyanmar ? 'စုစုပေါင်း' : 'Total';

  static const Map<int, String> _myanmarWeekdays = {
    DateTime.monday: 'တနင်္လာနေ့',
    DateTime.tuesday: 'အင်္ဂါနေ့',
    DateTime.wednesday: 'ဗုဒ္ဓဟူးနေ့',
    DateTime.thursday: 'ကြာသပတေးနေ့',
    DateTime.friday: 'သောကြာနေ့',
    DateTime.saturday: 'စနေနေ့',
    DateTime.sunday: 'တနင်္ဂနွေနေ့',
  };

  static String weekdayName(int weekday) => _myanmarWeekdays[weekday] ?? '';
  static String get deleteRecord => isMyanmar ? 'မှတ်တမ်းဖျက်ရန်' : 'Delete record';
  static String get savedResults => isMyanmar ? 'နောက်ဆုံးမှတ်တမ်း' : 'Saved Results';
  static String get paid => isMyanmar ? 'ပေးငွေ' : 'Paid';

  static String saleCountText(int count) {
    if (isMyanmar) return '$count အရောင်း';
    return '$count ${count == 1 ? 'sale' : 'sales'}';
  }

  // Unit Converter categories & sections
  static String get categories => isMyanmar ? 'အမျိုးအစားများ' : 'Categories';
  static String get other => isMyanmar ? 'တခြား' : 'Other';

  static const Map<UnitCategoryId, String> _myanmarCategoryNames = {
    UnitCategoryId.weight: 'အလေးချိန်',
    UnitCategoryId.currency: 'ငွေကြေး',
    UnitCategoryId.volume: 'ထုထည်',
    UnitCategoryId.length: 'အတိုင်းအတာ',
  };

  static const Map<String, String> _myanmarUnitNames = {
    'mg': 'မီလီဂရမ်',
    'g': 'ဂရမ်',
    'kg': 'ကီလိုဂရမ်',
    't': 'တန်',
    'oz': 'အောင်စ',
    'lb': 'ပေါင်',
    'kt': 'ကျပ်သား',
    'pt': 'ပိဿာ',
    'in': 'လက်မ',
    'ft': 'ပေ',
    'yd': 'ကိုက်',
    'mi': 'မိုင်',
  };

  static String categoryName(UnitCategoryId id, String englishName) {
    if (!isMyanmar) return englishName;
    return _myanmarCategoryNames[id] ?? englishName;
  }

  static String unitName(UnitDefinition unit) {
    if (!isMyanmar) return unit.name;
    return _myanmarUnitNames[unit.id] ?? unit.name;
  }

  /// Localized Burmese label regardless of current mode (used for bilingual search matching).
  static String? myanmarCategoryNameOrNull(UnitCategoryId id) => _myanmarCategoryNames[id];
  static String? myanmarUnitNameOrNull(String unitId) => _myanmarUnitNames[unitId];
}
