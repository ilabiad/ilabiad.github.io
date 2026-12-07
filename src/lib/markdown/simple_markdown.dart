import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content_loader.dart';

// ---------------------------------------------------------------------------
// AST nodes produced by our custom Markdown parser
// ---------------------------------------------------------------------------

sealed class MarkdownBlock {
  const MarkdownBlock();
}

class HeadingBlock extends MarkdownBlock {
  const HeadingBlock({required this.level, required this.text});
  final int level; // 1 = #, 2 = ##, 3 = ###
  final String text;
}

class ParagraphBlock extends MarkdownBlock {
  const ParagraphBlock({required this.lines});
  final List<String> lines;
}

class BulletListBlock extends MarkdownBlock {
  const BulletListBlock({required this.items});
  final List<String> items;
}

class SpacerBlock extends MarkdownBlock {
  const SpacerBlock({required this.height});
  final double height;
}

class ColumnsBlock extends MarkdownBlock {
  const ColumnsBlock({required this.columns});
  final List<List<MarkdownBlock>> columns;
}

class WidgetPlaceholderBlock extends MarkdownBlock {
  const WidgetPlaceholderBlock({required this.name});
  final String name;
}

class PaperBlock extends MarkdownBlock {
  const PaperBlock({
    required this.title,
    this.url,
    this.authors,
    this.venue,
  });

  final String title;
  final String? url;
  final String? authors;
  final String? venue;
}

sealed class InlineToken {
  const InlineToken();
}

class PlainTextToken extends InlineToken {
  const PlainTextToken(this.text);
  final String text;
}

class LinkToken extends InlineToken {
  const LinkToken({required this.label, required this.url});
  final String label;
  final String url;
}

class BoldToken extends InlineToken {
  const BoldToken(this.children);
  final List<InlineToken> children;
}

class ItalicToken extends InlineToken {
  const ItalicToken(this.children);
  final List<InlineToken> children;
}

class CodeToken extends InlineToken {
  const CodeToken(this.text);
  final String text;
}

// ---------------------------------------------------------------------------
// Custom Markdown Parser (pure Dart, zero external packages)
// ---------------------------------------------------------------------------

/// Parses our lightweight Markdown dialect into structured [MarkdownBlock]s.
///
/// Supported block syntax:
/// - `# Heading 1`, `## Heading 2`, `### Heading 3`
/// - Paragraphs separated by blank lines (single newlines stay in the same block)
/// - Bullet lists (`- item` or `* item`)
/// - Vertical spacers: `:::spacer 200`
/// - Multi-column sections:
///   ```
///   :::columns
///   ## Left
///   ...
///   |||
///   ## Right
///   ...
///   :::
///   ```
/// - Embedded custom Flutter widgets: `{{widget_name}}`
///
/// Supported inline syntax:
/// - `[link text](https://example.com)`
/// - `**bold**`
/// - `*italic*`
/// - `` `inline code` ``
class SimpleMarkdownParser {
  const SimpleMarkdownParser._();

  static final RegExp _headingRegex = RegExp(r'^(#{1,3})\s+(.*)$');
  static final RegExp _spacerRegex = RegExp(r'^:::spacer\s+(\d+(?:\.\d+)?)\s*$');
  static final RegExp _widgetRegex = RegExp(r'^\{\{([a-zA-Z0-9_-]+)\}\}$');
  static final RegExp _bulletRegex = RegExp(r'^[-*]\s+(.*)$');

  static final RegExp _inlineRegex = RegExp(
    r'\[([^\]]+)\]\(([^)]+)\)|\*\*([^*]+)\*\*|\*([^*]+)\*|`([^`]+)`',
  );

