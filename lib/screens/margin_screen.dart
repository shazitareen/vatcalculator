import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../utils/storage_service.dart';

class MarginScreen extends StatefulWidget {
  const MarginScreen({super.key});

  @override
  State<MarginScreen> createState() => _MarginScreenState();
}

class _MarginScreenState extends State<MarginScreen> {
  final StorageService _storageService = StorageService();

  final TextEditingController _costController = TextEditingController();
  final TextEditingController _sellingController = TextEditingController();
  final TextEditingController _vatController = TextEditingController();

  String _currency = 'USD';
  bool _hasCalculated = false;
  bool _includeVatInSelling = true;

  // Results
  double _profit = 0;
  double _marginPercent = 0;
  double _markupPercent = 0;
  double _vatAmount = 0;
  double _sellingExVat = 0;
  double _sellingIncVat = 0;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final currency = await _storageService.getCurrency();
    final defaultVat = await _storageService.getDefaultVat();
    if (mounted) {
      setState(() {
        _currency = currency;
        if (_vatController.text.isEmpty) {
          _vatController.text = defaultVat.toStringAsFixed(0);
        }
      });
    }
  }

  void _calculate() {
    FocusScope.of(context).unfocus();

    final cost = double.tryParse(_costController.text) ?? 0;
    final selling = double.tryParse(_sellingController.text) ?? 0;
    final vatPercent = double.tryParse(_vatController.text) ?? 0;

    if (cost <= 0 || selling <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter valid cost and selling prices'),
        ),
      );
      return;
    }

    double sellingExVat, sellingIncVat, vatAmount;

    if (_includeVatInSelling) {
      // Selling price includes VAT
      sellingIncVat = selling;
      sellingExVat = selling / (1 + vatPercent / 100);
      vatAmount = sellingIncVat - sellingExVat;
    } else {
      // Selling price excludes VAT
      sellingExVat = selling;
      vatAmount = selling * (vatPercent / 100);
      sellingIncVat = selling + vatAmount;
    }

    final profit = sellingExVat - cost;
    final marginPercent = (profit / sellingExVat) * 100;
    final markupPercent = (profit / cost) * 100;

    setState(() {
      _profit = profit;
      _marginPercent = marginPercent;
      _markupPercent = markupPercent;
      _vatAmount = vatAmount;
      _sellingExVat = sellingExVat;
      _sellingIncVat = sellingIncVat;
      _hasCalculated = true;
    });
  }

  void _reset() {
    _costController.clear();
    _sellingController.clear();
    setState(() {
      _hasCalculated = false;
    });
  }

  void _copyResults() {
    final formatter = NumberFormat("#,##0.00", "en_US");
    String text =
        """
Margin Calculation:
Cost: $_currency ${formatter.format(double.tryParse(_costController.text) ?? 0)}
Selling (ex VAT): $_currency ${formatter.format(_sellingExVat)}
Selling (inc VAT): $_currency ${formatter.format(_sellingIncVat)}
VAT: $_currency ${formatter.format(_vatAmount)}
Profit: $_currency ${formatter.format(_profit)}
Margin: ${_marginPercent.toStringAsFixed(2)}%
Markup: ${_markupPercent.toStringAsFixed(2)}%
""";
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Results copied to clipboard')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Margin Calculator',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: colorScheme.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Calculate profit margin with VAT included. Perfect for retailers!',
                      style: TextStyle(
                        color: colorScheme.onPrimaryContainer,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Cost Price
            _buildTextField(
              label: 'Cost Price ($_currency)',
              controller: _costController,
              icon: Icons.shopping_cart,
              hint: 'What you paid',
            ),

            const SizedBox(height: 16),

            // Selling Price
            _buildTextField(
              label: 'Selling Price ($_currency)',
              controller: _sellingController,
              icon: Icons.sell,
              hint: 'What customer pays',
            ),

            const SizedBox(height: 12),

            // VAT Inclusion Toggle
            Card(
              elevation: 0,
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                title: const Text('Selling price includes VAT'),
                subtitle: Text(
                  _includeVatInSelling
                      ? 'VAT will be extracted from selling price'
                      : 'VAT will be added to selling price',
                  style: TextStyle(fontSize: 12, color: colorScheme.outline),
                ),
                value: _includeVatInSelling,
                onChanged: (val) => setState(() {
                  _includeVatInSelling = val;
                  _hasCalculated = false;
                }),
              ),
            ),

            const SizedBox(height: 16),

            // VAT Rate
            _buildTextField(
              label: 'VAT Rate %',
              controller: _vatController,
              icon: Icons.percent,
            ),

            const SizedBox(height: 24),

            // Action Buttons
            Row(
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
                    icon: const Icon(Icons.calculate),
                    label: const Text(
                      'CALCULATE',
                      style: TextStyle(fontWeight: FontWeight.bold),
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
            ),

            const SizedBox(height: 24),

            // Results
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: _hasCalculated
                  ? _buildResultsCard()
                  : const SizedBox.shrink(),
            ),
          ],
        ),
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

  Widget _buildResultsCard() {
    final formatter = NumberFormat("#,##0.00", "en_US");
    final colorScheme = Theme.of(context).colorScheme;
    final isProfit = _profit >= 0;

    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Results',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                IconButton.filledTonal(
                  onPressed: _copyResults,
                  icon: const Icon(Icons.copy_rounded, size: 20),
                ),
              ],
            ),
            const Divider(height: 24),

            // Profit/Loss with big emphasis
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isProfit
                    ? Colors.green.withValues(alpha: 0.1)
                    : Colors.red.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isProfit
                      ? Colors.green.withValues(alpha: 0.3)
                      : Colors.red.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                children: [
                  Text(
                    isProfit ? 'PROFIT' : 'LOSS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isProfit ? Colors.green[700] : Colors.red[700],
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$_currency ${formatter.format(_profit.abs())}',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: isProfit ? Colors.green[700] : Colors.red[700],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Margin & Markup Row
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Margin',
                    '${_marginPercent.toStringAsFixed(1)}%',
                    Icons.pie_chart,
                    colorScheme.tertiary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    'Markup',
                    '${_markupPercent.toStringAsFixed(1)}%',
                    Icons.trending_up,
                    colorScheme.secondary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Price breakdown
            _buildBreakdownRow('Selling (ex VAT)', _sellingExVat, formatter),
            const SizedBox(height: 8),
            _buildBreakdownRow(
              'VAT Amount',
              _vatAmount,
              formatter,
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 8),
            _buildBreakdownRow(
              'Selling (inc VAT)',
              _sellingIncVat,
              formatter,
              isBold: true,
            ),

            // Explanation
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'What\'s the difference?',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '• Margin = Profit ÷ Selling Price\n• Markup = Profit ÷ Cost Price',
                    style: TextStyle(
                      fontSize: 12,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.8)),
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(
    String label,
    double value,
    NumberFormat formatter, {
    Color? color,
    bool isBold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          '$_currency ${formatter.format(value)}',
          style: TextStyle(
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: color,
          ),
        ),
      ],
    );
  }
}
