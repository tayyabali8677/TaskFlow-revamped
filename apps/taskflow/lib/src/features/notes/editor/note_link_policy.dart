/// Which links in a note may be opened (S-52).
///
/// A note body can come from another device or an old build, so a link in it
/// is untrusted text. Only web and mail addresses are opened, by the same
/// rule the reading list uses; `javascript:`, `file:`, `data:` and the like
/// are never handed to the system.
library;

import 'package:tf_data/tf_data.dart' show UrlCheck, UrlValidity;

/// The address to open for [raw], or null when it must not be opened.
Uri? openableNoteLink(String raw) {
  final fixed = UrlCheck.withScheme(raw.trim());
  if (fixed == null || UrlCheck.of(fixed) != UrlValidity.valid) return null;
  return Uri.tryParse(fixed);
}
