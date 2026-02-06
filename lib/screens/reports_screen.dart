import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/calculation.dart';
import '../utils/storage_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final StorageService _storageService = StorageService();
  List<Calculation> _history = [];
  String _currency = 'USD';
  bool _isLoading = true;
  int _selectedPeriod = 0; // 0 = Week, 1 = Month, 2 = All Time

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final history = await _storageService.getHistory();
    final currency = await _storageService.getCurrency();
    if (mounted) {
      setState(() {
        _history = history;
        _currency = currency;
        _isLoading = false;
      });
    }
  }

  List<Calculation> get _filteredHistory {
    final now = DateTime.now();
    switch (_selectedPeriod) {
      case 0: // Week
        final weekAgo = now.subtract(const Duration(days: 7));
        return _history.where((c) => c.dateTime.isAfter(weekAgo)).toList();
      case 1: // Month
        final monthAgo = DateTime(now.year, now.month - 1, now.day);
        return _history.where((c) => c.dateTime.isAfter(monthAgo)).toList();
      default: // All
        return _history;
    }
  }

  double get _totalVat =>
      _filteredHistory.fold(0, (sum, c) => sum + c.vatAmount);
  double get _totalAmount =>
      _filteredHistory.fold(0, (sum, c) => sum + c.totalAmount);
  int get _addVatCount => _filteredHistory.where((c) => c.isAddMode).length;
  int get _removeVatCount => _filteredHistory.where((c) => !c.isAddMode).length;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat("#,##0.00", "en_US");

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'VAT Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Period Selector
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 0, label: Text('Week')),
                      ButtonSegment(value: 1, label: Text('Month')),
                      ButtonSegment(value: 2, label: Text('All Time')),
                    ],
                    selected: {_selectedPeriod},
                    onSelectionChanged: (Set<int> selection) {
                      setState(() => _selectedPeriod = selection.first);
                    },
                  ),

                  const SizedBox(height: 24),

                  // Summary Stats
                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Total VAT',
                          '$_currency ${formatter.format(_totalVat)}',
                          Icons.receipt_long,
                          colorScheme.tertiary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Calculations',
                          '${_filteredHistory.length}',
                          Icons.calculate,
                          colorScheme.primary,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Row(
                    children: [
                      Expanded(
                        child: _buildStatCard(
                          'Add VAT',
                          '$_addVatCount',
                          Icons.add_circle,
                          Colors.green,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStatCard(
                          'Remove VAT',
                          '$_removeVatCount',
                          Icons.remove_circle,
                          Colors.orange,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Total Amount Card
                  Card(
                    elevation: 0,
                    color: colorScheme.primaryContainer,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          Text(
                            'Total Amount Processed',
                            style: TextStyle(
                              color: colorScheme.onPrimaryContainer.withValues(
                                alpha: 0.7,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$_currency ${formatter.format(_totalAmount)}',
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // VAT Breakdown by Rate
                  if (_filteredHistory.isNotEmpty) ...[
                    Text(
                      'VAT by Rate',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ..._getVatByRate().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _buildRateBar(
                          entry.key,
                          entry.value,
                          formatter,
                          colorScheme,
                        ),
                      ),
                    ),
                  ],

                  if (_filteredHistory.isEmpty)
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(40),
                        child: Column(
                          children: [
                            Icon(
                              Icons.analytics_outlined,
                              size: 64,
                              color: colorScheme.outline,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No calculations in this period',
                              style: TextStyle(color: colorScheme.outline),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  Map<double, double> _getVatByRate() {
    final breakdown = <double, double>{};
    for (var calc in _filteredHistory) {
      breakdown[calc.vatPercentage] =
          (breakdown[calc.vatPercentage] ?? 0) + calc.vatAmount;
    }
    return Map.fromEntries(
      breakdown.entries.toList()..sort((a, b) => b.value.compareTo(a.value)),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: color.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRateBar(
    double rate,
    double amount,
    NumberFormat formatter,
    ColorScheme colorScheme,
  ) {
    final maxAmount = _getVatByRate().values.reduce((a, b) => a > b ? a : b);
    final percentage = maxAmount > 0 ? amount / maxAmount : 0.0;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${rate.toStringAsFixed(rate % 1 == 0 ? 0 : 1)}% VAT',
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              Text(
                '$_currency ${formatter.format(amount)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.tertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 6,
              backgroundColor: colorScheme.outline.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation(colorScheme.tertiary),
            ),
          ),
        ],
      ),
    );
  }
}
