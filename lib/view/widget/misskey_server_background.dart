import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../provider/dio_provider.dart';
import '../../provider/misskey_servers_provider.dart';
import '../../util/punycode.dart';
import '../../util/tempura_background_image.dart';
import 'image_widget.dart';

({String host, Uri serverUrl})? parseMisskeyServerInput(String input) {
  final trimmed = input.trim();
  final match = RegExp(
    '^(https?://)?([^/]*)',
    caseSensitive: false,
  ).firstMatch(trimmed);
  final host = toAscii(match?[2] ?? trimmed).toLowerCase();
  if (host.isEmpty) return null;
  final scheme = match?[1]?.toLowerCase() ?? 'https://';
  try {
    final serverUrl = Uri.parse('$scheme$host');
    if (serverUrl.host.isEmpty) return null;
    return (host: host, serverUrl: serverUrl);
  } catch (_) {
    return null;
  }
}

String? resolveServerImageUrl(String imageUrl, Uri serverUrl) {
  final uri = Uri.tryParse(imageUrl);
  if (uri == null) return null;
  return serverUrl.resolveUri(uri).toString();
}

class const MisskeyServerBackground({
  super.key,
  required final TextEditingController controller,
  required final Widget child,
}) extends HookConsumerWidget {
  String? getBackgroundImageUrl(JoinMisskeyInstanceInfo? server) {
    if (server == null) {
      return null;
    }
    if (tempuraBackgroundImageUrl(server.meta) case final url?) {
      return url;
    }
    if (server.background) {
      return 'https://instanceapp.misskey.page/instance-backgrounds/${server.url}.webp';
    }
    if (server.meta?['bannerUrl'] case final String url when url.isNotEmpty) {
      return url;
    }
    if (server.banner) {
      return 'https://instanceapp.misskey.page/instance-banners/${server.url}.webp';
    }
    if (server.meta?['iconUrl'] case final String url when url.isNotEmpty) {
      return url;
    }
    if (server.icon) {
      return 'https://instanceapp.misskey.page/instance-icons/${server.url}.webp';
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(misskeyServersProvider).value ?? [];
    final opacityController = useAnimationController(
      duration: const Duration(seconds: 1),
    );
    final backgroundImageUrl = useState<String?>(null);
    final updateSerial = useRef(0);

    Future<String?> fetchTempuraBackgroundImageUrl(Uri serverUrl) async {
      try {
        final response = await ref
            .read(dioProvider)
            .postUri<Map<String, dynamic>>(
              serverUrl.replace(pathSegments: ['api', 'meta']),
              data: const <String, dynamic>{},
            );
        if (tempuraBackgroundImageUrl(response.data) case final imageUrl?) {
          return resolveServerImageUrl(imageUrl, serverUrl);
        }
      } catch (_) {}
      return null;
    }

    useEffect(() {
      Timer? debounceTimer;
      var isDisposed = false;

      Future<void> applyNext(String? next, int serial) async {
        if (isDisposed) return;
        final prev = backgroundImageUrl.value;
        if (prev == next) return;
        if (prev == null) {
          backgroundImageUrl.value = next;
          if (next != null) {
            await opacityController.forward();
          }
        } else {
          await opacityController.reverse();
          if (isDisposed || serial != updateSerial.value) return;
          backgroundImageUrl.value = next;
          if (next != null) {
            await opacityController.forward();
          }
        }
      }

      void listener() {
        debounceTimer?.cancel();
        final parsed = parseMisskeyServerInput(controller.text);
        final immediateNext = parsed == null
            ? null
            : getBackgroundImageUrl(
                servers.firstWhereOrNull((server) => server.url == parsed.host),
              );
        final serial = ++updateSerial.value;
        unawaited(applyNext(immediateNext, serial));

        if (parsed == null) return;
        debounceTimer = Timer(const Duration(milliseconds: 500), () async {
          if (isDisposed || serial != updateSerial.value) return;
          final directNext = await fetchTempuraBackgroundImageUrl(
            parsed.serverUrl,
          );
          if (isDisposed ||
              serial != updateSerial.value ||
              directNext == null ||
              directNext == immediateNext) {
            return;
          }
          final directSerial = ++updateSerial.value;
          await applyNext(directNext, directSerial);
        });
      }

      listener();
      controller.addListener(listener);
      return () {
        isDisposed = true;
        debounceTimer?.cancel();
        controller.removeListener(listener);
      };
    }, [servers]);

    return Stack(
      alignment: Alignment.center,
      children: [
        if (backgroundImageUrl case ValueNotifier(:final value?))
          Positioned.fill(
            child: FadeTransition(
              opacity: opacityController,
              child: ImageWidget(url: value, fit: BoxFit.cover),
            ),
          ),
        child,
      ],
    );
  }
}
