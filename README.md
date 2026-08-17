# Edpire + Flutter

A minimal, working example of embedding an [Edpire](https://edpire.com) assessment in a Flutter app.

Flutter is not a JavaScript environment, and that is the point: the Edpire player runs in a WebView, so the same approach works in React Native, native iOS and Android, or anything else that can show a web view. Nothing here is Flutter-specific except the widget code.

Two pieces:

```
server/   a token endpoint, ~40 lines of Node    <- your API key lives here
app/      the Flutter app                        <- no API key, ever
```

## Why a server

Your Edpire API key must never ship inside the app. Anyone can unzip an APK and read its strings, so a key in the app is a public key.

Instead your backend mints a **short-lived token**, scoped to one learner and one assessment, that expires in two hours. The app receives only that.

```
Flutter app ──POST /api/edpire/token──▶ your server ──▶ Edpire
                                        (holds the key)
     ◀────────────── { token } ──────────────────────────
     │
     └──▶ WebView loads the player with that token
```

In your real product `server/` is not a separate service. It is one route in the backend you already have, sitting next to the session it reads from.

## Run it

**1. Start the token server**

```bash
cd server
npm install
cp .env.example .env      # then paste your EDPIRE_API_KEY into it
npm start
```

Check it: `curl http://localhost:8787/health` should return `{"ok":true}`.

**2. Run the app**

```bash
cd app
flutter pub get
flutter run \
  --dart-define=ASSESSMENT_ID=<a published assessment UUID from your org> \
  --dart-define=TOKEN_SERVER=http://10.0.2.2:8787
```

`10.0.2.2` is the Android emulator's alias for your host machine. Inside the emulator, `localhost` means the emulator itself, so your server would be unreachable. Use:

| Target | `TOKEN_SERVER` |
|---|---|
| Android emulator | `http://10.0.2.2:8787` |
| iOS simulator | `http://localhost:8787` |
| Physical device | `http://<your-laptop-LAN-IP>:8787` |

## The integration, in full

Everything else in this repo is scaffolding. This is the part that matters:

```dart
// 1. Ask your server for a token. The app never names the learner:
//    the server decides that from its own session.
final token = await TokenService.mint(assessmentId);

// 2. Hand it to a WebView running the player.
InAppWebView(
  initialData: InAppWebViewInitialData(data: _html(token), mimeType: 'text/html'),
  onWebViewCreated: (c) {
    c.addJavaScriptHandler(handlerName: 'onComplete', callback: (args) { ... });
  },
)
```

and inside that HTML:

```html
<div id="root" style="height:100vh"></div>
<script src="https://cdn.jsdelivr.net/npm/@edpire/sdk@0.6.10/dist/umd/index.global.js"></script>
<script>
  EdpireSDK.EdpireAssessment.mount({
    token: "...",
    container: "#root",
    onComplete: function (r) { window.flutter_inappwebview.callHandler("onComplete", r); }
  })
</script>
```

## Things that will cost you an hour if you miss them

Each of these is handled in the code, and each is a real failure we hit.

**The container needs a height.** The player fills its container. A container with no explicit height collapses to zero and the player vanishes with no error. Hence `height: 100vh` on `#root`.

**Android blocks cleartext HTTP.** Since API 28, `http://` is refused by default, so the token fetch fails with `CLEARTEXT_NOT_PERMITTED` and the app looks like it is hanging. Fixed by `android/app/src/debug/res/xml/network_security_config.xml`. It permits cleartext in **debug builds only**, because the address of your dev machine is not knowable in advance: the emulator uses `10.0.2.2` and a physical device uses your laptop's LAN IP, which changes between networks. Release builds still require HTTPS everywhere.

**INTERNET must be in the main manifest.** Flutter only adds it to `src/debug`, which is enough for hot reload but leaves a release build with no network at all. Added to `src/main/AndroidManifest.xml`.

**Nothing to register for mobile.** The Edpire embed player is origin-scoped on the web, and a native WebView loading inline HTML has an opaque origin. Edpire accepts that deliberately, so there is no origin to add for mobile. The token is what authorises the request.

**Drag-and-drop needs a press-and-hold.** On touch, the learner must hold a draggable item still for about 120 ms before it lifts. A tap-and-flick does nothing. This is deliberate: without it, every scroll that began on a draggable word would drag the word instead. It bites automated tests hardest, since synthetic gestures start moving immediately and report drag as broken when it works fine with a real finger.

**Pin the SDK version.** `@edpire/sdk` is pre-1.0, so minor releases can change behaviour. `Config.sdkVersion` pins it. Bump it on purpose.

**The bundle is around 700 KB gzipped**, because it carries React, the maths renderer and the rich text engine. Load it on the screen that runs the assessment, not at app start.

## Stay in the player after submitting

When the learner submits, the player rewrites itself into the corrected paper: a
score banner, per-question marks, and the answer key on anything they missed.
That review is most of the value of an assessment.

So this example does **not** navigate away in `onComplete`. It records the
result and adds a thin bar underneath, leaving the corrections on screen for as
long as the learner wants them. Replacing the player with a native "you scored
1/4" screen is easy to write and throws away the part that teaches.

## Treat `onComplete` as a UI hint

It is the fastest way to show a score, and it is a client callback. Record the authoritative result server-side from the [`submission.graded` webhook](https://docs.edpire.com/developer/webhooks). If the assessment has open-response questions the first score is provisional: check `awaiting_manual_grading` and wait for `submission.grading.completed`.

## What this example leaves out

Deliberately. Add them from your own app, not from here:

- **Authentication.** `resolveLearner` in `server/server.mjs` returns a hardcoded demo learner. That one function is the thing you must replace, and it decides whose results get recorded.
- **Entitlement.** If content is paid or restricted, check it in the token endpoint too, not only on the screen that opens the player. That endpoint is reachable on its own.
- Catalogue, navigation, offline, push.

## Docs

- [Two ways to ship](https://docs.edpire.com/developer/integration-guide), the two shapes an integration can take
- [Embedded Player](https://docs.edpire.com/developer/sdk/embedded-player), every option and callback
- [Mobile and WebView](https://docs.edpire.com/developer/mobile), covering React Native, Flutter and native

## Licence

MIT for this example. The `@edpire/sdk` package it loads carries its own licence.
