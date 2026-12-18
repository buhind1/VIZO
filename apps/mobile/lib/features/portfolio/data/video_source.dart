/// A player for a clip just picked from the device: a file path on phones and
/// a blob address on the web.
library;

export 'video_source_web.dart' if (dart.library.io) 'video_source_io.dart';