  static List<MarkdownBlock> parseBlocks(String source) {
    final normalized = source.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final lines = normalized.split('\n');
    final blocks = <MarkdownBlock>[];

    int i = 0;
    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();

      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      // Multi-column block: :::columns ... ||| ... :::
      if (trimmed == ':::columns') {
        i++;
        final columnSources = <List<String>>[[]];
        while (i < lines.length && lines[i].trim() != ':::') {
          if (lines[i].trim() == '|||') {
            columnSources.add([]);
          } else {
            columnSources.last.add(lines[i]);
          }
          i++;
        }
        if (i < lines.length && lines[i].trim() == ':::') {
          i++;
        }
        blocks.add(ColumnsBlock(
          columns: columnSources
              .map((colLines) => parseBlocks(colLines.join('\n')))
              .toList(),
        ));
        continue;
      }

      // Structured paper block: :::paper ... :::
      if (trimmed == ':::paper') {
        i++;
        final fields = <String, String>{};
        while (i < lines.length && lines[i].trim() != ':::') {
          final entry = lines[i].trim();
          final colonIdx = entry.indexOf(':');
          if (colonIdx > 0) {
            final key = entry.substring(0, colonIdx).trim().toLowerCase();
            final value = entry.substring(colonIdx + 1).trim();
            if (value.isNotEmpty) {
              fields[key] = value;
            }
          }
          i++;
        }
        if (i < lines.length && lines[i].trim() == ':::') {
          i++;
        }
        if (fields['title'] != null) {
          blocks.add(PaperBlock(
            title: fields['title']!,
            url: fields['url'],
            authors: fields['authors'],
            venue: fields['venue'],
          ));
        }
        continue;
      }

      // Spacer directive: :::spacer 200
      final spacerMatch = _spacerRegex.firstMatch(trimmed);
      if (spacerMatch != null) {
        blocks.add(SpacerBlock(height: double.parse(spacerMatch.group(1)!)));
        i++;
        continue;
      }

      // Custom widget placeholder: {{tumbleweed}}
      final widgetMatch = _widgetRegex.firstMatch(trimmed);
      if (widgetMatch != null) {
        blocks.add(WidgetPlaceholderBlock(name: widgetMatch.group(1)!));
        i++;
        continue;
      }

      // Headings: #, ##, ###
      final headingMatch = _headingRegex.firstMatch(trimmed);
      if (headingMatch != null) {
        blocks.add(HeadingBlock(
          level: headingMatch.group(1)!.length,
          text: headingMatch.group(2)!.trim(),
        ));
        i++;
        continue;
      }

      // Bullet list: - item / * item
      if (_bulletRegex.hasMatch(trimmed)) {
        final items = <String>[];
        while (i < lines.length) {
          final m = _bulletRegex.firstMatch(lines[i].trim());
          if (m == null) break;
          items.add(m.group(1)!.trim());
          i++;
        }
        blocks.add(BulletListBlock(items: items));
        continue;
      }

      // Paragraph: consecutive non-empty plain text lines
      final paragraphLines = <String>[];
      while (i < lines.length) {
        final current = lines[i].trim();
        if (current.isEmpty ||
            current == ':::columns' ||
            current == ':::paper' ||
            current == ':::' ||
            _spacerRegex.hasMatch(current) ||
            _widgetRegex.hasMatch(current) ||
            _headingRegex.hasMatch(current) ||
            _bulletRegex.hasMatch(current)) {
          break;
        }
        paragraphLines.add(lines[i].trimRight());
        i++;
      }
      if (paragraphLines.isNotEmpty) {
        blocks.add(ParagraphBlock(lines: paragraphLines));
      }
    }

    return blocks;
  }

  static List<InlineToken> parseInline(String text) {
    final tokens = <InlineToken>[];
    int lastIndex = 0;

    for (final match in _inlineRegex.allMatches(text)) {
      if (match.start > lastIndex) {
        tokens.add(PlainTextToken(text.substring(lastIndex, match.start)));
      }

      if (match.group(1) != null && match.group(2) != null) {
        // [label](url)
        tokens.add(LinkToken(label: match.group(1)!, url: match.group(2)!));
      } else if (match.group(3) != null) {
        // **bold**
        tokens.add(BoldToken(parseInline(match.group(3)!)));
      } else if (match.group(4) != null) {
        // *italic*
        tokens.add(ItalicToken(parseInline(match.group(4)!)));
      } else if (match.group(5) != null) {
        // `code`
        tokens.add(CodeToken(match.group(5)!));
      }

      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      tokens.add(PlainTextToken(text.substring(lastIndex)));
    }

    return tokens;
  }
}

// ---------------------------------------------------------------------------
// Flutter Renderer Widgets
// ---------------------------------------------------------------------------

/// Loads a Markdown asset from `assets/content/` (synchronously if preloaded
/// via [ContentLoader.preloadAll]) and renders it using [SimpleMarkdown].
class MarkdownAssetView extends StatelessWidget {
  const MarkdownAssetView({
    super.key,
    required this.assetPath,
    this.widgetBuilders = const {},
    this.padding = const EdgeInsets.all(10.0),
  });

