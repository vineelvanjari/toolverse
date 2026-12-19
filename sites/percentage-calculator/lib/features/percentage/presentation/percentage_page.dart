import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/theme_bridge.dart';
import '../domain/percentage_calculator.dart';

class PercentagePage extends StatefulWidget {
  const PercentagePage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<PercentagePage> createState() => _PercentagePageState();
}

class _PercentagePageState extends State<PercentagePage> {
  CalculatorCategory? _selectedCategory;
  CalculatorType _activeType = CalculatorType.percentOf;
  late TextEditingController _firstController;
  late TextEditingController _secondController;
  int? _decimals; // null = Exact (up to 10 dec)

  @override
  void initState() {
    super.initState();
    _firstController = TextEditingController(text: _activeType.defaultFirst);
    _secondController = TextEditingController(text: _activeType.defaultSecond);
  }

  @override
  void dispose() {
    _firstController.dispose();
    _secondController.dispose();
    super.dispose();
  }

  List<CalculatorType> get _visibleCalculators {
    if (_selectedCategory == null) return CalculatorType.values;
    return CalculatorType.values
        .where((c) => c.category == _selectedCategory)
        .toList();
  }

  void _selectCalculator(CalculatorType type) {
    setState(() {
      _activeType = type;
      _firstController.text = type.defaultFirst;
      _secondController.text = type.defaultSecond;
    });
  }

  void _resetInputs() {
    setState(() {
      _firstController.clear();
      _secondController.clear();
    });
  }

  void _loadExample() {
    setState(() {
      _firstController.text = _activeType.defaultFirst;
      _secondController.text = _activeType.defaultSecond;
    });
  }

  Future<void> _copyResult(CalculationResult result) async {
    await Clipboard.setData(ClipboardData(text: result.toCopyText()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Result copied to clipboard.'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final result = PercentageCalculatorEngine.calculate(
      type: _activeType,
      firstInput: _firstController.text,
      secondInput: _secondController.text,
      decimals: _decimals,
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1020),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildTopBar(theme, colors),
                      const SizedBox(height: 12),
                      _buildCategoryFilter(colors),
                      const SizedBox(height: 14),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 265,
                              child: _buildCalculatorList(theme, colors),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: _buildWorkspace(theme, colors, result),
                            ),
                          ],
                        )
                      else ...[
                        _buildCalculatorDropdown(theme),
                        const SizedBox(height: 14),
                        _buildWorkspace(theme, colors, result),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar(ThemeData theme, ColorScheme colors) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Text(
            '%',
            style: TextStyle(
              color: colors.onPrimary,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Percentage Calculator',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '15 calculators · Local processing · Exact precision',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: widget.themeMode == ThemeMode.dark
              ? 'Switch to light mode'
              : 'Switch to dark mode',
          onPressed: () {
            widget.onToggleTheme();
            persistThemeMode(
              widget.themeMode == ThemeMode.dark
                  ? ThemeMode.light
                  : ThemeMode.dark,
            );
          },
          icon: Icon(
            widget.themeMode == ThemeMode.dark
                ? Icons.light_mode_outlined
                : Icons.dark_mode_outlined,
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryFilter(ColorScheme colors) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: const Text('All (15)'),
          selected: _selectedCategory == null,
          onSelected: (_) {
            setState(() {
              _selectedCategory = null;
            });
          },
        ),
        for (final category in CalculatorCategory.values)
          ChoiceChip(
            label: Text(category.label),
            selected: _selectedCategory == category,
            onSelected: (_) {
              setState(() {
                _selectedCategory = category;
                if (_activeType.category != category) {
                  final first = CalculatorType.values.firstWhere(
                    (c) => c.category == category,
                  );
                  _activeType = first;
                  _firstController.text = first.defaultFirst;
                  _secondController.text = first.defaultSecond;
                }
              });
            },
          ),
      ],
    );
  }

  Widget _buildCalculatorList(ThemeData theme, ColorScheme colors) {
    final items = _visibleCalculators;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final calc in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Material(
                  color: calc == _activeType
                      ? colors.primaryContainer
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => _selectCalculator(calc),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              calc.title,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: calc == _activeType
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: calc == _activeType
                                    ? colors.onPrimaryContainer
                                    : colors.onSurface,
                              ),
                            ),
                          ),
                          if (calc == _activeType)
                            Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: colors.onPrimaryContainer,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculatorDropdown(ThemeData theme) {
    final items = _visibleCalculators;
    return InputDecorator(
      decoration: const InputDecoration(labelText: 'Select Calculator'),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CalculatorType>(
          isExpanded: true,
          isDense: true,
          value: items.contains(_activeType) ? _activeType : items.first,
          items: [
            for (final calc in items)
              DropdownMenuItem(
                value: calc,
                child: Text(calc.title, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (value) {
            if (value != null) _selectCalculator(value);
          },
        ),
      ),
    );
  }

  Widget _buildWorkspace(
    ThemeData theme,
    ColorScheme colors,
    CalculationResult result,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _activeType.title,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _activeType.description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, inner) {
                    final sideBySide = inner.maxWidth >= 460;
                    final firstField = _buildNumberField(
                      label: _activeType.firstLabel,
                      suffix: _activeType.firstSuffix,
                      controller: _firstController,
                    );
                    final secondField = _buildNumberField(
                      label: _activeType.secondLabel,
                      suffix: _activeType.secondSuffix,
                      controller: _secondController,
                    );
                    if (sideBySide) {
                      return Row(
                        children: [
                          Expanded(child: firstField),
                          const SizedBox(width: 12),
                          Expanded(child: secondField),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        firstField,
                        const SizedBox(height: 12),
                        secondField,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<int?>(
                        initialValue: _decimals,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Precision',
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: null,
                            child: Text(
                              'Exact (10 dec)',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(value: 2, child: Text('2 decimals')),
                          DropdownMenuItem(value: 4, child: Text('4 decimals')),
                          DropdownMenuItem(value: 6, child: Text('6 decimals')),
                        ],
                        onChanged: (value) {
                          setState(() => _decimals = value);
                        },
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _loadExample,
                      icon: const Icon(Icons.auto_fix_high, size: 18),
                      label: const Text('Example'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _resetInputs,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        _buildResultCard(theme, colors, result),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Formula & Example',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest.withValues(
                      alpha: 0.55,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SelectableText(
                    _activeType.formula,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontFamily: 'monospace',
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Example: ${_activeType.example}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNumberField({
    required String label,
    required String suffix,
    required TextEditingController controller,
  }) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[-0-9.,]'))],
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix.isEmpty ? null : suffix,
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _buildResultCard(
    ThemeData theme,
    ColorScheme colors,
    CalculationResult result,
  ) {
    if (!result.isValid) {
      return Card(
        color: colors.errorContainer.withValues(alpha: 0.45),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: colors.error),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  result.error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      color: colors.primaryContainer.withValues(alpha: 0.35),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.primaryLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SelectableText(
                        result.primaryValue,
                        style: theme.textTheme.headlineLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _copyResult(result),
                  icon: const Icon(Icons.copy, size: 17),
                  label: const Text('Copy'),
                ),
              ],
            ),
            if (result.breakdown.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final item in result.breakdown)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: colors.outlineVariant.withValues(alpha: 0.7),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          Text(
                            item.value,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'Step-by-step: ${result.explanation}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontFamily: 'monospace',
                color: colors.onSurfaceVariant,
              ),
            ),
            if (result.note != null) ...[
              const SizedBox(height: 8),
              Text(
                result.note!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
