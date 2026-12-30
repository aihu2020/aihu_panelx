import 'dart:async';

import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

final _inlinePattern = RegExp(
  r'`([^`\n]+)`'
  r'|\[([^\]]+)\]\((https?://[^\s)]+)\)'
  r'|\*\*\*([^\*\n]+)\*\*\*'
  r'|\*\*([^\*\n]+)\*\*'
  r'|__([^_\n]+)__'
  r'|~~([^~\n]+)~~'
  r'|\*([^\*\n]+)\*'
  r'|(https?://[^\s<>()]+)',
);

final _headingPattern = RegExp(r'^(#{1,6})\s*(.+?)\s*#*$');
final _taskPattern = RegExp(r'^(\s*)[-*+]\s+\[([ xX])\]\s+(.+)$');
final _unorderedPattern = RegExp(r'^(\s*)[-*+]\s+(.+)$');
final _orderedPattern = RegExp(r'^(\s*)(\d+)\.\s+(.+)$');
final _rulePattern = RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$');
final _imagePattern = RegExp(r'^!\[([^\]]*)\]\((https?://[^\s)]+)\)$');
final _tableSepPattern = RegExp(r'^\|?(?:\s*:?-{2,}:?\s*\|)+\s*:?-{2,}:?\s*\|?$');

String normalizeMarkdownSource(String raw) {
  var text = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  text = text
      .replaceAllMapped(
        RegExp(r'<h([1-6])[^>]*>(.*?)</h\1>', caseSensitive: false, dotAll: true),
        (m) => '\n${'#' * int.parse(m.group(1)!)} ${m.group(2)!.trim()}\n',
      )
      .replaceAllMapped(
        RegExp(
          r'<a\s+[^>]*href=["\x27](https?://[^"\x27]+)["\x27][^>]*>(.*?)</a>',
          caseSensitive: false,
          dotAll: true,
        ),
        (m) => '[${m.group(2)!.trim()}](${m.group(1)!})',
      )
      .replaceAllMapped(
        RegExp(
          r'<img\s+[^>]*src=["\x27](https?://[^"\x27]+)["\x27][^>]*/?>',
          caseSensitive: false,
        ),
        (m) => '\n![](${m.group(1)!})\n',
      )
      .replaceAllMapped(
        RegExp(r'<(?:strong|b)[^>]*>(.*?)</(?:strong|b)>', caseSensitive: false, dotAll: true),
        (m) => '**${m.group(1)!}**',
      )
      .replaceAllMapped(
        RegExp(r'<(?:em|i)[^>]*>(.*?)</(?:em|i)>', caseSensitive: false, dotAll: true),
        (m) => '*${m.group(1)!}*',
      )
      .replaceAllMapped(
        RegExp(r'<(?:del|s)[^>]*>(.*?)</(?:del|s)>', caseSensitive: false, dotAll: true),
        (m) => '~~${m.group(1)!}~~',
      )
      .replaceAllMapped(
        RegExp(r'<pre[^>]*><code[^>]*>(.*?)</code></pre>', caseSensitive: false, dotAll: true),
        (m) => '\n```\n${m.group(1)!.trim()}\n```\n',
      )
      .replaceAllMapped(
        RegExp(r'<code[^>]*>(.*?)</code>', caseSensitive: false, dotAll: true),
        (m) => '`${m.group(1)!}`',
      )
      .replaceAllMapped(
        RegExp(r'<li[^>]*>(.*?)</li>', caseSensitive: false, dotAll: true),
        (m) => '\n- ${m.group(1)!.trim()}',
      )
      .replaceAllMapped(
        RegExp(r'<blockquote[^>]*>(.*?)</blockquote>', caseSensitive: false, dotAll: true),
        (m) => '\n> ${m.group(1)!.trim()}\n',
      )
      .replaceAll(RegExp(r'<hr\s*/?>', caseSensitive: false), '\n---\n')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>\s*<p[^>]*>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'</?(?:p|div|ul|ol|span|font|section|article)[^>]*>', caseSensitive: false), '\n')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll(RegExp(r'\n{3,}'), '\n\n');
  return text.trim();
}

