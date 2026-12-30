import FlutterMacOS

/// Desktop calls use the C ABI from Dart. This registrar only satisfies the Flutter plugin loader.
public class IdentixiaFacesdkPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {}
}
