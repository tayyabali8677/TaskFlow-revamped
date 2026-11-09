// MSIX identity and manifest lint (P9-T10).
//
//   dart tool/check_msix_identity.dart [--pubspec FILE] [--publisher SUBJECT]
//                                      [--manifest AppxManifest.xml]
//
// Checks the `msix_config:` block of the app pubspec:
//   * identity_name is a valid package identity name
//   * publisher is a distinguished name (CN=...)
//   * msix_version is x.y.z.0 and equals the pubspec `version:` x.y.z
//   * capabilities are within the approved list (no internetClient)
// --publisher: the signing certificate subject (the MSIX_PUBLISHER secret).
//   Windows refuses to install a package whose Publisher differs from the
//   signer's subject, so any difference fails here instead of on a user's PC.
// --manifest: the generated AppxManifest.xml; its <Identity> must agree with
//   the pubspec (and with --publisher when given).
import 'dart:io';

/// Capabilities the app may declare. `runFullTrust` is added by the msix tool.
const approvedCapabilities = {
  'runFullTrust',
  'privateNetworkClientServer',
  'microphone',
};

/// The flat `key: value` pairs of the `msix_config:` block (one nesting level
/// is skipped: only two-space-indented scalars are returned).
Map<String, String> readMsixConfig(String pubspec) {
  final out = <String, String>{};
  var inside = false;
  for (final line in pubspec.split('\n')) {
    if (line.startsWith('msix_config:')) {
      inside = true;
      continue;
    }
    if (!inside) continue;
    if (line.trim().isEmpty || line.trim().startsWith('#')) continue;
    if (!line.startsWith(' ')) break;
    final m = RegExp(r'^  ([a-z_]+):[ \t]*(.*?)[ \t]*$').firstMatch(line);
    if (m != null && m[2]!.isNotEmpty) {
      out[m[1]!] = m[2]!.replaceAll(RegExp(r'^["\x27]|["\x27]$'), '');
    }
  }
  return out;
}

String? _attr(String xml, String element, String name) {
  final tag = RegExp('<$element\\b[^>]*>', dotAll: true).firstMatch(xml)?[0];
  if (tag == null) return null;
  return RegExp('\\b$name\\s*=\\s*"([^"]*)"').firstMatch(tag)?[1];
}

/// Problems with the pubspec's MSIX identity; empty when fine.
List<String> lintMsixConfig(String pubspec, {String? certificateSubject}) {
  final problems = <String>[];
  final cfg = readMsixConfig(pubspec);
  final name = cfg['identity_name'];
  if (name == null ||
      !RegExp(r'^[A-Za-z0-9][A-Za-z0-9.\-]{2,49}$').hasMatch(name) ||
      name.endsWith('.')) {
    problems.add('identity_name "$name" is not a valid package identity name');
  }
  final publisher = cfg['publisher'];
  if (publisher == null || !RegExp(r'^[A-Z]+=.+').hasMatch(publisher)) {
    problems.add('publisher "$publisher" is not a distinguished name (CN=...)');
  }
  if (cfg['publisher_display_name'] == null) {
    problems.add('publisher_display_name is missing');
  }
  final msix = cfg['msix_version'];
  final app = RegExp(
    r'^version:[ \t]*(\d+\.\d+\.\d+)',
    multiLine: true,
  ).firstMatch(pubspec)?[1];
  if (msix == null || !RegExp(r'^\d+\.\d+\.\d+\.0$').hasMatch(msix)) {
    problems.add(
      'msix_version "$msix" must be x.y.z.0 (the 4th part is reserved)',
    );
  } else if (app == null || msix != '$app.0') {
    problems.add('msix_version $msix does not match pubspec version $app');
  }
  for (final c in (cfg['capabilities'] ?? '').split(',')) {
    final cap = c.trim();
    if (cap.isNotEmpty && !approvedCapabilities.contains(cap)) {
      problems.add(
        'capability "$cap" is not approved '
        '(${approvedCapabilities.join(', ')})',
      );
    }
  }
  if (certificateSubject != null &&
      publisher != null &&
      !sameSubject(publisher, certificateSubject)) {
    problems.add(
      'publisher "$publisher" differs from the signing certificate '
      'subject "$certificateSubject"; Windows would refuse to install it',
    );
  }
  return problems;
}

/// Subjects compared as distinguished names: whitespace around separators and
/// attribute-name case do not matter, the values do.
bool sameSubject(String a, String b) => _norm(a) == _norm(b);

String _norm(String dn) => dn
    .split(RegExp(r',(?=(?:[^"]*"[^"]*")*[^"]*$)'))
    .map((part) {
      final i = part.indexOf('=');
      if (i < 0) return part.trim();
      return '${part.substring(0, i).trim().toUpperCase()}=${part.substring(i + 1).trim()}';
    })
    .join(',');

/// Problems in a generated AppxManifest.xml versus the pubspec identity.
List<String> lintManifest(
  String manifestXml,
  String pubspec, {
  String? certificateSubject,
}) {
  final cfg = readMsixConfig(pubspec);
  final problems = <String>[];
  final name = _attr(manifestXml, 'Identity', 'Name');
  final publisher = _attr(manifestXml, 'Identity', 'Publisher');
  final version = _attr(manifestXml, 'Identity', 'Version');
  if (name == null) {
    return ['manifest has no <Identity>'];
  }
  if (name != cfg['identity_name']) {
    problems.add(
      'manifest Identity Name "$name" != identity_name "${cfg['identity_name']}"',
    );
  }
  final expected = certificateSubject ?? cfg['publisher'];
  if (publisher == null ||
      expected == null ||
      !sameSubject(publisher, expected)) {
    problems.add('manifest Identity Publisher "$publisher" != "$expected"');
  }
  if (version != cfg['msix_version']) {
    problems.add(
      'manifest Identity Version "$version" != msix_version "${cfg['msix_version']}"',
    );
  }
  return problems;
}

void main(List<String> args) {
  String? opt(String name) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : null;
  }

  final pubspecPath = opt('--pubspec') ?? 'apps/taskflow/pubspec.yaml';
  final subject = opt('--publisher');
  final manifestPath = opt('--manifest');
  if (!File(pubspecPath).existsSync()) {
    stderr.writeln('check_msix_identity: $pubspecPath not found');
    exitCode = 2;
    return;
  }
  final pubspec = File(pubspecPath).readAsStringSync();
  final problems = lintMsixConfig(pubspec, certificateSubject: subject);
  if (manifestPath != null) {
    if (!File(manifestPath).existsSync()) {
      stderr.writeln('check_msix_identity: $manifestPath not found');
      exitCode = 2;
      return;
    }
    problems.addAll(
      lintManifest(
        File(manifestPath).readAsStringSync(),
        pubspec,
        certificateSubject: subject,
      ),
    );
  }
  if (problems.isNotEmpty) {
    problems.map((p) => 'check_msix_identity: $p').forEach(stderr.writeln);
    exitCode = 1;
    return;
  }
  stdout.writeln('check_msix_identity: ok');
}
