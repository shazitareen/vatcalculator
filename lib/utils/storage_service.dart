import 'package:shared_preferences/shared_preferences.dart';
import '../models/calculation.dart';

class StorageService {
  static const String _historyKey = 'calculation_history';
  static const String _defaultVatKey = 'default_vat_percentage';
  static const String _currencyKey = 'selected_currency';
  static const String _themeModeKey = 'theme_mode';
  static const String _onboardingCompleteKey = 'onboarding_complete';

  // ===== CALCULATION HISTORY =====

  Future<void> saveCalculation(Calculation calculation) async {
    final prefs = await SharedPreferences.getInstance();
    final List<Calculation> currentHistory = await getHistory();

    currentHistory.insert(0, calculation);

    if (currentHistory.length > 15) {
      currentHistory.removeLast();
    }

    await prefs.setString(_historyKey, Calculation.encodeList(currentHistory));
  }

  Future<List<Calculation>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonString = prefs.getString(_historyKey);
    if (jsonString == null) return [];

    try {
      return Calculation.decodeList(jsonString);
    } catch (e) {
      return [];
    }
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }

  Future<void> updateHistory(List<Calculation> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, Calculation.encodeList(history));
  }

  // ===== VAT SETTINGS =====

  Future<void> saveDefaultVat(double vat) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_defaultVatKey, vat);
  }

  Future<double> getDefaultVat() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_defaultVatKey) ?? 20.0;
  }

  // ===== CURRENCY =====

  Future<void> saveCurrency(String currency) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currencyKey, currency);
  }

  Future<String> getCurrency() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currencyKey) ?? 'USD';
  }

  // ===== THEME MODE =====
  // 0 = system, 1 = light, 2 = dark

  Future<void> saveThemeMode(int mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_themeModeKey, mode);
  }

  Future<int> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_themeModeKey) ?? 0; // Default to system
  }

  // ===== ONBOARDING =====

  Future<void> setOnboardingComplete(bool complete) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingCompleteKey, complete);
  }

  Future<bool> isOnboardingComplete() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingCompleteKey) ?? false;
  }
}
