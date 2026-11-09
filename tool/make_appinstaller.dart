// Writes the .appinstaller file that gives the MSIX its update path (P9-T10).
//
//   dart tool/make_appinstaller.dart --name ID --publisher DN --version X.Y.Z.0
//        --msix-uri URL --self-uri URL [--arch x64] [--hours 12] > TaskFlow.appinstaller
//
// The two URIs must be the final public URLs (D-18: where releases are hosted;
// GitHub Releases by default, an owner-supplied mirror if China needs one).
// Windows re-reads self-uri on launch and installs a newer MainPackage.
import 'dart:io';

String _esc(String s) => s
    .replaceAll('&', '&amp;')
    .replaceAll('"', '&quot;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;');

/// The App Installer document. The file's own Version only has to increase;
/// it is the package version, so every release bumps it.
String buildAppInstaller({
  required String name,
  required String publisher,
  required String version,
  required String msixUri,
  required String selfUri,
  String arch = 'x64',
  int hoursBetweenChecks = 12,
}) {
  if (!RegExp(r'^\d+\.\d+\.\d+\.\d+$').hasMatch(version)) {
    throw ArgumentError('version must have 4 parts: $version');
  }
  for (final u in [msixUri, selfUri]) {
    if (!u.startsWith('https://')) {
      throw ArgumentError('App Installer URIs must be https: $u');
    }
  }
  return '''<?xml version="1.0" encoding="utf-8"?>
<AppInstaller xmlns="http://schemas.microsoft.com/appx/appinstaller/2017/2"
              Version="$version"
              Uri="${_esc(selfUri)}">
  <MainPackage Name="${_esc(name)}"
               Publisher="${_esc(publisher)}"
               Version="$version"
               ProcessorArchitecture="$arch"
               Uri="${_esc(msixUri)}" />
  <UpdateSettings>
    <OnLaunch HoursBetweenUpdateChecks="$hoursBetweenChecks" ShowPrompt="false" UpdateBlocksActivation="false" />
  </UpdateSettings>
</AppInstaller>
''';
}

void main(List<String> args) {
  String need(String name) {
    final i = args.indexOf(name);
    if (i < 0 || i + 1 >= args.length) {
      stderr.writeln('make_appinstaller: missing $name');
      exit(2);
    }
    return args[i + 1];
  }

  String opt(String name, String fallback) {
    final i = args.indexOf(name);
    return i >= 0 && i + 1 < args.length ? args[i + 1] : fallback;
  }

  try {
    stdout.write(
      buildAppInstaller(
        name: need('--name'),
        publisher: need('--publisher'),
        version: need('--version'),
        msixUri: need('--msix-uri'),
        selfUri: need('--self-uri'),
        arch: opt('--arch', 'x64'),
        hoursBetweenChecks: int.parse(opt('--hours', '12')),
      ),
    );
  } on ArgumentError catch (e) {
    stderr.writeln('make_appinstaller: ${e.message}');
    exitCode = 1;
  }
}
