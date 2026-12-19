import 'dart:math' as math;

enum CalculatorCategory {
  basics('Basics'),
  change('Change'),
  shopping('Shopping & GST'),
  academicBusiness('Marks & Profit');

  const CalculatorCategory(this.label);
  final String label;
}

enum CalculatorType {
  percentOf(
    id: 'percent-of',
    title: 'X% of Y',
    shortTitle: 'X% of Y',
    category: CalculatorCategory.basics,
    description: 'Find the value that equals a given percentage of a number.',
    formula: '(X ÷ 100) × Y',
    example: '25% of 800 = 200',
    firstLabel: 'Percentage (X)',
    firstSuffix: '%',
    secondLabel: 'Base Value (Y)',
    secondSuffix: '',
    defaultFirst: '25',
    defaultSecond: '800',
  ),
  whatPercent(
    id: 'what-percent',
    title: 'X is What % of Y?',
    shortTitle: 'X of Y (%)',
    category: CalculatorCategory.basics,
    description: 'Find what percentage one number represents of another.',
    formula: '(X ÷ Y) × 100',
    example: '45 is 75% of 60',
    firstLabel: 'Part Value (X)',
    firstSuffix: '',
    secondLabel: 'Total Value (Y)',
    secondSuffix: '',
    defaultFirst: '45',
    defaultSecond: '60',
  ),
  percentageIncrease(
    id: 'percentage-increase',
    title: 'Percentage Increase',
    shortTitle: 'Increase by %',
    category: CalculatorCategory.change,
    description: 'Increase a starting value by a specified percentage.',
    formula: 'Value + (Value × P ÷ 100)',
    example: '200 increased by 15% = 230',
    firstLabel: 'Starting Value',
    firstSuffix: '',
    secondLabel: 'Increase Rate (P)',
    secondSuffix: '%',
    defaultFirst: '200',
    defaultSecond: '15',
  ),
  percentageDecrease(
    id: 'percentage-decrease',
    title: 'Percentage Decrease',
    shortTitle: 'Decrease by %',
    category: CalculatorCategory.change,
    description: 'Decrease a starting value by a specified percentage.',
    formula: 'Value − (Value × P ÷ 100)',
    example: '500 decreased by 20% = 400',
    firstLabel: 'Starting Value',
    firstSuffix: '',
    secondLabel: 'Decrease Rate (P)',
    secondSuffix: '%',
    defaultFirst: '500',
    defaultSecond: '20',
  ),
  percentageDifference(
    id: 'percentage-difference',
    title: 'Percentage Difference',
    shortTitle: '% Difference',
    category: CalculatorCategory.change,
    description: 'Symmetric percentage difference between two values using their average.',
    formula: '|A − B| ÷ ((|A| + |B|) ÷ 2) × 100',
    example: 'Difference between 80 and 120 = 40%',
    firstLabel: 'Value A',
    firstSuffix: '',
    secondLabel: 'Value B',
    secondSuffix: '',
    defaultFirst: '80',
    defaultSecond: '120',
  ),
  originalFromPercent(
    id: 'original-from-percent',
    title: 'Original Value from Percentage',
    shortTitle: 'Original Value',
    category: CalculatorCategory.basics,
    description:
        'Find the whole value when you know a part and its percentage.',
    formula: 'Part ÷ (P ÷ 100)',
    example: '120 is 20% of 600',
    firstLabel: 'Part Value',
    firstSuffix: '',
    secondLabel: 'Percentage (P)',
    secondSuffix: '%',
    defaultFirst: '120',
    defaultSecond: '20',
  ),
  finalPriceAfterDiscount(
    id: 'final-price-after-discount',
    title: 'Final Price After Discount',
    shortTitle: 'Final After Discount',
    category: CalculatorCategory.shopping,
    description:
        'Calculate the payable price after applying a percentage discount.',
    formula: 'Final = Price − (Price × Discount% ÷ 100)',
    example: '1,000 with 15% off = 850',
    firstLabel: 'Original Price',
    firstSuffix: '',
    secondLabel: 'Discount Rate',
    secondSuffix: '%',
    defaultFirst: '1000',
    defaultSecond: '15',
  ),
  discountAmount(
    id: 'discount-amount',
    title: 'Discount Amount',
    shortTitle: 'Discount Amount',
    category: CalculatorCategory.shopping,
    description: 'Calculate exact savings and discount rate from original and sale prices.',
    formula: 'Discount = Original − Sale; Rate = (Discount ÷ Original) × 100',
    example: '2,000 → 1,500 saves 500 (25%)',
    firstLabel: 'Original Price',
    firstSuffix: '',
    secondLabel: 'Sale Price',
    secondSuffix: '',
    defaultFirst: '2000',
    defaultSecond: '1500',
  ),
  gstAmount(
    id: 'gst-amount',
    title: 'GST Amount',
    shortTitle: 'GST Amount',
    category: CalculatorCategory.shopping,
    description: 'Calculate the GST tax amount on a GST-exclusive base price.',
    formula: 'GST = Base Price × (GST Rate ÷ 100)',
    example: '18% GST on 1,000 = 180',
    firstLabel: 'Base Price (Excl. GST)',
    firstSuffix: '',
    secondLabel: 'GST Rate',
    secondSuffix: '%',
    defaultFirst: '1000',
    defaultSecond: '18',
  ),
  priceIncludingGst(
    id: 'price-including-gst',
    title: 'Price Including GST',
    shortTitle: 'Add GST',
    category: CalculatorCategory.shopping,
    description: 'Add GST to a base price to get the total invoice amount.',
    formula: 'Total = Base Price × (1 + GST Rate ÷ 100)',
    example: '1,000 + 18% GST = 1,180',
    firstLabel: 'Base Price (Excl. GST)',
    firstSuffix: '',
    secondLabel: 'GST Rate',
    secondSuffix: '%',
    defaultFirst: '1000',
    defaultSecond: '18',
  ),
  priceExcludingGst(
    id: 'price-excluding-gst',
    title: 'Price Excluding GST',
    shortTitle: 'Remove GST',
    category: CalculatorCategory.shopping,
    description:
        'Extract the base price and tax component from a GST-inclusive total.',
    formula: 'Base = Total ÷ (1 + GST Rate ÷ 100)',
    example: '1,180 incl. 18% GST → Base 1,000',
    firstLabel: 'Total Price (Incl. GST)',
    firstSuffix: '',
    secondLabel: 'GST Rate',
    secondSuffix: '%',
    defaultFirst: '1180',
    defaultSecond: '18',
  ),
  marksPercentage(
    id: 'marks-percentage',
    title: 'Marks Percentage',
    shortTitle: 'Marks %',
    category: CalculatorCategory.academicBusiness,
    description:
        'Convert obtained exam marks and total marks into a percentage score.',
    formula: '(Obtained ÷ Total Marks) × 100',
    example: '432 out of 500 = 86.4%',
    firstLabel: 'Obtained Marks',
    firstSuffix: '',
    secondLabel: 'Total Marks',
    secondSuffix: '',
    defaultFirst: '432',
    defaultSecond: '500',
  ),
  profitPercentage(
    id: 'profit-percentage',
    title: 'Profit Percentage',
    shortTitle: 'Profit %',
    category: CalculatorCategory.academicBusiness,
    description:
        'Calculate profit amount and profit percentage based on cost price.',
    formula: 'Profit % = ((Selling − Cost) ÷ Cost) × 100',
    example: 'Cost 400, Sell 500 → 25% profit',
    firstLabel: 'Cost Price',
    firstSuffix: '',
    secondLabel: 'Selling Price',
    secondSuffix: '',
    defaultFirst: '400',
    defaultSecond: '500',
  ),
  lossPercentage(
    id: 'loss-percentage',
    title: 'Loss Percentage',
    shortTitle: 'Loss %',
    category: CalculatorCategory.academicBusiness,
    description:
        'Calculate loss amount and loss percentage based on cost price.',
    formula: 'Loss % = ((Cost − Selling) ÷ Cost) × 100',
    example: 'Cost 500, Sell 425 → 15% loss',
    firstLabel: 'Cost Price',
    firstSuffix: '',
    secondLabel: 'Selling Price',
    secondSuffix: '',
    defaultFirst: '500',
    defaultSecond: '425',
  ),
  percentageChange(
    id: 'percentage-change',
    title: 'Percentage Change',
    shortTitle: '% Change',
    category: CalculatorCategory.change,
    description: 'Measure percentage increase or decrease from an old value to a new value.',
    formula: '((New − Old) ÷ |Old|) × 100',
    example: '80 to 100 = +25% increase',
    firstLabel: 'Old Value',
    firstSuffix: '',
    secondLabel: 'New Value',
    secondSuffix: '',
    defaultFirst: '80',
    defaultSecond: '100',
  );

