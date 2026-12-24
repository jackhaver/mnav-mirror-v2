// Head unit'e TCP baglanti + cerceve gonderimi. UDP kesif (opsiyonel).
// Network.framework (iOS 12+). Yayin uzantisindan da calisir.
import Foundation
import Network

final class FrameSender {
    private var conn: NWConnection?
    private let q = DispatchQueue(label: "mnav.sender")
    private(set) var ready = false
    private var backlog = 0
    var onReady: (() -> Void)?

    // Once UDP kesif dinle (kisa), host bulunamazsa varsayilani kullan.
    func start(discover: Bool = true) {
        if discover {
            discoverHost(timeout: 2.0) { [weak self] host in
                self?.connect(host: host ?? MirrorProto.defaultHost)
            }
        } else {
            connect(host: MirrorProto.defaultHost)
        }
    }

    private func connect(host: String) {
        let c = NWConnection(host: NWEndpoint.Host(host),
                             port: NWEndpoint.Port(rawValue: MirrorProto.tcpPort)!,
                             using: .tcp)
        c.stateUpdateHandler = { [weak self] st in
            switch st {
            case .ready:
                self?.ready = true
                self?.readHello()
                self?.onReady?()
            case .failed, .cancelled:
                self?.ready = false
            default: break
            }
        }
        conn = c
        c.start(queue: q)
    }

    // Head unit baglanti kurulunca 8 baytlik "MNAVMIR1" selami yollar.
    private func readHello() {
        conn?.receive(minimumIncompleteLength: 8, maximumLength: 8) { data, _, _, _ in
            _ = data  // dogrulama istenirse: data == "MNAVMIR1"
        }
    }

    // Soket tiklanirsa backlog artar; cagiran P kareleri atip IDR bekleyebilir.
    var isCongested: Bool { backlog > 8 }

    func send(_ frame: Data) {
        guard ready, let c = conn else { return }
        backlog += 1
        c.send(content: frame, completion: .contentProcessed { [weak self] _ in
            self?.backlog -= 1
        })
    }

    func stop() { conn?.cancel(); conn = nil; ready = false }

    // --- UDP kesif: 172.20.10.255:5354'ten "MNAVRX1" + ip + port dinle ---
    private func discoverHost(timeout: TimeInterval, done: @escaping (String?) -> Void) {
        guard let l = try? NWListener(using: .udp, on: NWEndpoint.Port(rawValue: MirrorProto.discPort)!) else {
            done(nil); return
        }
        var finished = false
        let finish: (String?) -> Void = { h in
            if finished { return }; finished = true
            l.cancel(); done(h)
        }
        l.newConnectionHandler = { nc in
            nc.start(queue: self.q)
            nc.receiveMessage { data, _, _, _ in
                if let d = data, d.count >= 14, d.prefix(7) == Data("MNAVRX1".utf8) {
                    let ip = "\(d[8]).\(d[9]).\(d[10]).\(d[11])"
                    finish(ip)
                } else { finish(nil) }
            }
        }
        l.start(queue: q)
        q.asyncAfter(deadline: .now() + timeout) { finish(nil) }
    }
}
