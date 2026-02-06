import 'package:flutter/material.dart';
import '../main.dart';
import '../utils/storage_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService _storageService = StorageService();
  double _defaultVat = 20.0;
  String _currency = 'USD';
  int _themeMode = 0; // 0 = system, 1 = light, 2 = dark
  bool _showVatInfo = false;

  final List<double> _vatOptions = [
    5.0,
    7.5,
    10.0,
    12.5,
    15.0,
    17.5,
    20.0,
    23.0,
    25.0,
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final vat = await _storageService.getDefaultVat();
    final currency = await _storageService.getCurrency();
    final themeMode = await _storageService.getThemeMode();
    setState(() {
      _defaultVat = vat;
      _currency = currency;
      _themeMode = themeMode;
    });
  }

  void _setTheme(int mode) {
    setState(() => _themeMode = mode);
    _storageService.saveThemeMode(mode);

    // Update app theme
    ThemeMode themeMode;
    switch (mode) {
      case 1:
        themeMode = ThemeMode.light;
        break;
      case 2:
        themeMode = ThemeMode.dark;
        break;
      default:
        themeMode = ThemeMode.system;
    }
    MyApp.setThemeMode(context, themeMode);
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Appearance Section
          _buildSectionHeader("Appearance"),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.dark_mode),
                  title: const Text("Theme"),
                  subtitle: Text(_getThemeLabel(_themeMode)),
                  trailing: SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(
                        value: 0,
                        icon: Icon(Icons.brightness_auto, size: 18),
                      ),
                      ButtonSegment(
                        value: 1,
                        icon: Icon(Icons.light_mode, size: 18),
                      ),
                      ButtonSegment(
                        value: 2,
                        icon: Icon(Icons.dark_mode, size: 18),
                      ),
                    ],
                    selected: {_themeMode},
                    onSelectionChanged: (Set<int> selection) {
                      _setTheme(selection.first);
                    },
                    showSelectedIcon: false,
                    style: ButtonStyle(visualDensity: VisualDensity.compact),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // General Settings
          _buildSectionHeader("General"),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.percent),
                  title: const Text("Default VAT Rate"),
                  subtitle: const Text("Applied when app starts or resets"),
                  trailing: DropdownButton<double>(
                    value: _vatOptions.contains(_defaultVat)
                        ? _defaultVat
                        : _vatOptions.first,
                    underline: const SizedBox(),
                    items: _vatOptions.map((e) {
                      return DropdownMenuItem(
                        value: e,
                        child: Text(
                          "${e % 1 == 0 ? e.toStringAsFixed(0) : e.toStringAsFixed(1)}%",
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _defaultVat = val);
                        _storageService.saveDefaultVat(val);
                      }
                    },
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.attach_money),
                  title: const Text("Currency"),
                  subtitle: const Text("Display currency for amounts"),
                  trailing: DropdownButton<String>(
                    value: _currency,
                    underline: const SizedBox(),
                    items: ['USD', 'GBP', 'EUR', 'CAD', 'AUD', 'CHF'].map((e) {
                      return DropdownMenuItem(value: e, child: Text(e));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _currency = val);
                        _storageService.saveCurrency(val);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // About VAT Section
          _buildSectionHeader("Learn"),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text("About VAT"),
                  subtitle: const Text("Learn how VAT works"),
                  trailing: Icon(
                    _showVatInfo ? Icons.expand_less : Icons.expand_more,
                  ),
                  onTap: () => setState(() => _showVatInfo = !_showVatInfo),
                ),
                if (_showVatInfo)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(),
                        const SizedBox(height: 8),
                        _buildVatInfoItem(
                          "What is VAT?",
                          "VAT (Value Added Tax) is a consumption tax placed on products at each stage of production where value is added. It's used in over 160 countries worldwide.",
                        ),
                        const SizedBox(height: 16),
                        _buildVatInfoItem(
                          "Standard VAT Rates",
                          "• UK: 20% (standard), 5% (reduced), 0% (zero-rated)\n"
                              "• EU Average: 21%\n"
                              "• USA: No federal VAT (sales tax varies by state)\n"
                              "• Canada: 5% GST + Provincial taxes",
                        ),
                        const SizedBox(height: 16),
                        _buildVatInfoItem(
                          "Add VAT vs Remove VAT",
                          "• Add VAT: Calculates the final price including VAT from a net (before-tax) amount.\n"
                              "• Remove VAT: Extracts the net amount and VAT from a gross (VAT-inclusive) price.",
                        ),
                        const SizedBox(height: 16),
                        _buildVatInfoItem(
                          "VAT Calculation Formula",
                          "• Add VAT: Total = Price × (1 + VAT%/100)\n"
                              "• Remove VAT: Net = Price ÷ (1 + VAT%/100)\n"
                              "• VAT Amount = Total - Net",
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // App Info
          _buildSectionHeader("About"),
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.calculate),
                  title: const Text("VAT Calculator"),
                  subtitle: const Text("Version 1.0.0"),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.code),
                  title: const Text("Made for UK & US Users"),
                  subtitle: const Text("Simple, fast VAT calculations"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getThemeLabel(int mode) {
    switch (mode) {
      case 1:
        return 'Light';
      case 2:
        return 'Dark';
      default:
        return 'System';
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Theme.of(context).colorScheme.primary,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildVatInfoItem(String title, String content) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 4),
        Text(
          content,
          style: TextStyle(
            fontSize: 13,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}