  const CalculatorType({
    required this.id,
    required this.title,
    required this.shortTitle,
    required this.category,
    required this.description,
    required this.formula,
    required this.example,
    required this.firstLabel,
    required this.firstSuffix,
    required this.secondLabel,
    required this.secondSuffix,
    required this.defaultFirst,
    required this.defaultSecond,
  });

  final String id;
  final String title;
  final String shortTitle;
  final CalculatorCategory category;
  final String description;
  final String formula;
  final String example;
  final String firstLabel;
  final String firstSuffix;
  final String secondLabel;
  final String secondSuffix;
  final String defaultFirst;
  final String defaultSecond;
}

class BreakdownItem {
  const BreakdownItem({required this.label, required this.value});

  final String label;
  final String value;
}

class CalculationResult {
  const CalculationResult({
    required this.primaryLabel,
    required this.primaryValue,
    required this.rawPrimary,
    required this.explanation,
    this.breakdown = const [],
    this.note,
    this.error,
  });

  const CalculationResult.error(this.error)
    : primaryLabel = '',
      primaryValue = '',
      rawPrimary = null,
      explanation = '',
      breakdown = const [],
      note = null;

  final String primaryLabel;
  final String primaryValue;
  final double? rawPrimary;
  final String explanation;
  final List<BreakdownItem> breakdown;
  final String? note;
  final String? error;