List<TextSpan> buildMarkdownInlineSpans(
  BuildContext context,
  String text, {
  required TextStyle baseStyle,
  required TextStyle boldStyle,
  List<TapGestureRecognizer>? recognizers,
}) {
  final colorScheme = context.colorScheme;
  final spans = <TextSpan>[];
  var cursor = 0;
  for (final match in _inlinePattern.allMatches(text)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(text: text.substring(cursor, match.start), style: baseStyle),
      );
    }
    if (match.group(1) case final code?) {
      spans.add(
        TextSpan(
          text: ' $code ',
          style: baseStyle.copyWith(
            fontFamily: 'monospace',
            color: colorScheme.onSurface,
            backgroundColor: colorScheme.surfaceContainerHighest.withValues(
              alpha: 0.7,
            ),
          ),
        ),
      );
    } else if (match.group(2) case final label?) {
      final url = match.group(3)!;
      spans.add(_linkSpan(label, url, baseStyle, colorScheme, recognizers));
    } else if (match.group(4) case final boldItalic?) {
      spans.add(
        TextSpan(
          text: boldItalic,
          style: boldStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    } else if ((match.group(5) ?? match.group(6)) case final bold?) {
      spans.add(TextSpan(text: bold, style: boldStyle));
    } else if (match.group(7) case final strike?) {
      spans.add(
        TextSpan(
          text: strike,
          style: baseStyle.copyWith(decoration: TextDecoration.lineThrough),
        ),
      );
    } else if (match.group(8) case final italic?) {
      spans.add(
        TextSpan(
          text: italic,
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ),
      );
    } else if (match.group(9) case final bareUrl?) {
      spans.add(
        _linkSpan(bareUrl, bareUrl, baseStyle, colorScheme, recognizers),
      );
    }
    cursor = match.end;
  }
  if (cursor < text.length) {
    spans.add(TextSpan(text: text.substring(cursor), style: baseStyle));
  }
  if (spans.isEmpty) {
    spans.add(TextSpan(text: text, style: baseStyle));
  }
  return spans;
}

TextSpan _linkSpan(
  String label,
  String url,
  TextStyle baseStyle,
  ColorScheme colorScheme,
  List<TapGestureRecognizer>? recognizers,
) {
  TapGestureRecognizer? recognizer;
  if (recognizers != null) {
    recognizer = TapGestureRecognizer()
      ..onTap = () {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));
        }
      };
    recognizers.add(recognizer);
  }
  return TextSpan(
    text: label,
    recognizer: recognizer,
    style: baseStyle.copyWith(
      color: colorScheme.primary,
      decoration: TextDecoration.underline,
      decorationColor: colorScheme.primary,
    ),
  );
}

