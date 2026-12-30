import Flutter
import IdentixiaFaceSDK
import UIKit

/// The `identixia_facesdk` channel of the release Flutter package, on the release Swift wrapper.
public final class IdentixiaFacesdkPlugin: NSObject, FlutterPlugin {
    private var sdk = IdentixiaFaceSDK()
    private var contexts: [String: IdentixiaFaceSDK] = [:]
    private let queue = DispatchQueue(label: "com.identixia.facesdk")

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(name: "identixia_facesdk", binaryMessenger: registrar.messenger())
        registrar.addMethodCallDelegate(IdentixiaFacesdkPlugin(), channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        queue.async { [self] in
            let reply: Any?
            do {
                switch call.method {
                case "activate":
                    guard let license = call.arguments as? String else { throw Self.failure("The license must be a string.") }
                    let status = ix_face_activate(license)
                    guard status == 0 else { throw Self.failure("The license was not accepted (status \(status)).") }
                    reply = nil
                case "open":
                    guard let text = call.arguments as? String,
                          let config = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { throw Self.failure("The configuration must be a JSON object.") }
                    let pipeline = config["pipeline"] as? String ?? "default"
                    if let existing = contexts[pipeline] {
                        sdk = existing
                    } else {
                        let opened = IdentixiaFaceSDK()
                        try opened.open(config: config)
                        contexts[pipeline] = opened
                        sdk = opened
                    }
                    reply = nil
                case "execute":
                    guard let args = call.arguments as? [String: Any], let text = args["request"] as? String,
                          let request = try JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any] else { throw Self.failure("The request must be a JSON object.") }
                    var parts: [String: Data] = [:]
                    for (name, value) in args["parts"] as? [String: Any] ?? [:] {
                        guard let bytes = value as? FlutterStandardTypedData else { throw Self.failure("Part \(name) is not binary data.") }
                        parts[name] = bytes.data
                    }
                    let response = try sdk.execute(request: request, parts: parts)
                    reply = String(decoding: try JSONSerialization.data(withJSONObject: response), as: UTF8.self)
                case "close":
                    contexts.values.forEach { $0.close() }
                    contexts.removeAll()
                    reply = nil
                default:
                    reply = FlutterMethodNotImplemented
                }
            } catch {
                reply = FlutterError(code: "identixia", message: error.localizedDescription, details: nil)
            }
            DispatchQueue.main.async { result(reply) }
        }
    }

    private static func failure(_ message: String) -> NSError {
        NSError(domain: "IdentixiaFaceSDK", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }

    deinit { contexts.values.forEach { $0.close() } }
}
