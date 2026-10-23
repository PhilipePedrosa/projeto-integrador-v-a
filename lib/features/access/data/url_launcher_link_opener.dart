import 'package:conecta/features/access/domain/link_opener.dart';
import 'package:url_launcher/url_launcher.dart';

typedef Launch = Future<bool> Function(Uri uri, {LaunchMode mode});

class UrlLauncherLinkOpener implements LinkOpener {
  const UrlLauncherLinkOpener({this._launch = launchUrl});

  final Launch _launch;

  @override
  Future<void> open(Uri uri) async {
    await _launch(uri, mode: LaunchMode.externalApplication);
  }
}
