import 'package:flutter_test/flutter_test.dart';
import 'package:percentage_calculator/features/percentage/domain/percentage_calculator.dart';

void main() {
  group('PercentageCalculatorEngine', () {
    test('calculates X% of Y accurately', () {
      final res = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentOf,
        firstInput: '25',
        secondInput: '800',
      );
      expect(res.isValid, isTrue);
      expect(res.primaryValue, '200');
    });

    test('handles decimal inputs without floating-point noise', () {
      final res = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentOf,
        firstInput: '12.5',
        secondInput: '80',
      );
      expect(res.primaryValue, '10');
    });

    test('preserves repeating decimal precision in exact mode', () {
      final res = PercentageCalculatorEngine.calculate(
        type: CalculatorType.whatPercent,
        firstInput: '1',
        secondInput: '3',
      );
      expect(res.isValid, isTrue);
      expect(res.primaryValue, '33.3333333333%');
    });

    test('respects explicit decimal precision selection', () {
      final res = PercentageCalculatorEngine.calculate(
        type: CalculatorType.whatPercent,
        firstInput: '1',
        secondInput: '3',
        decimals: 2,
      );
      expect(res.primaryValue, '33.33%');
    });

    test('protects against division by zero', () {
      final whatPct = PercentageCalculatorEngine.calculate(
        type: CalculatorType.whatPercent,
        firstInput: '10',
        secondInput: '0',
      );
      expect(whatPct.isValid, isFalse);

      final orig = PercentageCalculatorEngine.calculate(
        type: CalculatorType.originalFromPercent,
        firstInput: '50',
        secondInput: '0',
      );
      expect(orig.isValid, isFalse);

      final change = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentageChange,
        firstInput: '0',
        secondInput: '100',
      );
      expect(change.isValid, isFalse);

      final diff = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentageDifference,
        firstInput: '0',
        secondInput: '0',
      );
      expect(diff.isValid, isFalse);
    });

    test('calculates increase, decrease, difference, and original value', () {
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentageIncrease,
          firstInput: '200',
          secondInput: '15',
        ).primaryValue,
        '230',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentageDecrease,
          firstInput: '500',
          secondInput: '20',
        ).primaryValue,
        '400',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentageDifference,
          firstInput: '80',
          secondInput: '120',
        ).primaryValue,
        '40%',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.originalFromPercent,
          firstInput: '120',
          secondInput: '20',
        ).primaryValue,
        '600',
      );
    });

    test('calculates discounts and GST inclusive/exclusive', () {
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.finalPriceAfterDiscount,
          firstInput: '1000',
          secondInput: '15',
        ).primaryValue,
        '850',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.discountAmount,
          firstInput: '2000',
          secondInput: '1500',
        ).primaryValue,
        '500',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.gstAmount,
          firstInput: '1000',
          secondInput: '18',
        ).primaryValue,
        '180',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.priceIncludingGst,
          firstInput: '1000',
          secondInput: '18',
        ).primaryValue,
        '1180',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.priceExcludingGst,
          firstInput: '1180',
          secondInput: '18',
        ).primaryValue,
        '1000',
      );
    });

    test('calculates marks, profit, loss, and percentage change', () {
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.marksPercentage,
          firstInput: '432',
          secondInput: '500',
        ).primaryValue,
        '86.4%',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.profitPercentage,
          firstInput: '400',
          secondInput: '500',
        ).primaryValue,
        '25%',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.lossPercentage,
          firstInput: '500',
          secondInput: '425',
        ).primaryValue,
        '15%',
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentageChange,
          firstInput: '80',
          secondInput: '100',
        ).primaryValue,
        '+25%',
      );
    });

    test('handles negative values, commas, and very large numbers', () {
      final neg = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentageChange,
        firstInput: '-50',
        secondInput: '50',
      );
      expect(neg.isValid, isTrue);
      expect(neg.primaryValue, '+200%');

      final large = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentOf,
        firstInput: '10',
        secondInput: '1,000,000,000',
      );
      expect(large.primaryValue, '100000000');

      final zero = PercentageCalculatorEngine.calculate(
        type: CalculatorType.percentOf,
        firstInput: '0',
        secondInput: '999',
      );
      expect(zero.primaryValue, '0');
    });

    test('validates empty and invalid inputs', () {
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentOf,
          firstInput: '',
          secondInput: '100',
        ).isValid,
        isFalse,
      );
      expect(
        PercentageCalculatorEngine.calculate(
          type: CalculatorType.percentOf,
          firstInput: 'abc',
          secondInput: '100',
        ).isValid,
        isFalse,
      );
    });
  });
}
