import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/invoice.dart';
import '../utils/storage_service.dart';

class InvoiceScreen extends StatefulWidget {
  const InvoiceScreen({super.key});

  @override
  State<InvoiceScreen> createState() => _InvoiceScreenState();
}

class _InvoiceScreenState extends State<InvoiceScreen> {
  final StorageService _storageService = StorageService();
  String _currency = 'USD';
  late Invoice _invoice;

  final List<double> _quickVatRates = [0, 5, 7.5, 10, 15, 20, 23];

  @override
  void initState() {
    super.initState();
    _invoice = Invoice(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      createdAt: DateTime.now(),
    );
    _addItem(); // Start with one empty item
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final currency = await _storageService.getCurrency();
    if (mounted) {
      setState(() => _currency = currency);
    }
  }

  void _addItem() {
    setState(() {
      _invoice.items.add(
        InvoiceItem(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          vatRate: 20.0,
        ),
      );
    });
  }

  void _removeItem(int index) {
    if (_invoice.items.length > 1) {
      setState(() {
        _invoice.items.removeAt(index);
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invoice must have at least one item')),
      );
    }
  }

  void _clearAll() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Invoice'),
        content: const Text('Remove all items and start fresh?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                _invoice = Invoice(
                  id: DateTime.now().millisecondsSinceEpoch.toString(),
                  createdAt: DateTime.now(),
                );
                _addItem();
              });
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _shareInvoice() {
    final formatter = NumberFormat("#,##0.00", "en_US");
    final buffer = StringBuffer();

    buffer.writeln('═══════════════════════════');
    buffer.writeln('       INVOICE SUMMARY');
    buffer.writeln('═══════════════════════════');
    buffer.writeln('');

    for (int i = 0; i < _invoice.items.length; i++) {
      final item = _invoice.items[i];
      buffer.writeln(
        '${i + 1}. ${item.name.isEmpty ? "Item ${i + 1}" : item.name}',
      );
      buffer.writeln(
        '   $_currency ${formatter.format(item.price)} × ${item.quantity} @ ${item.vatRate}% VAT',
      );
      buffer.writeln('   Subtotal: $_currency ${formatter.format(item.total)}');
      buffer.writeln('');
    }

    buffer.writeln('───────────────────────────');
    buffer.writeln(
      'Subtotal (ex VAT): $_currency ${formatter.format(_invoice.subtotal)}',
    );

    // VAT breakdown
    _invoice.vatBreakdown.forEach((rate, amount) {
      buffer.writeln('VAT @ $rate%: $_currency ${formatter.format(amount)}');
    });

    buffer.writeln('───────────────────────────');
    buffer.writeln(
      'GRAND TOTAL: $_currency ${formatter.format(_invoice.grandTotal)}',
    );
    buffer.writeln('═══════════════════════════');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Invoice copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat("#,##0.00", "en_US");

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: const Text(
          'Invoice Builder',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: _clearAll,
            tooltip: 'Clear All',
          ),
        ],
      ),
      body: Column(
        children: [
          // Items List
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _invoice.items.length,
              itemBuilder: (context, index) {
                return _buildItemCard(index);
              },
            ),
          ),

          // Summary Footer
          _buildSummaryFooter(formatter, colorScheme),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
    );
  }

  Widget _buildItemCard(int index) {
    final item = _invoice.items[index];
    final colorScheme = Theme.of(context).colorScheme;
    final formatter = NumberFormat("#,##0.00", "en_US");

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Center(
                    child: Text(
                      '${index + 1}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Item name (optional)',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                    onChanged: (val) => setState(() => item.name = val),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: Colors.red[400], size: 20),
                  onPressed: () => _removeItem(index),
                  tooltip: 'Remove',
                ),
              ],
            ),

            const Divider(height: 24),

            // Price and Quantity Row
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: _buildCompactField(
                    label: 'Price ($_currency)',
                    initialValue: item.price > 0 ? item.price.toString() : '',
                    onChanged: (val) {
                      setState(() {
                        item.price = double.tryParse(val) ?? 0;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildCompactField(
                    label: 'Qty',
                    initialValue: item.quantity.toString(),
                    onChanged: (val) {
                      setState(() {
                        item.quantity = int.tryParse(val) ?? 1;
                      });
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // VAT Rate Chips
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickVatRates.map((rate) {
                final isSelected = item.vatRate == rate;
                return ChoiceChip(
                  label: Text(
                    '${rate % 1 == 0 ? rate.toStringAsFixed(0) : rate.toString()}%',
                  ),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() => item.vatRate = rate);
                  },
                  labelStyle: TextStyle(fontSize: 12),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  showCheckmark: false,
                );
              }).toList(),
            ),

            const SizedBox(height: 12),

            // Item Total
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VAT: $_currency ${formatter.format(item.vatAmount)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '$_currency ${formatter.format(item.total)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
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

  Widget _buildCompactField({
    required String label,
    required String initialValue,
    required Function(String) onChanged,
  }) {
    return TextField(
      controller: TextEditingController(text: initialValue),
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        isDense: true,
      ),
      onChanged: onChanged,
    );
  }

  Widget _buildSummaryFooter(NumberFormat formatter, ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Breakdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Subtotal (${_invoice.items.length} items)',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                Text('$_currency ${formatter.format(_invoice.subtotal)}'),
              ],
            ),
            const SizedBox(height: 8),

            // VAT breakdown by rate
            ..._invoice.vatBreakdown.entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'VAT @ ${entry.key % 1 == 0 ? entry.key.toStringAsFixed(0) : entry.key}%',
                      style: TextStyle(
                        color: colorScheme.tertiary,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      '$_currency ${formatter.format(entry.value)}',
                      style: TextStyle(color: colorScheme.tertiary),
                    ),
                  ],
                ),
              ),
            ),

            const Divider(height: 20),

            // Grand Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grand Total',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                ),
                Text(
                  '$_currency ${formatter.format(_invoice.grandTotal)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                    color: colorScheme.primary,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Share Button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _invoice.items.any((item) => item.price > 0)
                    ? _shareInvoice
                    : null,
                icon: const Icon(Icons.share),
                label: const Text('Copy Invoice Summary'),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
