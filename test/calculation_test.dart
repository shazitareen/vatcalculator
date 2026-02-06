import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VAT Calculation Logic', () {
    test('Add VAT Logic', () {
      double amount = 100.0;
      double vatPercent = 16.0;
      int quantity = 1;

      double baseAmount = amount * quantity; // 100
      double vatAmount = baseAmount * (vatPercent / 100); // 16
      double totalAmount = baseAmount + vatAmount; // 116

      expect(baseAmount, 100.0);
      expect(vatAmount, 16.0);
      expect(totalAmount, 116.0);
    });

    test('Remove VAT Logic', () {
      double amount = 116.0;
      double vatPercent = 16.0;
      int quantity = 1;

      double totalAmount = amount * quantity; // 116
      double baseAmount = totalAmount / (1 + (vatPercent / 100)); // 100
      double vatAmount = totalAmount - baseAmount; // 16

      expect(baseAmount, closeTo(100.0, 0.01));
      expect(vatAmount, closeTo(16.0, 0.01));
      expect(totalAmount, 116.0);
    });

    test('Quantity Logic', () {
      double amount = 100.0;
      double vatPercent = 10.0;
      int quantity = 2; // Total base should be 200

      double baseAmount = amount * quantity; // 200
      double vatAmount = baseAmount * (vatPercent / 100); // 20
      double totalAmount = baseAmount + vatAmount; // 220

      expect(baseAmount, 200.0);
      expect(vatAmount, 20.0);
      expect(totalAmount, 220.0);
    });

    test('Complex Case: Remove VAT with Quantity', () {
      // Input Total is 1150 (e.g. 5 items at 230 each)
      // VAT is 15%
      double amount = 230.0;
      double vatPercent = 15.0;
      int quantity = 5;

      // 1. Total = 230 * 5 = 1150
      // 2. Base = 1150 / 1.15 = 1000
      // 3. VAT = 1150 - 1000 = 150

      double totalAmount = amount * quantity;
      double baseAmount = totalAmount / (1 + (vatPercent / 100));
      double vatAmount = totalAmount - baseAmount;

      expect(totalAmount, 1150.0);
      expect(baseAmount, closeTo(1000.0, 0.01));
      expect(vatAmount, closeTo(150.0, 0.01));
    });
  });
}
