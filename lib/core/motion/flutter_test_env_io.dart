import 'dart:io';

/// True while `flutter test` runs. Motion that waits on a timer (a page
/// settling, a flutter_animate start) skips the wait there, so a test that
/// ends on the frame that mounted it is not left with a pending timer.
bool get homiziUnderFlutterTest =>
    Platform.environment['FLUTTER_TEST'] == 'true';
