import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/theme_bridge.dart';
import '../domain/age_calculator.dart';

class AgePage extends StatefulWidget {
  const AgePage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<AgePage> createState() => _AgePageState();
}

class _AgePageState extends State<AgePage> {
  late DateOnly _birthDate;
  late DateOnly _asOfDate;
  bool _showZodiac = false;

  @override
  void initState() {
    super.initState();
    _asOfDate = DateOnly.today();
    _birthDate = DateOnly(_asOfDate.year - 25, _asOfDate.month, _asOfDate.day);
    if (!_birthDate.isValid) {
      _birthDate = DateOnly(_asOfDate.year - 25, _asOfDate.month, 28);
    }
  }

  Future<void> _pickBirthDate() async {
    final today = DateOnly.today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate.toUtc(),
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(today.year, today.month, today.day),
      helpText: 'Select Date of Birth',
    );
    if (picked != null) {
      setState(() => _birthDate = DateOnly.fromDateTime(picked));
    }
  }

  Future<void> _pickAsOfDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _asOfDate.toUtc(),
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(2200, 12, 31),
      helpText: 'Select Target ("As of") Date',
    );
    if (picked != null) {
      setState(() => _asOfDate = DateOnly.fromDateTime(picked));
    }
  }

  void _reset() {
    final today = DateOnly.today();
    setState(() {
      _asOfDate = today;
      _birthDate = DateOnly(
        today.year - 25,
        today.month,
        today.month == 2 &&
                today.day == 29 &&
                !AgeCalculatorEngine.isLeapYear(today.year - 25)
            ? 28
            : today.day,
      );
      _showZodiac = false;
    });
  }

  Future<void> _copy(AgeCalculationResult result) async {
    await Clipboard.setData(
      ClipboardData(text: result.toCopyText(includeZodiac: _showZodiac)),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Age results copied to clipboard.'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatInt(int value) {
    final s = value.toString();
    final buf = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final posFromEnd = s.length - i;
      buf.write(s[i]);
      if (posFromEnd > 1 && posFromEnd % 3 == 1) {
        buf.write(',');
      }
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final result = AgeCalculatorEngine.calculate(
      birthDate: _birthDate,
      asOfDate: _asOfDate,
    );

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(theme, colors),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final wide = constraints.maxWidth >= 500;
                              final dobTile = _DateButton(
                                label: 'Date of Birth',
                                value: _birthDate.formatted,
                                sublabel: _birthDate.weekdayName,
                                icon: Icons.cake_outlined,
                                onTap: _pickBirthDate,
                              );
                              final asOfTile = _DateButton(
                                label: 'Calculate Age As Of',
                                value: _asOfDate.formatted,
                                sublabel: _asOfDate.weekdayName,
                                icon: Icons.calendar_today_outlined,
                                onTap: _pickAsOfDate,
                              );
                              if (wide) {
                                return Row(
                                  children: [
                                    Expanded(child: dobTile),
                                    const SizedBox(width: 12),
                                    Expanded(child: asOfTile),
                                  ],
                                );
                              }
                              return Column(
                                children: [
                                  dobTile,
                                  const SizedBox(height: 12),
                                  asOfTile,
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () {
                                  setState(() => _asOfDate = DateOnly.today());
                                },
                                icon: const Icon(Icons.today, size: 17),
                                label: const Text('Use Today'),
                              ),
                              OutlinedButton.icon(
                                onPressed: _reset,
                                icon: const Icon(Icons.refresh, size: 17),
                                label: const Text('Reset'),
                              ),
                              FilterChip(
                                label: const Text('Show Zodiac (info)'),
                                selected: _showZodiac,
                                onSelected: (v) {
                                  setState(() => _showZodiac = v);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (!result.isValid)
                    Card(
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
                    )
                  else ...[
                    _buildPrimaryAgeCard(theme, colors, result),
                    const SizedBox(height: 14),
                    _buildStatsGrid(theme, colors, result),
                    if (_showZodiac) ...[
                      const SizedBox(height: 14),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_outlined,
                                color: colors.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Zodiac Sign (Informational): ${result.zodiac.sign}',
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                    Text(
                                      'Standard Western date range: ${result.zodiac.dateRange}',
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colors) {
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
          child: Icon(Icons.cake_outlined, color: colors.onPrimary, size: 19),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Age Calculator',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Exact date-only calculation · Leap-year safe · 100% local',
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

  Widget _buildPrimaryAgeCard(
    ThemeData theme,
    ColorScheme colors,
    AgeCalculationResult result,
  ) {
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
                        'Exact Age',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 14,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.end,
                        children: [
                          _BigUnit(value: '${result.years}', label: 'years'),
                          _BigUnit(value: '${result.months}', label: 'months'),
                          _BigUnit(value: '${result.days}', label: 'days'),
                        ],
                      ),
                    ],
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _copy(result),
                  icon: const Icon(Icons.copy, size: 17),
                  label: const Text('Copy'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              result.isBirthdayToday
                  ? 'Happy Birthday! Today matches your birth date.'
                  : 'Next birthday: ${result.nextBirthdayDate.formatted} (${result.nextBirthdayDate.weekdayName}) — in ${_formatInt(result.daysUntilNextBirthday)} days',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (result.isLeapDayBirthday) ...[
              const SizedBox(height: 6),
              Text(
                'Note: For Feb 29 birthdays in non-leap years, this tool observes the birthday on Feb 28.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatsGrid(
    ThemeData theme,
    ColorScheme colors,
    AgeCalculationResult result,
  ) {
    final items = [
      ('Day Born On', result.birthDate.weekdayName, Icons.event_outlined),
      (
        'Total Months',
        _formatInt(result.totalMonths),
        Icons.calendar_view_month,
      ),
      (
        'Total Weeks',
        '${_formatInt(result.totalWeeks)} w, ${result.remainingWeekDays} d',
        Icons.date_range_outlined,
      ),
      ('Total Days', _formatInt(result.totalDays), Icons.wb_sunny_outlined),
      (
        'Total Hours (approx)',
        _formatInt(result.totalHours),
        Icons.schedule_outlined,
      ),
      (
        'Next Birthday In',
        result.isBirthdayToday
            ? 'Today'
            : '${_formatInt(result.daysUntilNextBirthday)} days',
        Icons.celebration_outlined,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 680
            ? 3
            : constraints.maxWidth >= 420
            ? 2
            : 1;
        final width = (constraints.maxWidth - (cols - 1) * 12) / cols;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(item.$3, size: 17, color: colors.primary),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                item.$1,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        SelectableText(
                          item.$2,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DateButton extends StatelessWidget {
  const _DateButton({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final String sublabel;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, suffixIcon: Icon(icon)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              sublabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BigUnit extends StatelessWidget {
  const _BigUnit({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        SelectableText(
          value,
          style: theme.textTheme.headlineLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: colors.primary,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: theme.textTheme.titleMedium?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
