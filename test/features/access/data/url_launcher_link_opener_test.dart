import 'package:conecta/features/access/data/url_launcher_link_opener.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  test('opens the link outside the app, in the browser', () async {
    final launched = <(Uri, LaunchMode)>[];
    final opener = UrlLauncherLinkOpener(
      launch: (uri, {mode = LaunchMode.platformDefault}) async {
        launched.add((uri, mode));

        return true;
      },
    );

    await opener.open(Uri.parse('https://github.com/philipepedrosa'));

    expect(launched, [
      (
        Uri.parse('https://github.com/philipepedrosa'),
        LaunchMode.externalApplication,
      ),
    ]);
  });
}
