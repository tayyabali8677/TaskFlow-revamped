/// The files shown by the Tasks workspace in files mode (S-07 Files).
///
/// **There is no task attachment storage yet.** The data layer has a content
/// addressed file index (used by receipts) but no table that links a file to a
/// task, and P7 may not change the schema again. The mode is therefore built
/// over an injectable list: [taskFilesProvider] answers an empty list until a
/// later phase supplies attachments, and the screen says so honestly instead
/// of showing an unexplained blank. Tests inject files to prove the mode.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What kind of file, for the type filter and the icon.
enum TaskFileKind { image, document, audio, video, other }

/// A file attached to a task.
final class TaskFile {
  const TaskFile({
    required this.id,
    required this.taskId,
    required this.taskTitle,
    required this.name,
    required this.sizeBytes,
    this.mimeType,
    this.pending = false,
  });

  final String id;
  final String taskId;
  final String taskTitle;
  final String name;
  final int sizeBytes;
  final String? mimeType;

  /// The row is here but the bytes have not arrived on this device yet (04
  /// section 8).
  final bool pending;

  TaskFileKind get kind => taskFileKindOf(name, mimeType);
}

/// The kind of a file from its mime type, else its extension.
TaskFileKind taskFileKindOf(String name, String? mime) {
  final m = (mime ?? '').toLowerCase();
  if (m.startsWith('image/')) return TaskFileKind.image;
  if (m.startsWith('audio/')) return TaskFileKind.audio;
  if (m.startsWith('video/')) return TaskFileKind.video;
  if (m.startsWith('text/') ||
      m == 'application/pdf' ||
      m.contains('word') ||
      m.contains('sheet') ||
      m.contains('presentation')) {
    return TaskFileKind.document;
  }
  final dot = name.lastIndexOf('.');
  final ext = dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
  const images = {'png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp', 'heic', 'svg'};
  const docs = {
    'pdf', 'txt', 'md', 'doc', 'docx', 'xls', 'xlsx', 'ppt', 'pptx', 'csv', //
    'rtf', 'odt',
  };
  const audio = {'mp3', 'wav', 'm4a', 'ogg', 'flac', 'aac'};
  const video = {'mp4', 'mov', 'mkv', 'avi', 'webm'};
  if (images.contains(ext)) return TaskFileKind.image;
  if (docs.contains(ext)) return TaskFileKind.document;
  if (audio.contains(ext)) return TaskFileKind.audio;
  if (video.contains(ext)) return TaskFileKind.video;
  return TaskFileKind.other;
}

/// The files of every task, newest first. Override to supply attachments.
final taskFilesProvider = StreamProvider.autoDispose<List<TaskFile>>(
  (ref) => Stream.value(const <TaskFile>[]),
);
