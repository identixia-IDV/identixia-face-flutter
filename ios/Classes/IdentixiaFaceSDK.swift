import IdentixiaFaceSDK
import Foundation

public final class IdentixiaFaceSDK {
    private var ctx: OpaquePointer?

    public init() {}

    public func open(config: [String: Any]) throws {
        guard ix_face_abi_version() >> 16 == 1 else {
            throw NSError(domain: "IdentixiaFaceSDK", code: 1, userInfo: [NSLocalizedDescriptionKey: "ABI major is not 1"])
        }
        let data = try JSONSerialization.data(withJSONObject: config)
        var opened: OpaquePointer?
        var reason = ""
        let status = data.withUnsafeBytes { raw -> Int32 in
            var request = ix_face_request()
            request.struct_size = UInt32(MemoryLayout<ix_face_request>.size)
            request.json.ptr = raw.bindMemory(to: UInt8.self).baseAddress
            request.json.len = data.count
            var out: OpaquePointer?
            let code = ix_face_create(&request, &opened, &out)
            if let out {
                let json = ix_face_result_json(out)
                reason = String(bytes: UnsafeBufferPointer(start: json.ptr, count: json.len), encoding: .utf8) ?? ""
                ix_face_result_release(out)
            }
            return code
        }
        if status != 0 || opened == nil {
            throw NSError(domain: "IdentixiaFaceSDK", code: 2, userInfo: [NSLocalizedDescriptionKey: "open failed (status \(status))" + (reason.isEmpty ? "" : ": \(reason)")])
        }
        ctx = opened
    }

    public func execute(request: [String: Any], parts: [String: Data]) throws -> [String: Any] {
        guard let ctx else {
            throw NSError(domain: "IdentixiaFaceSDK", code: 3, userInfo: [NSLocalizedDescriptionKey: "context is not open"])
        }
        let data = try JSONSerialization.data(withJSONObject: request)
        var names = Array(parts.keys)
        var blobs = names.map { parts[$0] ?? Data() }
        let text: String = try data.withUnsafeBytes { raw in
            var requestStruct = ix_face_request()
            requestStruct.struct_size = UInt32(MemoryLayout<ix_face_request>.size)
            requestStruct.json.ptr = raw.bindMemory(to: UInt8.self).baseAddress
            requestStruct.json.len = data.count
            var built = Array(repeating: ix_face_part(), count: names.count)
            return try names.indices.map { index -> String in
                return names[index]
            }.withUnsafeBufferPointer { _ in
                for index in names.indices {
                    names[index].withCString { _ in }
                }
                var holders: [UnsafeMutablePointer<UInt8>] = []
                defer { holders.forEach { $0.deallocate() } }
                for index in names.indices {
                    let nameBytes = Array(names[index].utf8)
                    let namePtr = UnsafeMutablePointer<UInt8>.allocate(capacity: max(nameBytes.count, 1))
                    nameBytes.withUnsafeBytes { src in
                        if let base = src.baseAddress { namePtr.initialize(from: base.assumingMemoryBound(to: UInt8.self), count: nameBytes.count) }
                    }
                    holders.append(namePtr)
                    let blob = blobs[index]
                    let dataPtr = UnsafeMutablePointer<UInt8>.allocate(capacity: max(blob.count, 1))
                    blob.copyBytes(to: dataPtr, count: blob.count)
                    holders.append(dataPtr)
                    built[index].name.ptr = UnsafePointer(namePtr)
                    built[index].name.len = nameBytes.count
                    built[index].data.ptr = UnsafePointer(dataPtr)
                    built[index].data.len = blob.count
                }
                return built.withUnsafeBufferPointer { buffer in
                    requestStruct.parts = buffer.baseAddress
                    requestStruct.part_count = buffer.count
                    var out: OpaquePointer?
                    ix_face_execute(ctx, &requestStruct, &out)
                    guard let out else { return "{}" }
                    let json = ix_face_result_json(out)
                    let value = String(bytes: UnsafeBufferPointer(start: json.ptr, count: json.len), encoding: .utf8) ?? "{}"
                    ix_face_result_release(out)
                    return value
                }
            }
        }
        let object = try JSONSerialization.jsonObject(with: Data(text.utf8))
        return object as? [String: Any] ?? [:]
    }

    public func close() {
        if let ctx { ix_face_destroy(ctx) }
        ctx = nil
    }
}