  final String assetPath;
  final Map<String, WidgetBuilder> widgetBuilders;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cached = ContentLoader.getCached(assetPath);
    if (cached != null) {
      return Padding(
        padding: padding,
        child: SimpleMarkdown(
          data: cached,
          widgetBuilders: widgetBuilders,
        ),
      );
    }

    return FutureBuilder<String>(
      future: ContentLoader.load(assetPath),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: padding,
          child: SimpleMarkdown(
            data: snapshot.data!,
            widgetBuilders: widgetBuilders,
          ),
        );
      },
    );
  }
}

/// Renders a Markdown string using the app's native Flutter [Theme] styles.
class SimpleMarkdown extends StatefulWidget {
  const SimpleMarkdown({
    super.key,
    required this.data,
    this.widgetBuilders = const {},
    this.onTapLink,
  });

  final String data;
  final Map<String, WidgetBuilder> widgetBuilders;
  final Future<void> Function(Uri url)? onTapLink;

  @override
  State<SimpleMarkdown> createState() => _SimpleMarkdownState();
}

class _SimpleMarkdownState extends State<SimpleMarkdown> {
  late List<MarkdownBlock> _blocks;
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void initState() {
    super.initState();
    _blocks = SimpleMarkdownParser.parseBlocks(widget.data);
  }

