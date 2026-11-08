/// Opens a web address in the system browser (reading list, S-57).
///
/// Behind a provider so tests inject a recorder and the platform plugin stays
/// out of widgets. The default is `url_launcher`, which both targets support.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

abstract class UrlOpener {
  /// Opens [url]; false when nothing could open it.
  Future<bool> open(Uri url);
}

final class SystemUrlOpener implements UrlOpener {
  const SystemUrlOpener();

  @override
  Future<bool> open(Uri url) async {
    try {
      return await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

final urlOpenerProvider = Provider<UrlOpener>((ref) => const SystemUrlOpener());
