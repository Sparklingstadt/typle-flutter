import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

const guideUrl = 'https://typle-r-six.vercel.app/guide';
const aboutUrl = 'https://typle-r-six.vercel.app/about';
const githubUrl = 'https://github.com/Sparklingstadt/typle-r';

/// 外部のページを既定のブラウザーで開く。テストで差し替える。
final linkOpenerProvider = Provider<Future<void> Function(Uri)>(
  (ref) =>
      (uri) => launchUrl(uri, mode: LaunchMode.externalApplication),
);
