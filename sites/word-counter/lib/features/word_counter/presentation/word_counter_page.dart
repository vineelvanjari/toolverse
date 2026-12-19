import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/file_download.dart';
import '../../../core/utils/theme_bridge.dart';
import '../domain/word_counter.dart';

class WordCounterPage extends StatefulWidget {
  const WordCounterPage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<WordCounterPage> createState() => _WordCounterPageState();
}

class _WordCounterPageState extends State<WordCounterPage> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyTransform(String Function(String) fn, String label) {
    final next = fn(_controller.text);
    setState(() {
      _controller.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
    });
    _showSnack('$label applied.');
  }

  void _clear() {
    setState(() => _controller.clear());
  }

  Future<void> _copyText() async {
    if (_controller.text.isEmpty) {
      _showSnack('Nothing to copy yet.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: _controller.text));
    _showSnack('Text copied to clipboard.');
  }

  Future<void> _copyStats(TextStats stats) async {
    await Clipboard.setData(ClipboardData(text: stats.toSummaryText()));
    _showSnack('Statistics copied to clipboard.');
  }

  void _downloadTxt() {
    if (_controller.text.isEmpty) {
      _showSnack('Enter some text before downloading.');
      return;
    }
    final ok = downloadTextFile(
      filename: 'word-counter-text.txt',
      content: _controller.text,
    );
    if (ok) {
      _showSnack('Downloaded word-counter-text.txt.');
    } else {
      _showSnack(
        'Direct download is available on Web; use Copy on this device.',
      );
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stats = WordCounterEngine.analyze(_controller.text);

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1020),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeader(theme, colors),
                  const SizedBox(height: 14),
                  _buildStatsBar(theme, colors, stats),
                  const SizedBox(height: 14),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              OutlinedButton(
                                onPressed: () => _applyTransform(
                                  WordCounterEngine.toUpperCase,
                                  'UPPERCASE',
                                ),
                                child: const Text('UPPERCASE'),
                              ),
                              OutlinedButton(
                                onPressed: () => _applyTransform(
                                  WordCounterEngine.toLowerCase,
                                  'lowercase',
                                ),
                                child: const Text('lowercase'),
                              ),
                              OutlinedButton(
                                onPressed: () => _applyTransform(
                                  WordCounterEngine.toTitleCase,
                                  'Title Case',
                                ),
                                child: const Text('Title Case'),
                              ),
                              OutlinedButton(
                                onPressed: () => _applyTransform(
                                  WordCounterEngine.removeExtraSpaces,
                                  'Extra spaces removed',
                                ),
                                child: const Text('Trim Spaces'),
                              ),
                              OutlinedButton(
                                onPressed: () => _applyTransform(
                                  WordCounterEngine.removeDuplicateLines,
                                  'Duplicate lines removed',
                                ),
                                child: const Text('Dedupe Lines'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _controller,
                            minLines: 10,
                            maxLines: 18,
                            textAlignVertical: TextAlignVertical.top,
                            decoration: const InputDecoration(
                              hintText:
                                  'Start typing or paste your text here...',
                              alignLabelWithHint: true,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  FilledButton.icon(
                                    onPressed: _copyText,
                                    icon: const Icon(Icons.copy, size: 17),
                                    label: const Text('Copy Text'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _downloadTxt,
                                    icon: const Icon(
                                      Icons.download_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('Download TXT'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _copyStats(stats),
                                    icon: const Icon(
                                      Icons.analytics_outlined,
                                      size: 17,
                                    ),
                                    label: const Text('Copy Stats'),
                                  ),
                                ],
                              ),
                              TextButton.icon(
                                onPressed: _clear,
                                icon: const Icon(Icons.clear_all, size: 18),
                                label: const Text('Clear'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSecondaryStats(theme, colors, stats),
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
          child: Icon(Icons.text_fields, color: colors.onPrimary, size: 20),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Word Counter',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Live Unicode-aware text analysis · 100% local',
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

  Widget _buildStatsBar(ThemeData theme, ColorScheme colors, TextStats stats) {
    final cards = [
      ('Words', '${stats.words}'),
      ('Characters', '${stats.characters}'),
      ('No Spaces', '${stats.charactersNoSpaces}'),
      ('Sentences', '${stats.sentences}'),
      ('Paragraphs', '${stats.paragraphs}'),
      ('Lines', '${stats.lines}'),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 780
            ? 6
            : constraints.maxWidth >= 460
            ? 3
            : 2;
        final width = (constraints.maxWidth - (cols - 1) * 10) / cols;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in cards)
              SizedBox(
                width: width,
                child: Card(
                  color: colors.primaryContainer.withValues(alpha: 0.25),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$2,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: colors.primary,
                          ),
                        ),
                        Text(
                          item.$1,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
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

  Widget _buildSecondaryStats(
    ThemeData theme,
    ColorScheme colors,
    TextStats stats,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        _ChipStat(
          icon: Icons.menu_book_outlined,
          label: 'Reading time: ${stats.readingTimeLabel} (200 wpm)',
        ),
        _ChipStat(
          icon: Icons.record_voice_over_outlined,
          label: 'Speaking time: ${stats.speakingTimeLabel} (130 wpm)',
        ),
        _ChipStat(
          icon: Icons.straighten_outlined,
          label:
              'Avg word length: ${stats.averageWordLength.toStringAsFixed(2)} chars',
        ),
      ],
    );
  }
}

class _ChipStat extends StatelessWidget {
  const _ChipStat({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colors.primary),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
