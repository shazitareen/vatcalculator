import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import '../utils/storage_service.dart';

class CurrencyConverterScreen extends StatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  State<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  final StorageService _storageService = StorageService();
  final TextEditingController _amountController = TextEditingController(
    text: '100',
  );
  final TextEditingController _vatController = TextEditingController(
    text: '20',
  );

  String _fromCurrency = 'USD';
  String _toCurrency = 'GBP';
  double? _exchangeRate;
  bool _isLoading = false;
  String? _error;
  DateTime? _lastUpdated;

  final List<Map<String, String>> _currencies = [
    {'code': 'USD', 'name': 'US Dollar', 'symbol': '\$'},
    {'code': 'GBP', 'name': 'British Pound', 'symbol': '£'},
    {'code': 'EUR', 'name': 'Euro', 'symbol': '€'},
    {'code': 'CAD', 'name': 'Canadian Dollar', 'symbol': 'C\$'},
    {'code': 'AUD', 'name': 'Australian Dollar', 'symbol': 'A\$'},
    {'code': 'CHF', 'name': 'Swiss Franc', 'symbol': 'Fr'},
    {'code': 'JPY', 'name': 'Japanese Yen', 'symbol': '¥'},
    {'code': 'INR', 'name': 'Indian Rupee', 'symbol': '₹'},
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _fetchExchangeRate();
  }

  Future<void> _loadSettings() async {
    final currency = await _storageService.getCurrency();
    final defaultVat = await _storageService.getDefaultVat();
    setState(() {
      _fromCurrency = currency;
      _vatController.text = defaultVat.toStringAsFixed(0);
    });
  }

  Future<void> _fetchExchangeRate() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Using exchangerate-api.com free tier (no API key needed for basic usage)
      final response = await http
          .get(
            Uri.parse(
              'https://api.exchangerate-api.com/v4/latest/$_fromCurrency',
            ),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final rates = data['rates'] as Map<String, dynamic>;
        setState(() {
          _exchangeRate = (rates[_toCurrency] as num?)?.toDouble();
          _lastUpdated = DateTime.now();
          _isLoading = false;
        });
      } else {
        throw Exception('Failed to load rates');
      }
    } catch (e) {
      setState(() {
        _error = 'Could not fetch rates. Check your connection.';
        _isLoading = false;
      });
    }
  }

  void _swapCurrencies() {
    setState(() {
      final temp = _fromCurrency;
      _fromCurrency = _toCurrency;
      _toCurrency = temp;
    });
    _fetchExchangeRate();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat("#,##0.00", "en_US");

    final amount = double.tryParse(_amountController.text) ?? 0;
    final vatPercent = double.tryParse(_vatController.text) ?? 0;
    final vatAmount = amount * (vatPercent / 100);
    final total = amount + vatAmount;

    final convertedAmount = _exchangeRate != null
        ? amount * _exchangeRate!
        : null;
    final convertedVat = _exchangeRate != null
        ? vatAmount * _exchangeRate!
        : null;
    final convertedTotal = _exchangeRate != null
        ? total * _exchangeRate!
        : null;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Currency Converter',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchExchangeRate,
            tooltip: 'Refresh rates',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Currency Selector
            _buildCurrencySelector(colorScheme),

            const SizedBox(height: 20),

            // Exchange Rate Display
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_error != null)
              Card(
                color: Colors.red.withValues(alpha: 0.1),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                      TextButton(
                        onPressed: _fetchExchangeRate,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            else if (_exchangeRate != null)
              _buildRateCard(colorScheme),

            const SizedBox(height: 24),

            // Amount Input
            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Amount ($_fromCurrency)',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 16),

            // VAT Input
            TextField(
              controller: _vatController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'VAT %',
                prefixIcon: const Icon(Icons.percent),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),

            const SizedBox(height: 24),

            // Results
            if (_exchangeRate != null) ...[
              _buildResultsCard(
                formatter,
                colorScheme,
                amount: amount,
                vatAmount: vatAmount,
                total: total,
                convertedAmount: convertedAmount!,
                convertedVat: convertedVat!,
                convertedTotal: convertedTotal!,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCurrencySelector(ColorScheme colorScheme) {
    return Row(
      children: [
        Expanded(
          child: _buildCurrencyDropdown(_fromCurrency, (val) {
            setState(() => _fromCurrency = val!);
            _fetchExchangeRate();
          }),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: IconButton.filledTonal(
            onPressed: _swapCurrencies,
            icon: const Icon(Icons.swap_horiz),
          ),
        ),
        Expanded(
          child: _buildCurrencyDropdown(_toCurrency, (val) {
            setState(() => _toCurrency = val!);
            _fetchExchangeRate();
          }),
        ),
      ],
    );
  }

  Widget _buildCurrencyDropdown(
    String value,
    void Function(String?) onChanged,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outline),
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButton<String>(
        value: value,
        isExpanded: true,
        underline: const SizedBox(),
        items: _currencies.map((c) {
          return DropdownMenuItem(
            value: c['code'],
            child: Row(
              children: [
                Text(
                  c['symbol']!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(width: 8),
                Text(c['code']!),
              ],
            ),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildRateCard(ColorScheme colorScheme) {
    final timeStr = _lastUpdated != null
        ? DateFormat('HH:mm').format(_lastUpdated!)
        : '';

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Exchange Rate',
                  style: TextStyle(
                    color: colorScheme.onPrimaryContainer.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '1 $_fromCurrency = ${_exchangeRate!.toStringAsFixed(4)} $_toCurrency',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),
            Text(
              'Updated $timeStr',
              style: TextStyle(fontSize: 11, color: colorScheme.outline),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsCard(
    NumberFormat formatter,
    ColorScheme colorScheme, {
    required double amount,
    required double vatAmount,
    required double total,
    required double convertedAmount,
    required double convertedVat,
    required double convertedTotal,
  }) {
    return Card(
      elevation: 0,
      color: colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _fromCurrency,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const Icon(Icons.arrow_forward),
                Text(
                  _toCurrency,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),

            // Amount Row
            _buildConversionRow(
              'Amount',
              amount,
              convertedAmount,
              formatter,
              colorScheme,
            ),
            const SizedBox(height: 12),

            // VAT Row
            _buildConversionRow(
              'VAT',
              vatAmount,
              convertedVat,
              formatter,
              colorScheme,
              color: colorScheme.tertiary,
            ),
            const SizedBox(height: 12),

            // Total Row
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: _buildConversionRow(
                'Total',
                total,
                convertedTotal,
                formatter,
                colorScheme,
                isBold: true,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConversionRow(
    String label,
    double fromValue,
    double toValue,
    NumberFormat formatter,
    ColorScheme colorScheme, {
    Color? color,
    bool isBold = false,
  }) {
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(
            label,
            style: TextStyle(color: colorScheme.onSurfaceVariant),
          ),
        ),
        Expanded(
          child: Text(
            '$_fromCurrency ${formatter.format(fromValue)}',
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: color,
            ),
            textAlign: TextAlign.right,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Icon(Icons.arrow_forward, size: 16),
        ),
        Expanded(
          child: Text(
            '$_toCurrency ${formatter.format(toValue)}',
            style: TextStyle(
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: color ?? colorScheme.primary,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
