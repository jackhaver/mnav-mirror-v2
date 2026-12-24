// MNAV-MIRROR cerceve bicimi (iOS tarafi). Head unit ile AYNI olmali (bkz. PROTOKOL.md).
import Foundation

enum FrameType: UInt8 { case config = 0, video = 1, audio = 2, heartbeat = 3 }
struct FrameFlags { static let keyframe: UInt8 = 0x01 }

enum MirrorProto {
    static let magic: UInt32 = 0x5649524D   // "MRIV" (LE)
    static let tcpPort: UInt16 = 5353
    static let discPort: UInt16 = 5354
    static let defaultHost = "172.20.10.2"  // head unit ilk hotspot istemcisi

    // 12 baytlik little-endian baslik + govde -> Data
    static func frame(_ type: FrameType, _ payload: Data, keyframe: Bool = false) -> Data {
        var d = Data(capacity: 12 + payload.count)
        func put32(_ v: UInt32) { for i in 0..<4 { d.append(UInt8((v >> (8*UInt32(i))) & 0xFF)) } }
        put32(magic)
        d.append(type.rawValue)
        d.append(keyframe ? FrameFlags.keyframe : 0)
        d.append(0); d.append(0)                 // reserved u16
        put32(UInt32(payload.count))
        d.append(payload)
        return d
    }
}
