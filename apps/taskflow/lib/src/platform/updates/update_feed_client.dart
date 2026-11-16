/// The one internet call of the update check (S-96, P15-T09), behind an
/// interface so tests never touch the network.
///
/// The network policy of this app (`tool/android_permissions_allowed.txt`:
/// INTERNET is for local-network sync and the update check only) allows
/// exactly this: an HTTPS GET of a small public file, made when the person
/// presses "Check for updates" or, if they turned it on, once a week. The
/// request carries no account, device id, cookie or analytics; the user
/// agent is the plain product name. Redirects are followed (GitHub serves
/// release files from a second host), the answer is capped at 64 KiB and the
/// whole call at 15 seconds.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// What the server said.
final class UpdateFetch {
  const UpdateFetch(this.status, this.body);
  final int status;
  final String body;
}

/// The server could not be reached.
final class UpdateUnreachable implements Exception {
  const UpdateUnreachable();
}

abstract interface class UpdateFeedClient {
  /// GETs [url]. Throws [UpdateUnreachable] when there is no answer.
  Future<UpdateFetch> fetch(Uri url);
}

/// The client a build without network use answers with: never reachable.
/// The default in tests; `main` installs [IoUpdateFeedClient].
final class NoNetworkUpdateFeedClient implements UpdateFeedClient {
  const NoNetworkUpdateFeedClient();

  @override
  Future<UpdateFetch> fetch(Uri url) async => throw const UpdateUnreachable();
}

/// `dart:io` HTTPS client.
final class IoUpdateFeedClient implements UpdateFeedClient {
  const IoUpdateFeedClient({
    this.timeout = const Duration(seconds: 15),
    this.maxBytes = 64 * 1024,
  });

  final Duration timeout;
  final int maxBytes;

  @override
  Future<UpdateFetch> fetch(Uri url) async {
    if (url.scheme != 'https') throw ArgumentError.value(url, 'url');
    final client = HttpClient()
      ..connectionTimeout = timeout
      ..userAgent = 'TaskFlow'; // l10n-ignore: an HTTP header, not UI text
    try {
      return await _get(client, url).timeout(timeout);
    } on SocketException {
      throw const UpdateUnreachable();
    } on HandshakeException {
      throw const UpdateUnreachable();
    } on HttpException {
      throw const UpdateUnreachable();
    } on TimeoutException {
      throw const UpdateUnreachable();
    } finally {
      client.close(force: true);
    }
  }

  Future<UpdateFetch> _get(HttpClient client, Uri url) async {
    final request = await client.getUrl(url);
    request.followRedirects = true;
    request.maxRedirects = 5;
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close();
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > maxBytes) {
        return UpdateFetch(response.statusCode, '');
      }
    }
    return UpdateFetch(
      response.statusCode,
      utf8.decode(bytes, allowMalformed: true),
    );
  }
}