  bool get isValid => error == null;

  String toCopyText() {
    if (!isValid) return error ?? '';
    final buffer = StringBuffer('$primaryLabel: $primaryValue');
    if (breakdown.isNotEmpty) {
      buffer.writeln();
      for (final item in breakdown) {
        buffer.writeln('${item.label}: ${item.value}');
      }
    }
    buffer.write('\nFormula: $explanation');
    return buffer.toString().trim();
  }
}

class NumberFormatter {
  /// Formats a number cleanly while preserving precision.
  /// When [decimals] is null, up to 10 fractional digits are kept and
  /// floating-point trailing noise/zeros are trimmed.
  static String format(double value, {int? decimals, String suffix = ''}) {
    if (!value.isFinite) return 'Undefined';
    final normalized = value.abs() < 1e-12 ? 0.0 : value;
    String text;
    if (decimals != null) {
      text = normalized.toStringAsFixed(decimals);
    } else if (normalized.abs() >= 1e15 ||
        (normalized != 0 && normalized.abs() < 1e-7)) {
      text = normalized
          .toStringAsExponential(8)
          .replaceFirst(RegExp(r'\.?0+e'), 'e');
    } else {
      text = normalized.toStringAsFixed(10);
      if (text.contains('.')) {
        text = text.replaceFirst(RegExp(r'0+$'), '');
        text = text.replaceFirst(RegExp(r'\.$'), '');
      }
    }
    return '$text$suffix';
  }
}