List<TextSpan> buildMarkdownTextSpans(BuildContext context, String raw) {
  final source = normalizeMarkdownSource(raw);
  if (source.isEmpty) {
    return const [];
  }
  final colorScheme = context.colorScheme;
  final baseStyle = AppTextStyle.subheadline.of(context);
  final boldStyle = AppTextStyle.subheadline
      .of(context, emphasized: true)
      .copyWith(color: colorScheme.onSurface);
  final headingStyle = AppTextStyle.subheadline
      .of(context, emphasized: true)
      .copyWith(color: colorScheme.primary);
  final lines = source.split('\n');
  final spans = <TextSpan>[];
  var inCode = false;
  for (final rawLine in lines) {
    final trimmed = rawLine.trim();
    if (trimmed.startsWith('```')) {
      inCode = !inCode;
      continue;
    }
    if (trimmed.isEmpty) {
      if (spans.isNotEmpty) {
        spans.add(TextSpan(text: '\n', style: baseStyle));
      }
      continue;
    }
    if (inCode) {
      spans.add(
        TextSpan(
          text: '$rawLine\n',
          style: baseStyle.copyWith(fontFamily: 'monospace'),
        ),
      );
      continue;
    }
    if (_rulePattern.hasMatch(trimmed)) {
      continue;
    }
    if (_headingPattern.firstMatch(trimmed) case final heading?) {
      spans
        ..add(TextSpan(text: '\n', style: baseStyle))
        ..addAll(
          buildMarkdownInlineSpans(
            context,
            heading.group(2)!.trim(),
            baseStyle: headingStyle,
            boldStyle: headingStyle,
          ),
        )
        ..add(TextSpan(text: '\n', style: baseStyle));
      continue;
    }
    if (_unorderedPattern.firstMatch(rawLine) case final bullet?) {
      spans
        ..add(TextSpan(text: '• ', style: baseStyle))
        ..addAll(
          buildMarkdownInlineSpans(
            context,
            bullet.group(2)!.trim(),
            baseStyle: baseStyle,
            boldStyle: boldStyle,
          ),
        )
        ..add(TextSpan(text: '\n', style: baseStyle));
      continue;
    }
    if (_orderedPattern.firstMatch(rawLine) case final ordered?) {
      spans
        ..add(TextSpan(text: '${ordered.group(2)}. ', style: boldStyle))
        ..addAll(
          buildMarkdownInlineSpans(
            context,
            ordered.group(3)!.trim(),
            baseStyle: baseStyle,
            boldStyle: boldStyle,
          ),
        )
        ..add(TextSpan(text: '\n', style: baseStyle));
      continue;
    }
    final lineText = trimmed.startsWith('>')
        ? trimmed.substring(1).trim()
        : trimmed;
    spans
      ..addAll(
        buildMarkdownInlineSpans(
          context,
          lineText,
          baseStyle: baseStyle,
          boldStyle: boldStyle,
        ),
      )
      ..add(TextSpan(text: '\n', style: baseStyle));
  }
  return spans;
}

sealed class _MdBlock {
  const _MdBlock();
}

final class _HeadingBlock extends _MdBlock {
  const _HeadingBlock(this.level, this.text);

  final int level;
  final String text;
}

final class _ParagraphBlock extends _MdBlock {
  const _ParagraphBlock(this.text);

  final String text;
}

final class _QuoteBlock extends _MdBlock {
  const _QuoteBlock(this.text);

  final String text;
}

final class _CodeBlock extends _MdBlock {
  const _CodeBlock(this.code);

  final String code;
}

final class _ListItemBlock extends _MdBlock {
  const _ListItemBlock({
    required this.marker,
    required this.text,
    required this.indent,
  });

  final String marker;
  final String text;
  final int indent;
}

final class _TableBlock extends _MdBlock {
  const _TableBlock({required this.headers, required this.rows});

  final List<String> headers;
  final List<List<String>> rows;
}

final class _ImageBlock extends _MdBlock {
  const _ImageBlock(this.alt, this.url);

  final String alt;
  final String url;
}

final class _RuleBlock extends _MdBlock {
  const _RuleBlock();
}

List<String> _splitTableRow(String line) {
  var trimmed = line.trim();
  if (trimmed.startsWith('|')) trimmed = trimmed.substring(1);
  if (trimmed.endsWith('|')) trimmed = trimmed.substring(0, trimmed.length - 1);
  return [for (final cell in trimmed.split('|')) cell.trim()];
}

_MdBlock? _tryParseLineBlock(String line, String trimmed) {
  if (_rulePattern.hasMatch(trimmed)) {
    return const _RuleBlock();
  }
  if (_headingPattern.firstMatch(trimmed) case final heading?) {
    return _HeadingBlock(heading.group(1)!.length, heading.group(2)!.trim());
  }
  if (_imagePattern.firstMatch(trimmed) case final image?) {
    return _ImageBlock(image.group(1)!.trim(), image.group(2)!);
  }
  if (_taskPattern.firstMatch(line) case final task?) {
    final checked = task.group(2)!.toLowerCase() == 'x';
    return _ListItemBlock(
      marker: checked ? '☑' : '☐',
      text: task.group(3)!.trim(),
      indent: task.group(1)!.length ~/ 2,
    );
  }
  if (_unorderedPattern.firstMatch(line) case final bullet?) {
    return _ListItemBlock(
      marker: '•',
      text: bullet.group(2)!.trim(),
      indent: bullet.group(1)!.length ~/ 2,
    );
  }
  if (_orderedPattern.firstMatch(line) case final ordered?) {
    return _ListItemBlock(
      marker: '${ordered.group(2)}.',
      text: ordered.group(3)!.trim(),
      indent: ordered.group(1)!.length ~/ 2,
    );
  }
  return null;
}