  @override
  void didUpdateWidget(covariant SimpleMarkdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _blocks = SimpleMarkdownParser.parseBlocks(widget.data);
    }
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  Future<void> _handleLinkTap(String rawUrl) async {
    final uri = Uri.parse(rawUrl);
    if (widget.onTapLink != null) {
      await widget.onTapLink!(uri);
      return;
    }
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $uri');
    }
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: _buildBlockWidgets(context, _blocks, isInColumn: false),
    );
  }

  List<Widget> _buildBlockWidgets(
    BuildContext context,
    List<MarkdownBlock> blocks, {
    required bool isInColumn,
  }) {
    final widgets = <Widget>[];
    final textTheme = Theme.of(context).textTheme;
    bool seenH1 = false;

    for (int i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      final nextBlock = i + 1 < blocks.length ? blocks[i + 1] : null;

      switch (block) {
        case HeadingBlock():
          if (block.level == 1) {
            final topPadding = !seenH1 ? 15.0 : 50.0;
            seenH1 = true;
            widgets.add(
              Padding(
                padding: EdgeInsets.only(top: topPadding, bottom: 20.0),
                child: Text(
                  block.text,
                  style: textTheme.headlineLarge?.copyWith(color: Colors.black),
                ),
              ),
            );
          } else if (block.level == 2) {
            final headingWidget = Text(
              block.text,
              style: textTheme.headlineMedium?.copyWith(color: Colors.black),
            );
            widgets.add(
              Padding(
                padding: isInColumn
                    ? const EdgeInsets.all(8.0)
                    : const EdgeInsets.only(top: 24.0, bottom: 12.0),
                child: headingWidget,
              ),
            );
          } else {
            widgets.add(
              Padding(
                padding: isInColumn
                    ? const EdgeInsets.all(8.0)
                    : const EdgeInsets.only(top: 16.0, bottom: 8.0),
                child: Text(
                  block.text,
                  style: textTheme.headlineSmall?.copyWith(color: Colors.black),
                ),
              ),
            );
          }

        case ParagraphBlock():
          final baseStyle = textTheme.bodyMedium;
          final paragraphWidget = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in block.lines)
                RichText(
                  text: TextSpan(
                    style: baseStyle,
                    children: _buildInlineSpans(
                      SimpleMarkdownParser.parseInline(line),
                      baseStyle,
                    ),
                  ),
                ),
            ],
          );

          if (isInColumn) {
            widgets.add(
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: paragraphWidget,
              ),
            );
          } else {
            widgets.add(paragraphWidget);
            if (nextBlock is ParagraphBlock ||
                nextBlock is BulletListBlock ||
                nextBlock is WidgetPlaceholderBlock) {
              widgets.add(const SizedBox(height: 20));
            }
          }

        case BulletListBlock():
          final baseStyle = textTheme.bodyMedium;
          widgets.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in block.items)
                  Padding(
                    padding: const EdgeInsets.only(left: 8.0, bottom: 6.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('• ', style: baseStyle),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              style: baseStyle,
                              children: _buildInlineSpans(
                                SimpleMarkdownParser.parseInline(item),
                                baseStyle,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
          if (!isInColumn &&
              (nextBlock is ParagraphBlock ||
                  nextBlock is BulletListBlock ||
                  nextBlock is WidgetPlaceholderBlock)) {
            widgets.add(const SizedBox(height: 14));
          }

        case SpacerBlock():
          widgets.add(SizedBox(height: block.height));

        case ColumnsBlock():
          widgets.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final columnBlocks in block.columns)
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: _buildBlockWidgets(
                        context,
                        columnBlocks,
                        isInColumn: true,
                      ),
                    ),
                  ),
              ],
            ),
          );

        case WidgetPlaceholderBlock():
          final builder = widget.widgetBuilders[block.name];
          if (builder != null) {
            widgets.add(builder(context));
          }

        case PaperBlock():
          final baseStyle = textTheme.bodyMedium;
          final titleStyle = baseStyle?.copyWith(
                fontWeight: FontWeight.w600,
                decoration:
                    block.url != null ? TextDecoration.underline : null,
              ) ??
              TextStyle(
                fontWeight: FontWeight.w600,
                decoration:
                    block.url != null ? TextDecoration.underline : null,
              );

          TapGestureRecognizer? titleRecognizer;
          if (block.url != null) {
            titleRecognizer = TapGestureRecognizer()
              ..onTap = () => _handleLinkTap(block.url!);
            _recognizers.add(titleRecognizer);
          }

          final authorsStyle = baseStyle?.copyWith(
                fontSize: (baseStyle.fontSize ?? 16) - 1.5,
                color: const Color(0xFF4A4A4A),
              ) ??
              const TextStyle(fontSize: 14.5, color: Color(0xFF4A4A4A));

          widgets.add(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RichText(
                  text: TextSpan(
                    text: block.title,
                    style: titleStyle,
                    recognizer: titleRecognizer,
                  ),
                ),
                if (block.authors != null) ...[
                  const SizedBox(height: 4),
                  RichText(
                    text: TextSpan(
                      style: authorsStyle,
                      children: _buildInlineSpans(
                        SimpleMarkdownParser.parseInline(block.authors!),
                        authorsStyle,
                        boldColor: Colors.black,
                      ),
                    ),
                  ),
                ],
                if (block.venue != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.blueGrey.withAlpha(24),
                      border: Border.all(
                        color: Colors.blueGrey.withAlpha(80),
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      block.venue!,
                      style: baseStyle?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.blueGrey.shade800,
                          ) ??
                          TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.blueGrey.shade800,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          );

          if (!isInColumn &&
              (nextBlock is PaperBlock ||
                  nextBlock is ParagraphBlock ||
                  nextBlock is BulletListBlock ||
                  nextBlock is WidgetPlaceholderBlock)) {
            widgets.add(const SizedBox(height: 22));
          }
      }
    }

    return widgets;
  }

  List<InlineSpan> _buildInlineSpans(
    List<InlineToken> tokens,
    TextStyle? baseStyle, {
    Color? boldColor,
  }) {
    final spans = <InlineSpan>[];

    for (final token in tokens) {
      switch (token) {
        case PlainTextToken():
          spans.add(TextSpan(text: token.text));

        case LinkToken():
          final recognizer = TapGestureRecognizer()
            ..onTap = () => _handleLinkTap(token.url);
          _recognizers.add(recognizer);
          spans.add(
            TextSpan(
              text: token.label,
              style: baseStyle?.copyWith(decoration: TextDecoration.underline) ??
                  const TextStyle(decoration: TextDecoration.underline),
              recognizer: recognizer,
            ),
          );

        case BoldToken():
          final boldStyle = baseStyle?.copyWith(
                fontWeight: FontWeight.bold,
                color: boldColor ?? baseStyle.color,
              ) ??
              TextStyle(fontWeight: FontWeight.bold, color: boldColor);
          spans.add(
            TextSpan(
              style: boldStyle,
              children: _buildInlineSpans(
                token.children,
                boldStyle,
                boldColor: boldColor,
              ),
            ),
          );

        case ItalicToken():
          final italicStyle =
              baseStyle?.copyWith(fontStyle: FontStyle.italic) ??
                  const TextStyle(fontStyle: FontStyle.italic);
          spans.add(
            TextSpan(
              style: italicStyle,
              children: _buildInlineSpans(
                token.children,
                italicStyle,
                boldColor: boldColor,
              ),
            ),
          );

        case CodeToken():
          spans.add(
            TextSpan(
              text: token.text,
              style: baseStyle?.copyWith(fontFamily: 'monospace') ??
                  const TextStyle(fontFamily: 'monospace'),
            ),
          );
      }
    }

    return spans;
  }
}
