import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../../tool/check_msix_identity.dart' as msix;
import '../../../../tool/make_appinstaller.dart' as appinstaller;

String _pubspec({
  String name = 'TayyabAli.TaskFlow',
  String publisher = 'CN=TaskFlowDev',
  String msixVersion = '1.2.3.0',
  String capabilities = 'privateNetworkClientServer',
}) =>
    '''
name: taskflow
version: 1.2.3+10203
dependencies:
  flutter:
    sdk: flutter
msix_config:
  display_name: TaskFlow
  publisher_display_name: TaskFlow Dev
  identity_name: $name
  publisher: $publisher
  msix_version: $msixVersion
  capabilities: $capabilities
  toast_activator:
    clsid: b3d1c7a4-6f0e-4c52-9a1b-7e5d2f8a4c10
''';

String _appx({
  String name = 'TayyabAli.TaskFlow',
  String publisher = 'CN=TaskFlowDev',
  String version = '1.2.3.0',
}) =>
    '<Package><Identity Name="$name" Publisher="$publisher" '
    'Version="$version" ProcessorArchitecture="x64" /></Package>';

void main() {
  group('pubspec identity', () {
    test('the checked-in pubspec is valid', () {
      final text = File('pubspec.yaml').readAsStringSync();
      expect(msix.lintMsixConfig(text), isEmpty);
    });

    test('a good config is clean, with and without a matching subject', () {
      expect(msix.lintMsixConfig(_pubspec()), isEmpty);
      expect(
        msix.lintMsixConfig(_pubspec(), certificateSubject: 'cn=TaskFlowDev'),
        isEmpty,
      );
    });

    test('FAILING FIXTURE: publisher differs from the certificate subject', () {
      final problems = msix.lintMsixConfig(
        _pubspec(),
        certificateSubject: 'CN=Someone Else, O=Org',
      );
      expect(problems.single, contains('differs from the signing certificate'));
    });

    test('FAILING FIXTURE: bad identity, publisher, version, capability', () {
      final problems = msix.lintMsixConfig(_pubspec(
        name: 'x',
        publisher: 'TaskFlowDev',
        msixVersion: '1.2.3.4',
        capabilities: 'internetClient',
      ));
      expect(problems, hasLength(4));
    });

    test('FAILING FIXTURE: msix_version disagrees with the app version', () {
      final problems = msix.lintMsixConfig(_pubspec(msixVersion: '1.2.4.0'));
      expect(problems.single, contains('does not match'));
    });

    test('multiple capabilities are each checked', () {
      expect(
        msix.lintMsixConfig(
            _pubspec(capabilities: 'privateNetworkClientServer, microphone')),
        isEmpty,
      );
    });

    test('subjects compare as distinguished names', () {
      expect(msix.sameSubject('CN=A, O=B', 'cn=A,O=B'), isTrue);
      expect(msix.sameSubject('CN=A', 'CN=a'), isFalse);
    });
  });

  group('generated manifest', () {
    test('matching manifest is clean', () {
      expect(msix.lintManifest(_appx(), _pubspec()), isEmpty);
    });

    test('FAILING FIXTURE: manifest identity drifted from the config', () {
      final problems = msix.lintManifest(
        _appx(name: 'Other.App', publisher: 'CN=Mallory', version: '1.2.2.0'),
        _pubspec(),
      );
      expect(problems, hasLength(3));
    });

    test('publisher is compared to the certificate subject when given', () {
      expect(
        msix.lintManifest(_appx(publisher: 'CN=Real'), _pubspec(),
            certificateSubject: 'CN=Real'),
        isEmpty,
      );
      expect(
        msix.lintManifest(_appx(), _pubspec(), certificateSubject: 'CN=Real'),
        hasLength(1),
      );
    });

    test('no Identity element at all', () {
      expect(msix.lintManifest('<Package/>', _pubspec()), isNotEmpty);
    });
  });

  group('appinstaller', () {
    String build({String version = '1.2.3.0', String? uri}) =>
        appinstaller.buildAppInstaller(
          name: 'TayyabAli.TaskFlow',
          publisher: 'CN=Task & Flow',
          version: version,
          msixUri: uri ?? 'https://example.org/dl/TaskFlow-1.2.3.0.msix',
          selfUri: 'https://example.org/dl/TaskFlow.appinstaller',
        );

    test('has UpdateSettings, identity and escaped attributes', () {
      final xml = build();
      expect(xml, contains('<UpdateSettings>'));
      expect(xml, contains('<OnLaunch HoursBetweenUpdateChecks="12"'));
      expect(xml, contains('Name="TayyabAli.TaskFlow"'));
      expect(xml, contains('Publisher="CN=Task &amp; Flow"'));
      expect(xml, contains('Version="1.2.3.0"'));
    });

    test('rejects a three-part version and a non-https URI', () {
      expect(() => build(version: '1.2.3'), throwsArgumentError);
      expect(
          () => build(uri: 'http://example.org/x.msix'), throwsArgumentError);
    });
  });
}
