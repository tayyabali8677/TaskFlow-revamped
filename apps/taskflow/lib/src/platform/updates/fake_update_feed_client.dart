/// An [UpdateFeedClient] driven by the test: it never touches the network
/// and answers with whatever the test set.
library;

import 'update_feed_client.dart';

final class FakeUpdateFeedClient implements UpdateFeedClient {
  FakeUpdateFeedClient(
      {this.status = 200, this.body = '', this.offline = false});

  int status;
  String body;

  /// When true, [fetch] throws [UpdateUnreachable].
  bool offline;

  /// Every address asked for, oldest first.
  final List<Uri> requests = [];

  @override
  Future<UpdateFetch> fetch(Uri url) async {
    requests.add(url);
    if (offline) throw const UpdateUnreachable();
    return UpdateFetch(status, body);
  }
}