List<_MdBlock> _parseMarkdownBlocks(String raw) {
  final source = normalizeMarkdownSource(raw);
  if (source.isEmpty) {
    return const [];
  }
  final lines = source.split('\n');
  final blocks = <_MdBlock>[];
  final paragraph = <String>[];
  final quote = <String>[];

  void flushParagraph() {
    if (paragraph.isEmpty) return;
    blocks.add(_ParagraphBlock(paragraph.join('\n')));
    paragraph.clear();
  }

  void flushQuote() {
    if (quote.isEmpty) return;
    blocks.add(_QuoteBlock(quote.join('\n')));
    quote.clear();
  }

  var index = 0;
  while (index < lines.length) {
    final line = lines[index];
    final trimmed = line.trim();
    if (trimmed.startsWith('```')) {
      flushParagraph();
      flushQuote();
      final codeLines = <String>[];
      index++;
      while (index < lines.length && !lines[index].trim().startsWith('```')) {
        codeLines.add(lines[index]);
        index++;
      }
      if (index < lines.length) index++;
      blocks.add(_CodeBlock(codeLines.join('\n')));
      continue;
    }
    if (trimmed.isEmpty) {
      flushParagraph();
      flushQuote();
      index++;
      continue;
    }
    if (trimmed.startsWith('>')) {
      flushParagraph();
      quote.add(trimmed.substring(1).trim());
      index++;
      continue;
    }
    flushQuote();
    if (index + 1 < lines.length &&
        trimmed.contains('|') &&
        _tableSepPattern.hasMatch(lines[index + 1].trim())) {
      flushParagraph();
      final headers = _splitTableRow(trimmed);
      index += 2;
      final rows = <List<String>>[];
      while (index < lines.length && lines[index].trim().contains('|')) {
        rows.add(_splitTableRow(lines[index]));
        index++;
      }
      blocks.add(_TableBlock(headers: headers, rows: rows));
      continue;
    }
    if (_tryParseLineBlock(line, trimmed) case final block?) {
      flushParagraph();
      blocks.add(block);
      index++;
      continue;
    }
    paragraph.add(trimmed);
    index++;
  }
  flushParagraph();
  flushQuote();
  return blocks;
}

class XboardMarkdownView extends StatefulWidget {
  const XboardMarkdownView({super.key, required this.data});

  final String data;

  @override
  State<XboardMarkdownView> createState() => _XboardMarkdownViewState();
}

class _XboardMarkdownViewState extends State<XboardMarkdownView> {
  final _recognizers = <TapGestureRecognizer>[];

