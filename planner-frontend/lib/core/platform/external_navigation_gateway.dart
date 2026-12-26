import 'package:url_launcher/url_launcher.dart';

abstract interface class ExternalNavigationGateway {
  Future<bool> openExternalUrl(Uri url, {bool sameTab = false});
}

final class UrlLauncherNavigationGateway implements ExternalNavigationGateway {
  const UrlLauncherNavigationGateway();

  @override
  Future<bool> openExternalUrl(Uri url, {bool sameTab = false}) async {
    if (!{'https', 'http', 'mailto'}.contains(url.scheme.toLowerCase())) {
      return false;
    }
    return launchUrl(
      url,
      webOnlyWindowName: sameTab ? '_self' : '_blank',
      mode: LaunchMode.platformDefault,
    );
  }
}
