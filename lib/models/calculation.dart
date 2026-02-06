import 'dart:convert';

class Calculation {
  final String id;
  final DateTime dateTime;
  final double amount;
  final double vatPercentage;
  final int quantity;
  final double vatAmount;
  final double totalAmount;
  final bool isAddMode;
  bool isFavorite;

  Calculation({
    required this.id,
    required this.dateTime,
    required this.amount,
    required this.vatPercentage,
    this.quantity = 1,
    required this.vatAmount,
    required this.totalAmount,
    required this.isAddMode,
    this.isFavorite = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'dateTime': dateTime.toIso8601String(),
      'amount': amount,
      'vatPercentage': vatPercentage,
      'quantity': quantity,
      'vatAmount': vatAmount,
      'totalAmount': totalAmount,
      'isAddMode': isAddMode,
      'isFavorite': isFavorite,
    };
  }

  factory Calculation.fromMap(Map<String, dynamic> map) {
    return Calculation(
      id: map['id'] ?? '',
      dateTime: DateTime.parse(map['dateTime']),
      amount: map['amount']?.toDouble() ?? 0.0,
      vatPercentage: map['vatPercentage']?.toDouble() ?? 0.0,
      quantity: map['quantity']?.toInt() ?? 1,
      vatAmount: map['vatAmount']?.toDouble() ?? 0.0,
      totalAmount: map['totalAmount']?.toDouble() ?? 0.0,
      isAddMode: map['isAddMode'] ?? true,
      isFavorite: map['isFavorite'] ?? false,
    );
  }

  String toJson() => json.encode(toMap());

  static List<Calculation> decodeList(String jsonString) {
    if (jsonString.isEmpty) return [];
    final List<dynamic> list = json.decode(jsonString);
    return list.map((e) => Calculation.fromMap(e)).toList();
  }

  static String encodeList(List<Calculation> list) {
    final List<Map<String, dynamic>> maps = list.map((e) => e.toMap()).toList();
    return json.encode(maps);
  }

  Calculation copyWith({bool? isFavorite}) {
    return Calculation(
      id: id,
      dateTime: dateTime,
      amount: amount,
      vatPercentage: vatPercentage,
      quantity: quantity,
      vatAmount: vatAmount,
      totalAmount: totalAmount,
      isAddMode: isAddMode,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}
