import 'package:material_ui/material_ui.dart';

import '../../markdown/content_loader.dart';
import '../../markdown/simple_markdown.dart';

class Research extends StatelessWidget {
  const Research({super.key});

  @override
  Widget build(BuildContext context) {
    return const MarkdownAssetView(
      assetPath: ContentLoader.researchPath,
    );
  }
}
