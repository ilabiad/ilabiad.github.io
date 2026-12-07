import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart' show rootBundle;

/// Preloads and caches Markdown content files from `assets/content/` so
/// pages render synchronously on first frame with no loading flicker.
class ContentLoader {
  ContentLoader._();

  static const String homePath = 'assets/content/home.md';
  static const String researchPath = 'assets/content/research.md';
  static const String projectsPath = 'assets/content/projects.md';

  static final Map<String, String> _cache = {};

  /// Preloads all page Markdown files. Call once in `main()` before `runApp()`.
  static Future<void> preloadAll() async {
    await Future.wait([
      load(homePath),
      load(researchPath),
      load(projectsPath),
    ]);
  }

  /// Returns cached content synchronously if already loaded, otherwise `null`.
  static String? getCached(String assetPath) => _cache[assetPath];

  /// Loads a Markdown asset and stores it in the in-memory cache.
  static Future<String> load(String assetPath) async {
    final cached = _cache[assetPath];
    if (cached != null) return cached;
    final content = await rootBundle.loadString(assetPath, cache: !kDebugMode);
    _cache[assetPath] = content;
    return content;
  }

  /// Clears cached entries (useful in tests or manual reloads).
  static void clearCache() => _cache.clear();
}