  void _clearRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _clearRecognizers();
    super.dispose();
  }

  TextStyle _headingStyle(BuildContext context, int level) {
    final color = context.colorScheme.onSurface;
    return switch (level) {
      1 => AppTextStyle.title2.of(context, emphasized: true),
      2 => AppTextStyle.title3.of(context, emphasized: true),
      3 => AppTextStyle.headline.of(context, emphasized: true),
      _ => AppTextStyle.subheadline.of(context, emphasized: true),
    }.copyWith(color: color);
  }

  Widget _buildQuote(
    BuildContext context,
    String text,
    TextStyle baseStyle,
    TextStyle boldStyle,
  ) {
    final colorScheme = context.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: ShapeDecoration(
        color: colorScheme.primaryContainer.withValues(alpha: 0.35),
        shape: AppShape.all(AppCorner.sm),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Container(
            width: 3,
            height: 18,
            decoration: ShapeDecoration(
              color: colorScheme.primary,
              shape: AppShape.full,
            ),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: buildMarkdownInlineSpans(
                  context,
                  text,
                  baseStyle: baseStyle,
                  boldStyle: boldStyle,
                  recognizers: _recognizers,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCode(BuildContext context, String code) {
    final colorScheme = context.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: ShapeDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        shape: AppShape.all(AppCorner.sm),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text(
          code,
          style: AppTextStyle.footnote
              .of(context)
              .copyWith(
                fontFamily: 'monospace',
                color: colorScheme.onSurface,
              ),
        ),
      ),
    );
  }

  Widget _buildTable(
    BuildContext context,
    List<String> headers,
    List<List<String>> rows,
    TextStyle baseStyle,
    TextStyle boldStyle,
  ) {
    final colorScheme = context.colorScheme;
    final borderColor = colorScheme.outlineVariant.withValues(alpha: 0.5);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        border: TableBorder.all(color: borderColor, width: 0.75),
        children: [
          TableRow(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
            ),
            children: [
              for (final cell in headers)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: buildMarkdownInlineSpans(
                        context,
                        cell,
                        baseStyle: boldStyle,
                        boldStyle: boldStyle,
                        recognizers: _recognizers,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: [
                for (var i = 0; i < headers.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Text.rich(
                      TextSpan(
                        children: buildMarkdownInlineSpans(
                          context,
                          i < row.length ? row[i] : '',
                          baseStyle: baseStyle,
                          boldStyle: boldStyle,
                          recognizers: _recognizers,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildBlock(
    BuildContext context,
    _MdBlock block,
    TextStyle baseStyle,
    TextStyle boldStyle,
  ) {
    final colorScheme = context.colorScheme;
    return switch (block) {
      _HeadingBlock(:final level, :final text) => Text.rich(
        TextSpan(
          children: buildMarkdownInlineSpans(
            context,
            text,
            baseStyle: _headingStyle(context, level),
            boldStyle: _headingStyle(context, level),
            recognizers: _recognizers,
          ),
        ),
      ),
      _ParagraphBlock(:final text) => Text.rich(
        TextSpan(
          children: buildMarkdownInlineSpans(
            context,
            text,
            baseStyle: baseStyle,
            boldStyle: boldStyle,
            recognizers: _recognizers,
          ),
        ),
      ),
      _QuoteBlock(:final text) => _buildQuote(
        context,
        text,
        baseStyle,
        boldStyle,
      ),
      _CodeBlock(:final code) => _buildCode(context, code),
      _TableBlock(:final headers, :final rows) => _buildTable(
        context,
        headers,
        rows,
        baseStyle,
        boldStyle,
      ),
      _ListItemBlock(:final marker, :final text, :final indent) => Padding(
        padding: EdgeInsetsDirectional.only(start: indent * 14.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(
              marker,
              style: boldStyle.copyWith(color: colorScheme.primary),
            ),
            Expanded(
              child: Text.rich(
                TextSpan(
                  children: buildMarkdownInlineSpans(
                    context,
                    text,
                    baseStyle: baseStyle,
                    boldStyle: boldStyle,
                    recognizers: _recognizers,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      _ImageBlock(:final alt, :final url) => ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 260),
        child: ClipRSuperellipse(
          borderRadius: AppRadius.all(AppCorner.md),
          child: Image.network(
            url,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => alt.isEmpty
                ? const SizedBox.shrink()
                : Text(alt, style: baseStyle),
          ),
        ),
      ),
      _RuleBlock() => const Divider(),
    };
  }

  @override
  Widget build(BuildContext context) {
    _clearRecognizers();
    final blocks = _parseMarkdownBlocks(widget.data);
    if (blocks.isEmpty) {
      return const SizedBox.shrink();
    }
    final colorScheme = context.colorScheme;
    final baseStyle = AppTextStyle.subheadline
        .of(context)
        .copyWith(color: colorScheme.onSurface);
    final boldStyle = AppTextStyle.subheadline
        .of(context, emphasized: true)
        .copyWith(color: colorScheme.onSurface);
    return SelectionArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          for (final block in blocks)
            _buildBlock(context, block, baseStyle, boldStyle),
        ],
      ),
    );
  }
}
