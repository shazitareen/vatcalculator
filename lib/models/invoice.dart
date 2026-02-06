import 'dart:convert';

class InvoiceItem {
  final String id;
  String name;
  double price;
  int quantity;
  double vatRate;

  InvoiceItem({
    required this.id,
    this.name = '',
    this.price = 0.0,
    this.quantity = 1,
    this.vatRate = 20.0,
  });

  double get subtotal => price * quantity;
  double get vatAmount => subtotal * (vatRate / 100);
  double get total => subtotal + vatAmount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'price': price,
      'quantity': quantity,
      'vatRate': vatRate,
    };
  }

  factory InvoiceItem.fromMap(Map<String, dynamic> map) {
    return InvoiceItem(
      id: map['id'] ?? '',
      name: map['name'] ?? '',
      price: (map['price'] ?? 0.0).toDouble(),
      quantity: (map['quantity'] ?? 1).toInt(),
      vatRate: (map['vatRate'] ?? 20.0).toDouble(),
    );
  }
}

class Invoice {
  final String id;
  final DateTime createdAt;
  String title;
  List<InvoiceItem> items;

  Invoice({
    required this.id,
    required this.createdAt,
    this.title = 'Invoice',
    List<InvoiceItem>? items,
  }) : items = items ?? [];

  double get subtotal => items.fold(0, (sum, item) => sum + item.subtotal);
  double get totalVat => items.fold(0, (sum, item) => sum + item.vatAmount);
  double get grandTotal => items.fold(0, (sum, item) => sum + item.total);

  // Group VAT amounts by rate
  Map<double, double> get vatBreakdown {
    final breakdown = <double, double>{};
    for (var item in items) {
      breakdown[item.vatRate] = (breakdown[item.vatRate] ?? 0) + item.vatAmount;
    }
    return breakdown;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'createdAt': createdAt.toIso8601String(),
      'title': title,
      'items': items.map((e) => e.toMap()).toList(),
    };
  }

  factory Invoice.fromMap(Map<String, dynamic> map) {
    return Invoice(
      id: map['id'] ?? '',
      createdAt: DateTime.parse(map['createdAt']),
      title: map['title'] ?? 'Invoice',
      items:
          (map['items'] as List?)
              ?.map((e) => InvoiceItem.fromMap(e))
              .toList() ??
          [],
    );
  }

  static String encodeList(List<Invoice> list) {
    return json.encode(list.map((e) => e.toMap()).toList());
  }

  static List<Invoice> decodeList(String jsonString) {
    if (jsonString.isEmpty) return [];
    final List<dynamic> list = json.decode(jsonString);
    return list.map((e) => Invoice.fromMap(e)).toList();
  }
}
