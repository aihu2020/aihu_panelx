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

final _headingPattern = RegExp(r'^(#{1,4})\s+(.+)$');
final _unorderedPattern = RegExp(r'^(\s*)[-*+]\s+(.+)$');
final _orderedPattern = RegExp(r'^(\s*)(\d+)\.\s+(.+)$');
final _rulePattern = RegExp(r'^\s*(?:-{3,}|\*{3,}|_{3,})\s*$');
final _imagePattern = RegExp(r'^!\[([^\]]*)\]\((https?://[^\s)]+)\)$');

String normalizeMarkdownSource(String raw) {
  return raw
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'</p>\s*<p[^>]*>', caseSensitive: false), '\n\n')
      .replaceAll(RegExp(r'</?p[^>]*>', caseSensitive: false), '\n')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .trim();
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

final class _ImageBlock extends _MdBlock {
  const _ImageBlock(this.alt, this.url);

  final String alt;
  final String url;
}

final class _RuleBlock extends _MdBlock {
  const _RuleBlock();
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
      if (index < lines.length) {
        index++;
      }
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
    if (_rulePattern.hasMatch(trimmed)) {
      flushParagraph();
      blocks.add(const _RuleBlock());
      index++;
      continue;
    }
    if (_headingPattern.firstMatch(trimmed) case final heading?) {
      flushParagraph();
      blocks.add(
        _HeadingBlock(heading.group(1)!.length, heading.group(2)!.trim()),
      );
      index++;
      continue;
    }
    if (_imagePattern.firstMatch(trimmed) case final image?) {
      flushParagraph();
      blocks.add(_ImageBlock(image.group(1)!.trim(), image.group(2)!));
      index++;
      continue;
    }
    if (_unorderedPattern.firstMatch(line) case final bullet?) {
      flushParagraph();
      blocks.add(
        _ListItemBlock(
          marker: '•',
          text: bullet.group(2)!.trim(),
          indent: bullet.group(1)!.length ~/ 2,
        ),
      );
      index++;
      continue;
    }
    if (_orderedPattern.firstMatch(line) case final ordered?) {
      flushParagraph();
      blocks.add(
        _ListItemBlock(
          marker: '${ordered.group(2)}.',
          text: ordered.group(3)!.trim(),
          indent: ordered.group(1)!.length ~/ 2,
        ),
      );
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
            child: SelectableText.rich(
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
        child: SelectableText(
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

  Widget _buildBlock(
    BuildContext context,
    _MdBlock block,
    TextStyle baseStyle,
    TextStyle boldStyle,
  ) {
    final colorScheme = context.colorScheme;
    return switch (block) {
      _HeadingBlock(:final level, :final text) => SelectableText.rich(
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
      _ParagraphBlock(:final text) => SelectableText.rich(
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
              child: SelectableText.rich(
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
      _ImageBlock(:final alt, :final url) => ClipRSuperellipse(
        borderRadius: AppRadius.all(AppCorner.md),
        child: Image.network(
          url,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => alt.isEmpty
              ? const SizedBox.shrink()
              : Text(alt, style: baseStyle),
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
        .copyWith(color: colorScheme.onSurfaceVariant);
    final boldStyle = AppTextStyle.subheadline
        .of(context, emphasized: true)
        .copyWith(color: colorScheme.onSurface);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        for (final block in blocks)
          _buildBlock(context, block, baseStyle, boldStyle),
      ],
    );
  }
}
