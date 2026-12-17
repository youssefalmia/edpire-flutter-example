import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'config.dart';
import 'token_service.dart';

/// The whole integration.
///
/// Mint a token on your server, hand it to a WebView running the Edpire player,
/// and listen for the result. Everything else in this repo is scaffolding.
class AssessmentScreen extends StatefulWidget {
  final String assessmentId;
  const AssessmentScreen({required this.assessmentId, super.key});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  String? _token;
  String? _error;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final token = await TokenService.mint(widget.assessmentId);
      if (mounted) setState(() => _token = token);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  /// The page the WebView runs.
  ///
  /// Loaded as inline data rather than from a URL, so there is no page to host.
  /// The document then has an opaque origin, which Edpire allows precisely
  /// because a native WebView has no origin to register. That is why there is
  /// nothing to add to Allowed Embed Origins for mobile.
  ///
  /// `viewport-fit=cover` plus the safe-area padding keeps the player clear of
  /// the notch and the home indicator.
  String _html(String token) =>
      '''
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8" />
  <meta name="viewport"
        content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover" />
  <style>
    html, body { margin: 0; padding: 0; background: #fff; }
    /* The player takes its typography from the page on purpose, so it looks
       like your app. A WebView page with no font gets the platform default,
       which on iOS is Times. Put your app's font here. */
    body { font-family: system-ui, -apple-system, Roboto, sans-serif; line-height: 1.5; }
    /* The player is at least as tall as the screen and grows with the paper:
       the page scrolls and the player's top bar sticks to the top (SDK 0.11.0
       and later). So min-height, never a fixed height. */
    #root {
      min-height: 100vh;
      padding: env(safe-area-inset-top) env(safe-area-inset-right)
               env(safe-area-inset-bottom) env(safe-area-inset-left);
      box-sizing: border-box;
    }
  </style>
</head>
<body>
  <div id="root"></div>
  <script src="${Config.sdkUrl}"></script>
  <script>
    // Surface load failures to Dart. Without this, the device being offline
    // (the bundle comes from edpire.com and jsDelivr) looks like a blank
    // screen with no explanation.
    if (typeof EdpireSDK === "undefined") {
      window.flutter_inappwebview.callHandler("onError", {
        code: "SDK_NOT_LOADED",
        message: "The SDK bundle did not load. Check the device's connectivity."
      });
    } else {
      EdpireSDK.EdpireAssessment.mount({
        token: "$token",
        container: "#root",
        locale: "${Config.locale}",${Config.edpireBaseUrl.isEmpty ? '' : '\n        baseUrl: "${Config.edpireBaseUrl}",'}
        onComplete: function (r) { window.flutter_inappwebview.callHandler("onComplete", r); },
        onError: function (e) { window.flutter_inappwebview.callHandler("onError", e); }
      });
    }
  </script>
</body>
</html>
''';

  @override
  Widget build(BuildContext context) {
    if (_error != null) {
      return _ErrorView(
        message: _error!,
        onRetry: () {
          setState(() {
            _error = null;
            _token = null;
          });
          _load();
        },
      );
    }

    if (_token == null) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Minting a token on your server...'),
            ],
          ),
        ),
      );
    }

    // onComplete does not navigate away.
    //
    // After submitting, the player rewrites itself into the corrected paper:
    // a score banner, per-question marks, and the answer key on anything the
    // learner missed. So the result is recorded and a bar is added underneath,
    // leaving those corrections on screen.
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _player()),
            if (_result != null) _ResultBar(result: _result!),
          ],
        ),
      ),
    );
  }

  Widget _player() {
    return InAppWebView(
      initialData: InAppWebViewInitialData(
        data: _html(_token!),
        mimeType: 'text/html',
      ),
      initialSettings: InAppWebViewSettings(
        // The player is a full web app: it needs JS, and it needs to be
        // allowed to fetch the SDK bundle and talk to the Edpire API.
        javaScriptEnabled: true,
        transparentBackground: true,
        // Let the page resize when the soft keyboard opens, so a typed
        // answer near the bottom of the screen is not hidden behind it.
        useHybridComposition: true,
        // Media questions record audio or video. Without this the browser
        // prompt never resolves and the question silently does nothing.
        mediaPlaybackRequiresUserGesture: false,
      ),
      onWebViewCreated: (controller) {
        controller.addJavaScriptHandler(
          handlerName: 'onComplete',
          callback: (args) {
            final r = Map<String, dynamic>.from(args.first as Map);
            debugPrint('[edpire] complete ${r['score']}/${r['max_score']}');
            if (mounted) setState(() => _result = r);
            return null;
          },
        );
        controller.addJavaScriptHandler(
          handlerName: 'onError',
          callback: (args) {
            final e = Map<String, dynamic>.from(args.first as Map);
            debugPrint('[edpire] error ${e['code']}: ${e['message']}');
            if (mounted) {
              setState(() => _error = '${e['code']}\n\n${e['message']}');
            }
            return null;
          },
        );
      },
      // Everything the page logs shows up in `flutter run`, which is the
      // difference between debugging this and guessing at it.
      onConsoleMessage: (_, msg) => debugPrint('[webview] ${msg.message}'),
      onReceivedError: (_, request, error) => debugPrint(
        '[webview] load error ${request.url}: ${error.description}',
      ),
    );
  }
}

/// A thin bar under the corrected assessment.
///
/// The player above already shows the score and the per-question marks, so this
/// only offers a way out and confirms the result reached Dart.
class _ResultBar extends StatelessWidget {
  final Map<String, dynamic> result;
  const _ResultBar({required this.result});

  @override
  Widget build(BuildContext context) {
    final provisional = result['awaiting_manual_grading'] == true;
    final passed = result['passed'] == true;

    return Material(
      elevation: 8,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: Row(
          children: [
            Icon(
              provisional
                  ? Icons.hourglass_top
                  : (passed ? Icons.check_circle : Icons.info_outline),
              color: provisional
                  ? Colors.orange
                  : (passed ? Colors.green : Colors.orange),
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                provisional
                    ? 'Score is provisional. Open responses still need a teacher.'
                    : 'Scroll up to review the corrections.',
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Something went wrong')),
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          SelectableText(message, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
