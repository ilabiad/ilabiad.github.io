import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:github_website/markdown/simple_markdown.dart';

void main() {
  group('SimpleMarkdownParser', () {
    test('parses headings, paragraphs, spacers, columns, bullets, and widgets', () {
      const sample = '''
# Title

First line with [a link](https://example.com) and **bold** and *italic* and `code`.
Second line in same paragraph.

- First bullet
- Second bullet with [link](https://flutter.dev)

:::spacer 40

:::columns
## Left
Item A
|||
## Right
Item B
:::

{{tumbleweed}}

:::paper
title: Sample Paper
url: https://arxiv.org/abs/2601.00001
authors: **Ismail Labiad**, Co Author
venue: ICLR 2026
:::
''';

      final blocks = SimpleMarkdownParser.parseBlocks(sample);
      expect(blocks.length, 7);
      expect(blocks[0], isA<HeadingBlock>());
      expect((blocks[0] as HeadingBlock).level, 1);
      expect((blocks[0] as HeadingBlock).text, 'Title');

      expect(blocks[1], isA<ParagraphBlock>());
      final lines = (blocks[1] as ParagraphBlock).lines;
      expect(lines.length, 2);

      final inline = SimpleMarkdownParser.parseInline(lines.first);
      expect(inline.whereType<LinkToken>().single.url, 'https://example.com');
      expect(inline.whereType<BoldToken>().length, 1);
      expect(inline.whereType<ItalicToken>().length, 1);
      expect(inline.whereType<CodeToken>().single.text, 'code');

      expect(blocks[2], isA<BulletListBlock>());
      expect((blocks[2] as BulletListBlock).items.length, 2);

      expect(blocks[3], isA<SpacerBlock>());
      expect((blocks[3] as SpacerBlock).height, 40.0);

      expect(blocks[4], isA<ColumnsBlock>());
      expect((blocks[4] as ColumnsBlock).columns.length, 2);

      expect(blocks[5], isA<WidgetPlaceholderBlock>());
      expect((blocks[5] as WidgetPlaceholderBlock).name, 'tumbleweed');

      expect(blocks[6], isA<PaperBlock>());
      final paper = blocks[6] as PaperBlock;
      expect(paper.title, 'Sample Paper');
      expect(paper.url, 'https://arxiv.org/abs/2601.00001');
      expect(paper.venue, 'ICLR 2026');
    });

    test('all assets/content/*.md files parse cleanly with valid https URLs', () {
      final files = [
        'assets/content/home.md',
        'assets/content/research.md',
        'assets/content/projects.md',
      ];

      int totalLinks = 0;

      void checkBlocks(List<MarkdownBlock> blocks) {
        for (final block in blocks) {
          if (block is ParagraphBlock) {
            for (final line in block.lines) {
              for (final token in SimpleMarkdownParser.parseInline(line)) {
                if (token is LinkToken) {
                  totalLinks++;
                  final uri = Uri.tryParse(token.url);
                  expect(uri, isNotNull, reason: 'Invalid URL: ${token.url}');
                  expect(uri!.hasScheme && uri.scheme.startsWith('http'), isTrue,
                      reason: 'Expected http(s) URL: ${token.url}');
                }
              }
            }
          } else if (block is PaperBlock && block.url != null) {
            totalLinks++;
            final uri = Uri.tryParse(block.url!);
            expect(uri, isNotNull, reason: 'Invalid URL: ${block.url}');
            expect(uri!.hasScheme && uri.scheme.startsWith('http'), isTrue,
                reason: 'Expected http(s) URL: ${block.url}');
          } else if (block is ColumnsBlock) {
            for (final col in block.columns) {
              checkBlocks(col);
            }
          }
        }
      }

      for (final path in files) {
        final content = File(path).readAsStringSync();
        final blocks = SimpleMarkdownParser.parseBlocks(content);
        expect(blocks, isNotEmpty, reason: '$path should not be empty');
        checkBlocks(blocks);
      }

      expect(totalLinks, greaterThanOrEqualTo(20));
    });
  });
}
