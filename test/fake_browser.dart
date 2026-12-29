import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// A stand-in for the phone's browser, which tests don't have.
class FakeBrowser extends UrlLauncherPlatform {
  /// Replaces the phone's browser until the test ends.
  FakeBrowser.install() {
    final before = UrlLauncherPlatform.instance;
    UrlLauncherPlatform.instance = this;
    addTearDown(() => UrlLauncherPlatform.instance = before);
  }

  /// The addresses of the pages the app opened.
  final opened = <String>[];

  /// Whether the phone has a browser at all.
  bool works = true;

  /// Whether the learner closes each page before it has loaded, which an iPhone
  /// reports as a page that didn't open.
  bool closesEarly = false;

  /// Whether the phone is offline. An iPhone then opens the page all the same,
  /// which says that it doesn't load, and tells the app too.
  bool offline = false;

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (!works) throw PlatformException(code: 'ACTIVITY_NOT_FOUND');
    opened.add(url);
    if (offline) throw PlatformException(code: 'Error');
    return !closesEarly;
  }
}
