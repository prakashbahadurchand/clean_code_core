import 'dart:convert';

import 'package:flutter/material.dart';

/// Titled card used by the inspector detail panes.
class DevtoolsSection extends StatelessWidget {
  const DevtoolsSection({
    super.key,
    required this.title,
    required this.child,
    this.trailing,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ListTile(
            dense: true,
            title: Text(title, style: theme.textTheme.titleSmall),
            subtitle: subtitle == null
                ? null
                : Text(subtitle!, style: theme.textTheme.bodySmall),
            trailing: trailing,
          ),
          Divider(height: 1, color: theme.dividerColor),
          Padding(padding: const EdgeInsets.all(10), child: child),
        ],
      ),
    );
  }
}

/// Selectable monospace block that indents and highlights JSON.
class DevtoolsPrettyBlock extends StatelessWidget {
  const DevtoolsPrettyBlock({super.key, required this.value});
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final text = devtoolsPrettyText(value);
    final isJson = _looksLikeJson(text);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: isJson
              ? _JsonHighlightedText(text: text)
              : SelectableText(
                  text.isEmpty ? '—' : text,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontFamilyFallback: const ['Courier', 'Menlo', 'Monaco'],
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
        ),
      ),
    );
  }
}

class _JsonHighlightedText extends StatelessWidget {
  const _JsonHighlightedText({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final spans = _jsonToSpans(context, text);
    return SelectableText.rich(
      TextSpan(children: spans),
      style: const TextStyle(
        fontFamily: 'monospace',
        fontFamilyFallback: ['Courier', 'Menlo', 'Monaco'],
        fontSize: 13,
        height: 1.4,
      ),
    );
  }

  List<InlineSpan> _jsonToSpans(BuildContext context, String jsonText) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final base = TextStyle(
      fontFamily: 'monospace',
      fontSize: 13,
      color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
    );

    // Refined "DevTools" inspired colors
    final keyStyle = base.copyWith(
      color: isDark ? const Color(0xFFD19A66) : const Color(0xFF881280),
      fontWeight: FontWeight.w600,
    );
    final strStyle = base.copyWith(
      color: isDark ? const Color(0xFF98C379) : const Color(0xFF111111),
    );
    final numStyle = base.copyWith(
      color: isDark ? const Color(0xFF61AFEF) : const Color(0xFF1C00CF),
    );
    final boolStyle = base.copyWith(
      color: isDark ? const Color(0xFFC678DD) : const Color(0xFF2100A5),
      fontWeight: FontWeight.w500,
    );
    final nullStyle = base.copyWith(
      color: isDark ? const Color(0xFF5C6370) : const Color(0xFF808080),
      fontStyle: FontStyle.italic,
    );
    final puncStyle = base.copyWith(
      color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
    );

    // Improved regex: No spaces or backspaces around true/false/null, better string matching
    final re = RegExp(
      r'("(\\.|[^"])*")|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|(true|false|null)|([\{\}\[\]:,])',
      multiLine: true,
    );

    final spans = <InlineSpan>[];
    var idx = 0;

    for (final m in re.allMatches(jsonText)) {
      if (m.start > idx) {
        spans.add(
          TextSpan(text: jsonText.substring(idx, m.start), style: base),
        );
      }

      final token = m.group(0)!;
      var style = base;

      if (token.startsWith('"')) {
        // Efficiently peek ahead for ':' to identify keys
        bool isKey = false;
        for (int i = m.end; i < jsonText.length; i++) {
          final char = jsonText[i];
          if (char == ' ' || char == '\n' || char == '\r' || char == '\t') {
            continue;
          }
          if (char == ':') isKey = true;
          break;
        }
        style = isKey ? keyStyle : strStyle;
      } else if (token == 'true' || token == 'false') {
        style = boolStyle;
      } else if (token == 'null') {
        style = nullStyle;
      } else if (_isNumberToken(token)) {
        style = numStyle;
      } else if ('{}[]:,'.contains(token)) {
        style = puncStyle;
      }

      spans.add(TextSpan(text: token, style: style));
      idx = m.end;
    }

    if (idx < jsonText.length) {
      spans.add(TextSpan(text: jsonText.substring(idx), style: base));
    }

    return spans;
  }

  bool _isNumberToken(String s) =>
      RegExp(r'^-?\d+(\.\d+)?([eE][+-]?\d+)?$').hasMatch(s);
}

/// Indents JSON values and strings; returns anything else as text.
String devtoolsPrettyText(dynamic v) {
  if (v == null) return '';
  if (v is String) {
    final t = v.trim();
    if (_looksLikeJson(t)) {
      try {
        final decoded = json.decode(t);
        return const JsonEncoder.withIndent('  ').convert(decoded);
      } catch (_) {
        // Fallback for truncated/invalid JSON
        return _basicFormatJson(t);
      }
    }
    return v;
  }
  if (v is Map || v is List) {
    try {
      return const JsonEncoder.withIndent('  ').convert(v);
    } catch (_) {
      return v.toString();
    }
  }
  return v.toString();
}

/// A very simple formatter for non-perfect JSON (truncated/invalid)
String _basicFormatJson(String s) {
  final out = StringBuffer();
  var indent = 0;
  var inString = false;
  var escaped = false;

  for (var i = 0; i < s.length; i++) {
    final c = s[i];

    if (escaped) {
      out.write(c);
      escaped = false;
      continue;
    }

    if (c == '"') {
      inString = !inString;
      out.write(c);
      continue;
    }

    if (inString) {
      if (c == r'\') escaped = true;
      out.write(c);
      continue;
    }

    if (c == '{' || c == '[') {
      out.write(c);
      out.write('\n');
      indent++;
      out.write('  ' * indent);
    } else if (c == '}' || c == ']') {
      out.write('\n');
      indent = (indent - 1).clamp(0, 99);
      out.write('  ' * indent);
      out.write(c);
    } else if (c == ',') {
      out.write(c);
      out.write('\n');
      out.write('  ' * indent);
    } else if (c == ':') {
      out.write(c);
      out.write(' ');
    } else if (c != ' ' && c != '\n' && c != '\r' && c != '\t') {
      out.write(c);
    }
  }
  return out.toString();
}

bool _looksLikeJson(String s) {
  final t = s.trim();
  if (t.isEmpty) return false;
  // More inclusive check for truncated JSON
  return t.startsWith('{') || t.startsWith('[');
}
