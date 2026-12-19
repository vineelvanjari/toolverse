import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/file_download.dart';
import '../../../core/utils/theme_bridge.dart';
import '../domain/json_formatter.dart';

class JsonFormatterPage extends StatefulWidget {
  const JsonFormatterPage({
    super.key,
    required this.themeMode,
    required this.onToggleTheme,
  });

  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;

  @override
  State<JsonFormatterPage> createState() => _JsonFormatterPageState();
}

class _JsonFormatterPageState extends State<JsonFormatterPage> {
  final TextEditingController _inputController = TextEditingController();
  JsonIndent _indent = JsonIndent.twoSpaces;
  bool _minifyMode = false;
  bool _treeView = false;
  late JsonProcessResult _result;

  @override
  void initState() {
    super.initState();
    _inputController.text = JsonFormatterEngine.sampleJson;
    _recompute();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _recompute() {
    _result = _minifyMode
        ? JsonFormatterEngine.minify(_inputController.text)
        : JsonFormatterEngine.format(_inputController.text, indent: _indent);
  }

  void _formatAction() {
    setState(() {
      _minifyMode = false;
      _treeView = false;
      _recompute();
      if (_result.isValid) {
        _inputController.text = _result.output;
      }
    });
    _showSnack(_result.isValid ? 'JSON formatted.' : 'Invalid JSON.');
  }

  void _minifyAction() {
    setState(() {
      _minifyMode = true;
      _treeView = false;
      _recompute();
      if (_result.isValid) {
        _inputController.text = _result.output;
      }
    });
    _showSnack(_result.isValid ? 'JSON minified.' : 'Invalid JSON.');
  }

  void _validateAction() {
    setState(() {
      _result = JsonFormatterEngine.validate(_inputController.text);
    });
    _showSnack(
      _result.isValid
          ? 'Valid JSON!'
          : 'Syntax error (${_result.formattedErrorLocation}).',
    );
  }

  void _loadSample() {
    setState(() {
      _minifyMode = false;
      _inputController.text = JsonFormatterEngine.sampleJson;
      _recompute();
    });
  }

  void _clear() {
    setState(() {
      _inputController.clear();
      _recompute();
    });
  }

  Future<void> _copyOutput() async {
    final text = _result.isValid ? _result.output : _inputController.text;
    if (text.isEmpty) {
      _showSnack('Nothing to copy yet.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('Copied to clipboard.');
  }

  void _downloadJson() {
    if (!_result.isValid) {
      _showSnack('Fix JSON syntax errors before downloading.');
      return;
    }
    final ok = downloadTextFile(
      filename: _minifyMode ? 'minified.json' : 'formatted.json',
      content: _result.output,
    );
    if (ok) {
      _showSnack('Downloaded JSON file.');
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

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 820;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(theme, colors),
                      const SizedBox(height: 12),
                      _buildToolbar(theme),
                      const SizedBox(height: 12),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildInputCard(theme)),
                            const SizedBox(width: 14),
                            Expanded(child: _buildOutputCard(theme, colors)),
                          ],
                        )
                      else ...[
                        _buildInputCard(theme),
                        const SizedBox(height: 14),
                        _buildOutputCard(theme, colors),
                      ],
                      if (_result.isValid && _result.stats != null) ...[
                        const SizedBox(height: 12),
                        _buildStatsBar(theme, colors, _result.stats!),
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
          child: Text(
            '{}',
            style: TextStyle(
              color: colors.onPrimary,
              fontWeight: FontWeight.w800,
              fontFamily: 'monospace',
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'JSON Formatter',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                'Format, minify, validate & inspect JSON locally',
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

  Widget _buildToolbar(ThemeData theme) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: _formatAction,
          icon: const Icon(Icons.auto_fix_high, size: 17),
          label: const Text('Format'),
        ),
        OutlinedButton.icon(
          onPressed: _minifyAction,
          icon: const Icon(Icons.compress, size: 17),
          label: const Text('Minify'),
        ),
        OutlinedButton.icon(
          onPressed: _validateAction,
          icon: const Icon(Icons.verified_outlined, size: 17),
          label: const Text('Validate'),
        ),
        SizedBox(
          width: 145,
          child: DropdownButtonFormField<JsonIndent>(
            initialValue: _indent,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Indent',
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            items: [
              for (final opt in JsonIndent.values)
                DropdownMenuItem(
                  value: opt,
                  child: Text(opt.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() {
                _indent = value;
                _minifyMode = false;
                _recompute();
              });
            },
          ),
        ),
        FilterChip(
          label: const Text('Tree View'),
          selected: _treeView,
          onSelected: (v) => setState(() => _treeView = v),
        ),
        TextButton.icon(
          onPressed: _loadSample,
          icon: const Icon(Icons.description_outlined, size: 17),
          label: const Text('Sample'),
        ),
        TextButton.icon(
          onPressed: _clear,
          icon: const Icon(Icons.clear_all, size: 17),
          label: const Text('Clear'),
        ),
      ],
    );
  }

  Widget _buildInputCard(ThemeData theme) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Input JSON',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _inputController,
              minLines: 14,
              maxLines: 20,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
              decoration: const InputDecoration(hintText: '{"key": "value"}'),
              onChanged: (_) => setState(_recompute),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOutputCard(ThemeData theme, ColorScheme colors) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        _result.isValid
                            ? Icons.check_circle_outline
                            : Icons.error_outline,
                        size: 18,
                        color: _result.isValid ? colors.primary : colors.error,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _result.isValid ? 'Valid JSON' : 'Invalid JSON',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: _result.isValid
                              ? colors.primary
                              : colors.error,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy output',
                  onPressed: _copyOutput,
                  icon: const Icon(Icons.copy, size: 19),
                ),
                IconButton(
                  tooltip: 'Download JSON',
                  onPressed: _downloadJson,
                  icon: const Icon(Icons.download_outlined, size: 19),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!_result.isValid)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colors.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _result.errorMessage ?? 'Invalid JSON syntax.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.onErrorContainer,
                      ),
                    ),
                    if (_result.errorLine != null ||
                        _result.errorOffset != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Location: ${_result.formattedErrorLocation}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                          color: colors.onErrorContainer,
                        ),
                      ),
                    ],
                  ],
                ),
              )
            else if (_treeView)
              Container(
                constraints: const BoxConstraints(
                  minHeight: 280,
                  maxHeight: 420,
                ),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: SingleChildScrollView(
                  child: _JsonTreeNode(
                    label: 'root',
                    value: _result.parsed,
                    initiallyExpanded: true,
                  ),
                ),
              )
            else
              Container(
                constraints: const BoxConstraints(
                  minHeight: 280,
                  maxHeight: 420,
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colors.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _result.output,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsBar(ThemeData theme, ColorScheme colors, JsonStats stats) {
    final items = [
      ('Objects', '${stats.objects}'),
      ('Arrays', '${stats.arrays}'),
      ('Keys', '${stats.keys}'),
      ('Max Depth', '${stats.maxDepth}'),
      ('Strings', '${stats.strings}'),
      ('Numbers', '${stats.numbers}'),
      ('Size', '${stats.bytesUtf8} bytes'),
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            child: Text(
              '${item.$1}: ${item.$2}',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}

class _JsonTreeNode extends StatefulWidget {
  const _JsonTreeNode({
    required this.label,
    required this.value,
    this.initiallyExpanded = false,
  });

  final String label;
  final Object? value;
  final bool initiallyExpanded;

  @override
  State<_JsonTreeNode> createState() => _JsonTreeNodeState();
}

class _JsonTreeNodeState extends State<_JsonTreeNode> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.initiallyExpanded;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final val = widget.value;

    if (val is Map) {
      final entries = val.entries.toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                    size: 16,
                  ),
                  Text(
                    '${widget.label}: {${entries.length}}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final entry in entries)
                    _JsonTreeNode(
                      label: entry.key.toString(),
                      value: entry.value,
                    ),
                ],
              ),
            ),
        ],
      );
    }

    if (val is List) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_arrow_right,
                    size: 16,
                  ),
                  Text(
                    '${widget.label}: [${val.length}]',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded)
            Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < val.length; i++)
                    _JsonTreeNode(label: '[$i]', value: val[i]),
                ],
              ),
            ),
        ],
      );
    }

    final display = jsonEncode(val);
    return Padding(
      padding: const EdgeInsets.only(left: 18, top: 2, bottom: 2),
      child: SelectableText.rich(
        TextSpan(
          style: const TextStyle(fontFamily: 'monospace', fontSize: 12.5),
          children: [
            TextSpan(
              text: '${widget.label}: ',
              style: TextStyle(color: colors.onSurfaceVariant),
            ),
            TextSpan(
              text: display,
              style: TextStyle(
                color: val == null
                    ? colors.error
                    : val is String
                    ? colors.primary
                    : colors.secondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