class PercentageCalculatorEngine {
  static double? parseInput(String raw) {
    final cleaned = raw.trim().replaceAll(',', '');
    if (cleaned.isEmpty) return null;
    final parsed = double.tryParse(cleaned);
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  static CalculationResult calculate({
    required CalculatorType type,
    required String firstInput,
    required String secondInput,
    int? decimals,
  }) {
    if (firstInput.trim().isEmpty || secondInput.trim().isEmpty) {
      return const CalculationResult.error(
        'Enter both numbers to see the calculation result.',
      );
    }

    final a = parseInput(firstInput);
    final b = parseInput(secondInput);
    if (a == null || b == null) {
      return const CalculationResult.error(
        'Please enter valid finite numbers (commas are allowed).',
      );
    }

    String fmt(double v, {String suffix = ''}) =>
        NumberFormatter.format(v, decimals: decimals, suffix: suffix);

    switch (type) {
      case CalculatorType.percentOf:
        final result = (a / 100) * b;
        return CalculationResult(
          primaryLabel: '${fmt(a, suffix: '%')} of ${fmt(b)}',
          primaryValue: fmt(result),
          rawPrimary: result,
          explanation: '(${fmt(a)} ÷ 100) × ${fmt(b)} = ${fmt(result)}',
          breakdown: [
            BreakdownItem(label: 'Decimal multiplier', value: fmt(a / 100)),
          ],
        );

      case CalculatorType.whatPercent:
        if (b == 0) {
          return const CalculationResult.error(
            'Cannot divide by zero: Total Value (Y) must not be 0.',
          );
        }
        final pct = (a / b) * 100;
        return CalculationResult(
          primaryLabel: '${fmt(a)} as a % of ${fmt(b)}',
          primaryValue: fmt(pct, suffix: '%'),
          rawPrimary: pct,
          explanation:
              '(${fmt(a)} ÷ ${fmt(b)}) × 100 = ${fmt(pct, suffix: '%')}',
          breakdown: [BreakdownItem(label: 'Ratio', value: fmt(a / b))],
        );

      case CalculatorType.percentageIncrease:
        final delta = a * (b / 100);
        final finalVal = a + delta;
        return CalculationResult(
          primaryLabel: 'Increased Value',
          primaryValue: fmt(finalVal),
          rawPrimary: finalVal,
          explanation:
              '${fmt(a)} + (${fmt(a)} × ${fmt(b)} ÷ 100) = ${fmt(finalVal)}',
          breakdown: [
            BreakdownItem(label: 'Increase amount', value: fmt(delta)),
            BreakdownItem(label: 'Multiplier', value: fmt(1 + b / 100)),
          ],
        );

      case CalculatorType.percentageDecrease:
        final delta = a * (b / 100);
        final finalVal = a - delta;
        return CalculationResult(
          primaryLabel: 'Decreased Value',
          primaryValue: fmt(finalVal),
          rawPrimary: finalVal,
          explanation:
              '${fmt(a)} − (${fmt(a)} × ${fmt(b)} ÷ 100) = ${fmt(finalVal)}',
          breakdown: [
            BreakdownItem(label: 'Decrease amount', value: fmt(delta)),
            BreakdownItem(label: 'Multiplier', value: fmt(1 - b / 100)),
          ],
        );

      case CalculatorType.percentageDifference:
        final avgAbs = (a.abs() + b.abs()) / 2;
        if (avgAbs == 0) {
          return const CalculationResult.error(
            'Percentage difference is undefined when both values are 0.',
          );
        }
        final diff = (a - b).abs();
        final pctDiff = (diff / avgAbs) * 100;
        return CalculationResult(
          primaryLabel: 'Percentage Difference',
          primaryValue: fmt(pctDiff, suffix: '%'),
          rawPrimary: pctDiff,
          explanation:
              '|${fmt(a)} − ${fmt(b)}| ÷ ((|${fmt(a)}| + |${fmt(b)}|) ÷ 2) × 100 = ${fmt(pctDiff, suffix: '%')}',
          breakdown: [
            BreakdownItem(label: 'Absolute difference', value: fmt(diff)),
            BreakdownItem(label: 'Average magnitude', value: fmt(avgAbs)),
          ],
        );

      case CalculatorType.originalFromPercent:
        if (b == 0) {
          return const CalculationResult.error(
            'Cannot divide by zero: Percentage (P) must not be 0.',
          );
        }
        final original = a / (b / 100);
        return CalculationResult(
          primaryLabel: 'Original Value (100%)',
          primaryValue: fmt(original),
          rawPrimary: original,
          explanation: '${fmt(a)} ÷ (${fmt(b)} ÷ 100) = ${fmt(original)}',
          breakdown: [
            BreakdownItem(label: '1% equals', value: fmt(original / 100)),
          ],
        );

      case CalculatorType.finalPriceAfterDiscount:
        if (a < 0) {
          return const CalculationResult.error(
            'Original price cannot be negative.',
          );
        }
        if (b < 0) {
          return const CalculationResult.error(
            'Discount rate cannot be negative.',
          );
        }
        final savings = a * (b / 100);
        final finalPrice = a - savings;
        return CalculationResult(
          primaryLabel: 'Final Price',
          primaryValue: fmt(finalPrice),
          rawPrimary: finalPrice,
          explanation:
              '${fmt(a)} − (${fmt(a)} × ${fmt(b)} ÷ 100) = ${fmt(finalPrice)}',
          breakdown: [
            BreakdownItem(label: 'Discount amount', value: fmt(savings)),
            BreakdownItem(
              label: 'You pay',
              value: fmt(100 - b, suffix: '%'),
            ),
          ],
          note: b > 100
              ? 'Note: A discount above 100% results in a negative price.'
              : null,
        );

      case CalculatorType.discountAmount:
        if (a <= 0) {
          return const CalculationResult.error(
            'Original price must be greater than 0.',
          );
        }
        final saved = a - b;
        final rate = (saved / a) * 100;
        return CalculationResult(
          primaryLabel: saved >= 0 ? 'Discount Amount' : 'Price Increase',
          primaryValue: fmt(saved.abs()),
          rawPrimary: saved,
          explanation:
              '${fmt(a)} − ${fmt(b)} = ${fmt(saved)} (${fmt(rate, suffix: '%')})',
          breakdown: [
            BreakdownItem(
              label: saved >= 0 ? 'Discount %' : 'Markup %',
              value: fmt(rate.abs(), suffix: '%'),
            ),
            BreakdownItem(label: 'Final price', value: fmt(b)),
          ],
          note: saved < 0
              ? 'Sale price is higher than the original price.'
              : null,
        );

      case CalculatorType.gstAmount:
        if (a < 0) {
          return const CalculationResult.error(
            'Base price cannot be negative.',
          );
        }
        if (b < 0) {
          return const CalculationResult.error('GST rate cannot be negative.');
        }
        final gst = a * (b / 100);
        final total = a + gst;
        return CalculationResult(
          primaryLabel: 'GST Amount',
          primaryValue: fmt(gst),
          rawPrimary: gst,
          explanation: '${fmt(a)} × (${fmt(b)} ÷ 100) = ${fmt(gst)}',
          breakdown: [
            BreakdownItem(label: 'Price excluding GST', value: fmt(a)),
            BreakdownItem(label: 'Price including GST', value: fmt(total)),
          ],
        );

      case CalculatorType.priceIncludingGst:
        if (a < 0) {
          return const CalculationResult.error(
            'Base price cannot be negative.',
          );
        }
        if (b < 0) {
          return const CalculationResult.error('GST rate cannot be negative.');
        }
        final gst = a * (b / 100);
        final total = a + gst;
        return CalculationResult(
          primaryLabel: 'Price Including GST',
          primaryValue: fmt(total),
          rawPrimary: total,
          explanation: '${fmt(a)} × (1 + ${fmt(b)} ÷ 100) = ${fmt(total)}',
          breakdown: [
            BreakdownItem(label: 'Base price', value: fmt(a)),
            BreakdownItem(label: 'GST amount', value: fmt(gst)),
          ],
        );

      case CalculatorType.priceExcludingGst:
        if (a < 0) {
          return const CalculationResult.error(
            'Total price cannot be negative.',
          );
        }
        final divisor = 1 + (b / 100);
        if (divisor == 0) {
          return const CalculationResult.error(
            'GST rate of -100% causes division by zero.',
          );
        }
        if (b < 0) {
          return const CalculationResult.error('GST rate cannot be negative.');
        }
        final base = a / divisor;
        final gst = a - base;
        return CalculationResult(
          primaryLabel: 'Price Excluding GST',
          primaryValue: fmt(base),
          rawPrimary: base,
          explanation: '${fmt(a)} ÷ (1 + ${fmt(b)} ÷ 100) = ${fmt(base)}',
          breakdown: [
            BreakdownItem(label: 'GST included', value: fmt(gst)),
            BreakdownItem(label: 'Total price', value: fmt(a)),
          ],
        );

      case CalculatorType.marksPercentage:
        if (b <= 0) {
          return const CalculationResult.error(
            'Total marks must be greater than 0.',
          );
        }
        if (a < 0) {
          return const CalculationResult.error(
            'Obtained marks cannot be negative.',
          );
        }
        final pct = (a / b) * 100;
        return CalculationResult(
          primaryLabel: 'Marks Percentage',
          primaryValue: fmt(pct, suffix: '%'),
          rawPrimary: pct,
          explanation:
              '(${fmt(a)} ÷ ${fmt(b)}) × 100 = ${fmt(pct, suffix: '%')}',
          breakdown: [
            BreakdownItem(label: 'Marks lost', value: fmt(math.max(0, b - a))),
          ],
          note: a > b
              ? 'Note: Obtained marks exceed total marks (above 100%).'
              : null,
        );

      case CalculatorType.profitPercentage:
        if (a <= 0) {
          return const CalculationResult.error(
            'Cost price must be greater than 0.',
          );
        }
        final profit = b - a;
        final pct = (profit / a) * 100;
        return CalculationResult(
          primaryLabel: profit >= 0 ? 'Profit Percentage' : 'Loss Percentage',
          primaryValue: fmt(pct.abs(), suffix: '%'),
          rawPrimary: pct,
          explanation:
              '((${fmt(b)} − ${fmt(a)}) ÷ ${fmt(a)}) × 100 = ${fmt(pct, suffix: '%')}',
          breakdown: [
            BreakdownItem(
              label: profit >= 0 ? 'Profit amount' : 'Loss amount',
              value: fmt(profit.abs()),
            ),
            BreakdownItem(
              label: 'Margin on selling price',
              value: b == 0
                  ? 'Undefined'
                  : fmt((profit / b) * 100, suffix: '%'),
            ),
          ],
          note: profit < 0
              ? 'Selling price is below cost price, so this transaction is a loss.'
              : null,
        );

      case CalculatorType.lossPercentage:
        if (a <= 0) {
          return const CalculationResult.error(
            'Cost price must be greater than 0.',
          );
        }
        final loss = a - b;
        final pct = (loss / a) * 100;
        return CalculationResult(
          primaryLabel: loss >= 0 ? 'Loss Percentage' : 'Profit Percentage',
          primaryValue: fmt(pct.abs(), suffix: '%'),
          rawPrimary: pct,
          explanation:
              '((${fmt(a)} − ${fmt(b)}) ÷ ${fmt(a)}) × 100 = ${fmt(pct, suffix: '%')}',
          breakdown: [
            BreakdownItem(
              label: loss >= 0 ? 'Loss amount' : 'Profit amount',
              value: fmt(loss.abs()),
            ),
          ],
          note: loss < 0
              ? 'Selling price is above cost price, so this transaction is a profit.'
              : null,
        );

      case CalculatorType.percentageChange:
        if (a == 0) {
          return const CalculationResult.error(
            'Cannot calculate percentage change from an old value of 0.',
          );
        }
        final delta = b - a;
        final pct = (delta / a.abs()) * 100;
        final direction = delta > 0
            ? 'increase'
            : delta < 0
            ? 'decrease'
            : 'no change';
        final sign = pct > 0 ? '+' : '';
        return CalculationResult(
          primaryLabel: 'Percentage Change',
          primaryValue: '$sign${fmt(pct, suffix: '%')}',
          rawPrimary: pct,
          explanation:
              '((${fmt(b)} − ${fmt(a)}) ÷ |${fmt(a)}|) × 100 = $sign${fmt(pct, suffix: '%')}',
          breakdown: [
            BreakdownItem(
              label: 'Absolute change',
              value: '${delta > 0 ? '+' : ''}${fmt(delta)}',
            ),
            BreakdownItem(label: 'Direction', value: direction),
          ],
        );
    }
  }
}
