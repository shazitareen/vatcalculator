import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/calculation.dart';
import '../utils/storage_service.dart';

// Country VAT Data
class CountryVat {
  final String name;
  final String flag;
  final double standardRate;
  final String? note;

  const CountryVat({
    required this.name,
    required this.flag,
    required this.standardRate,
    this.note,
  });
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final StorageService _storageService = StorageService();

  // Controllers
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _vatController = TextEditingController();
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );
  final TextEditingController _customVatController = TextEditingController();

  // Calculation Mode: 0 = Add VAT, 1 = Remove VAT, 2 = Target Total (Reverse)
  int _calculationMode = 0;

  // Results
  double _resultVat = 0.0;
  double _resultTotal = 0.0;
  double _resultBase = 0.0;
  String _currency = 'USD';
  bool _hasCalculated = false;
  bool _showCustomVat = false;
  String? _selectedCountry;

  // Country Presets
  static const List<CountryVat> _countryPresets = [
    CountryVat(name: 'UK', flag: '🇬🇧', standardRate: 20.0),
    CountryVat(
      name: 'USA',
      flag: '🇺🇸',
      standardRate: 0.0,
      note: 'No federal VAT',
    ),
    CountryVat(name: 'Germany', flag: '🇩🇪', standardRate: 19.0),
    CountryVat(name: 'France', flag: '🇫🇷', standardRate: 20.0),
    CountryVat(name: 'Italy', flag: '🇮🇹', standardRate: 22.0),
    CountryVat(name: 'Spain', flag: '🇪🇸', standardRate: 21.0),
    CountryVat(name: 'Netherlands', flag: '🇳🇱', standardRate: 21.0),
    CountryVat(name: 'Belgium', flag: '🇧🇪', standardRate: 21.0),
    CountryVat(name: 'Ireland', flag: '🇮🇪', standardRate: 23.0),
    CountryVat(
      name: 'Canada',
      flag: '🇨🇦',
      standardRate: 5.0,
      note: 'GST only',
    ),
    CountryVat(
      name: 'Australia',
      flag: '🇦🇺',
      standardRate: 10.0,
      note: 'GST',
    ),
    CountryVat(name: 'Switzerland', flag: '🇨🇭', standardRate: 7.7),
  ];

  final List<double> _quickVatRates = [5.0, 7.5, 10.0, 15.0, 20.0, 23.0];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final defaultVat = await _storageService.getDefaultVat();
    final currency = await _storageService.getCurrency();

    if (mounted) {
      setState(() {
        if (_vatController.text.isEmpty) {
          _vatController.text = defaultVat.toStringAsFixed(0);
        }
        _currency = currency;
      });
    }
  }

  void _calculate() {
    FocusScope.of(context).unfocus();

    final double amount = double.tryParse(_amountController.text) ?? 0.0;
    final double vatPercent = double.tryParse(_vatController.text) ?? 20.0;
    final int quantity = int.tryParse(_quantityController.text) ?? 1;

    if (amount <= 0 || vatPercent < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter valid positive numbers')),
      );
      return;
    }

    double vatAmount = 0.0;
    double totalAmount = 0.0;
    double baseAmount = 0.0;

    switch (_calculationMode) {
      case 0: // Add VAT
        baseAmount = amount * quantity;
        vatAmount = baseAmount * (vatPercent / 100);
        totalAmount = baseAmount + vatAmount;
        break;
      case 1: // Remove VAT
        totalAmount = amount * quantity;
        baseAmount = totalAmount / (1 + (vatPercent / 100));
        vatAmount = totalAmount - baseAmount;
        break;
      case 2: // Target Total (Reverse Calculator)
        totalAmount = amount * quantity; // User enters desired total
        baseAmount = totalAmount / (1 + (vatPercent / 100));
        vatAmount = totalAmount - baseAmount;
        break;
    }

    setState(() {
      _resultBase = baseAmount;
      _resultVat = vatAmount;
      _resultTotal = totalAmount;
      _hasCalculated = true;
    });

    // Save to history (except for Target Total mode as it's a what-if calculation)
    if (_calculationMode != 2) {
      final calculation = Calculation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        dateTime: DateTime.now(),
        amount: amount * quantity,
        vatPercentage: vatPercent,
        quantity: quantity,
        vatAmount: vatAmount,
        totalAmount: totalAmount,
        isAddMode: _calculationMode == 0,
      );
      _storageService.saveCalculation(calculation);
    }
  }

  void _reset() async {
    _amountController.clear();
    _quantityController.text = '1';
    _customVatController.clear();
    setState(() {
      _hasCalculated = false;
      _showCustomVat = false;
      _selectedCountry = null;
    });
    final defaultVat = await _storageService.getDefaultVat();
    setState(() {
      _vatController.text = defaultVat.toStringAsFixed(0);
    });
  }

  void _copyResult() {
    if (!_hasCalculated) return;

    final formatter = NumberFormat("#,##0.00", "en_US");
    String modeText = _calculationMode == 0
        ? 'Add VAT'
        : (_calculationMode == 1 ? 'Remove VAT' : 'Target Total');
    String text =
        """
VAT Calculation Details:
Mode: $modeText
Base Amount: $_currency ${formatter.format(_resultBase)}
VAT Amount: $_currency ${formatter.format(_resultVat)}
Total: $_currency ${formatter.format(_resultTotal)}
""";
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Result copied to clipboard')));
  }

  void _applyCustomVat() {
    final customVat = double.tryParse(_customVatController.text);
    if (customVat != null && customVat >= 0 && customVat <= 100) {
      setState(() {
        _vatController.text = customVat.toStringAsFixed(
          customVat % 1 == 0 ? 0 : 1,
        );
        _showCustomVat = false;
        _customVatController.clear();
        _selectedCountry = null;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid VAT rate (0-100)')),
      );
    }
  }

  void _selectCountry(CountryVat country) {
    setState(() {
      _selectedCountry = country.name;
      _vatController.text = country.standardRate.toStringAsFixed(
        country.standardRate % 1 == 0 ? 0 : 1,
      );
    });
    Navigator.pop(context);

    if (country.note != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${country.flag} ${country.name}: ${country.note}'),
        ),
      );
    }
  }

  void _showCountryPicker() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Select Country',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: _countryPresets.length,
                itemBuilder: (context, index) {
                  final country = _countryPresets[index];
                  final isSelected = _selectedCountry == country.name;
                  return ListTile(
                    leading: Text(
                      country.flag,
                      style: const TextStyle(fontSize: 28),
                    ),
                    title: Text(country.name),
                    subtitle: country.note != null
                        ? Text(
                            country.note!,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          )
                        : null,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${country.standardRate % 1 == 0 ? country.standardRate.toStringAsFixed(0) : country.standardRate.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : null,
                            ),
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.check_circle,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ],
                      ],
                    ),
                    onTap: () => _selectCountry(country),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'VAT Calculator',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Calculation Mode Selector (3 options)
            _buildModeSelector(colorScheme),
            const SizedBox(height: 20),

            // Country Preset Button
            _buildCountryButton(),
            const SizedBox(height: 16),

            // Amount Input
            _buildTextField(
              label: _calculationMode == 2
                  ? 'Target Total ($_currency)'
                  : 'Amount ($_currency)',
              controller: _amountController,
              icon: Icons.attach_money,
              hint: _calculationMode == 2 ? 'Enter desired total' : null,
            ),
            const SizedBox(height: 16),

            // VAT and Quantity Row
            Row(
              children: [
                Expanded(
                  child: _buildTextField(
                    label: 'VAT %',
                    controller: _vatController,
                    icon: Icons.percent,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildTextField(
                    label: 'Qty',
                    controller: _quantityController,
                    icon: Icons.numbers,
                  ),
                ),
              ],
            ),

            // Quick VAT Rates
            const SizedBox(height: 16),
            _buildQuickVatChips(),

            // Custom VAT Input
            if (_showCustomVat) ...[
              const SizedBox(height: 12),
              _buildCustomVatInput(),
            ],

            const SizedBox(height: 24),

            // Action Buttons
            _buildActionButtons(),

            const SizedBox(height: 24),

            // Result Card
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.1),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                );
              },
              child: _hasCalculated
                  ? _buildResultCard()
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildModeSelector(ColorScheme colorScheme) {
    final modes = [
      {'title': 'Add VAT', 'icon': Icons.add_circle_outline},
      {'title': 'Remove VAT', 'icon': Icons.remove_circle_outline},
      {'title': 'Target Total', 'icon': Icons.gps_fixed},
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: modes.asMap().entries.map((entry) {
          final index = entry.key;
          final mode = entry.value;
          final isSelected = _calculationMode == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _calculationMode = index;
                  _hasCalculated = false;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: isSelected ? colorScheme.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.green.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : [],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      mode['icon'] as IconData,
                      size: 20,
                      color: isSelected
                          ? colorScheme.onPrimary
                          : colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      mode['title'] as String,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isSelected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildCountryButton() {
    final colorScheme = Theme.of(context).colorScheme;
    CountryVat? selectedCountryData;
    if (_selectedCountry != null) {
      selectedCountryData = _countryPresets.firstWhere(
        (c) => c.name == _selectedCountry,
      );
    }

    return OutlinedButton.icon(
      onPressed: _showCountryPicker,
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        side: BorderSide(color: colorScheme.outline.withOpacity(0.5)),
      ),
      icon: Text(
        selectedCountryData?.flag ?? '🌍',
        style: const TextStyle(fontSize: 20),
      ),
      label: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            selectedCountryData?.name ?? 'Select Country for VAT Rate',
            style: TextStyle(
              color: selectedCountryData != null
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
            ),
          ),
          Icon(Icons.arrow_drop_down, color: colorScheme.onSurfaceVariant),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: Theme.of(context).colorScheme.outline),
        ),
        filled: true,
        fillColor: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      ),
    );
  }

  Widget _buildQuickVatChips() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ..._quickVatRates.map((rate) {
          final rateStr = rate % 1 == 0
              ? rate.toStringAsFixed(0)
              : rate.toStringAsFixed(1);
          final isSelected = _vatController.text == rateStr;
          return ChoiceChip(
            label: Text("$rateStr%"),
            selected: isSelected,
            onSelected: (selected) {
              setState(() {
                _vatController.text = rateStr;
                _selectedCountry = null;
              });
            },
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            showCheckmark: false,
          );
        }),
        ActionChip(
          avatar: Icon(_showCustomVat ? Icons.close : Icons.edit, size: 18),
          label: const Text('Custom'),
          onPressed: () => setState(() => _showCustomVat = !_showCustomVat),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ],
    );
  }

  Widget _buildCustomVatInput() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _customVatController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Custom VAT %',
              hintText: 'e.g. 12.5',
              prefixIcon: const Icon(Icons.edit),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: _applyCustomVat,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            onPressed: _calculate,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.calculate_rounded),
            label: const Text(
              'CALCULATE',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton(
            onPressed: _reset,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text('RESET'),
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard() {
    final formatter = NumberFormat("#,##0.00", "en_US");
    final colorScheme = Theme.of(context).colorScheme;

    String modeLabel = _calculationMode == 0
        ? 'Add VAT'
        : (_calculationMode == 1 ? 'Remove VAT' : 'Target Total');
    IconData modeIcon = _calculationMode == 0
        ? Icons.add_circle
        : (_calculationMode == 1 ? Icons.remove_circle : Icons.gps_fixed);

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(modeIcon, size: 20, color: colorScheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      modeLabel,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                IconButton.filledTonal(
                  onPressed: _copyResult,
                  icon: const Icon(Icons.copy_rounded, size: 20),
                  tooltip: "Copy Result",
                ),
              ],
            ),
            const Divider(height: 24),

            // Base Amount
            _buildResultRow(
              _calculationMode == 2 ? "Required Base Price" : "Base Amount",
              _resultBase,
              formatter,
              color: colorScheme.secondary,
              highlight: _calculationMode == 2,
            ),
            const SizedBox(height: 12),

            // VAT Amount
            _buildResultRow(
              "VAT Amount",
              _resultVat,
              formatter,
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 12),

            // Total Amount
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _buildResultRow(
                "Total Amount",
                _resultTotal,
                formatter,
                isHighlight: true,
                color: colorScheme.onPrimaryContainer,
              ),
            ),

            // Reverse Calculator Explanation
            if (_calculationMode == 2) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: colorScheme.tertiary,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'To achieve a total of $_currency ${formatter.format(_resultTotal)}, set your base price to $_currency ${formatter.format(_resultBase)}',
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildResultRow(
    String label,
    double val,
    NumberFormat formatter, {
    bool isHighlight = false,
    bool highlight = false,
    Color? color,
  }) {
    final shouldHighlight = isHighlight || highlight;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: shouldHighlight ? 16 : 14,
            color: shouldHighlight
                ? color!.withValues(alpha: 0.1)
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          "$_currency ${formatter.format(val)}",
          style: TextStyle(
            fontSize: shouldHighlight ? 24 : 18,
            fontWeight: FontWeight.bold,
            color: color ?? Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
