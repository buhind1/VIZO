import 'package:video_player/video_player.dart';

VideoPlayerController pickedVideoController(String path) =>
    VideoPlayerController.networkUrl(Uri.parse(path));
