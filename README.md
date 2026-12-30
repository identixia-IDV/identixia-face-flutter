# Identixia FaceSDK for Flutter

Flutter plugin for face recognition, liveness detection, and biometric verification across mobile and desktop.

<!-- identixia-sample-links -->
See the [Identixia Face SDK sample apps](https://github.com/identixia-IDV/identixia-face-samples) for platform examples and [release downloads](https://github.com/identixia-IDV/identixia-face-samples/releases).

On-device face recognition, face detection, and liveness detection.

## Install

The plugin is installed from GitHub; it is not on pub.dev yet.

```yaml
dependencies:
  identixia_facesdk:
    git:
      url: https://github.com/identixia-IDV/identixia-face-flutter
      ref: v2.0.4-fix.1
```

The plugin brings the native SDK for Android and iOS. Your app adds nothing to its Gradle files or Podfile.

On macOS, Windows, and Linux the plugin only registers itself. The app ships the SDK library for the platform
(`libidentixia_face.dylib`, `identixia_face.dll`, or `libidentixia_face.so`) and calls it through `dart:ffi`.

The plugin talks to the native SDK through `IdentixiaFaceSdk`: `open`, `execute`, `activate`, and `close`.

## Add the models to your app

`open` takes the path of a folder that holds `catalog.ixm` and the licensed `.ixm` files. Bundle them with the app, copy them to
the app's storage on first start on Android, and pass that folder as `modelRoot`, with `licenseRef` naming `grant.json`.

## Models, license, and grant

This package does not contain models. Download the edition you licensed:

```
https://downloads.identixia.com/facesdk/2.0.4/models/
```

Ship `catalog.ixm`, the model files, `license.txt`, and `grant.json` with the app or server.
A license key is required to open the models.
