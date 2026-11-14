import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'platform_interface.dart';

class PlatformImpl implements PlatformAdapter {
  @override
  String? getEnvironmentVariable(String key) => Platform.environment[key];

  @override
  bool get isMobile => Platform.isAndroid || Platform.isIOS;

  @override
  bool get isDesktop =>
      Platform.isLinux || Platform.isMacOS || Platform.isWindows;

  @override
  bool get isWeb => false;

  @override
  http.Client createHttpClient({String? proxy, bool verify = true}) {
    final inner = HttpClient();
    if (proxy != null && proxy.trim().isNotEmpty) {
      inner.findProxy = (uri) {
        var p = proxy.trim();
        p = p.replaceFirst(RegExp('^https?://'), '');
        return 'PROXY $p';
      };
    }
    if (!verify) {
      inner.badCertificateCallback = (cert, host, port) => true;
    }
    return IOClient(inner);
  }
}

final platform = PlatformImpl();

