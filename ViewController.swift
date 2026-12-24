// Ana uygulama: (1) kullaniciya yayin baslatma yonergesi, (2) UYGULAMA-ICI test modu.
// Test modu (RPScreenRecorder.startCapture) yalnizca uygulama onplandayken yakalar;
// tum boru hattini (olcek+kodla+yolla+head unit cozme) uzanti kurmadan dogrulamak icin
// en hizli yoldur. Tum-ekran yansitma icin BroadcastExtension kullanilir.
import UIKit
import ReplayKit

class ViewController: UIViewController {
    private let core = ScreenMirrorCore()
    private var capturing = false
    private let btn = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        btn.setTitle("Uygulama-ici testi baslat", for: .normal)
        btn.addTarget(self, action: #selector(toggle), for: .touchUpInside)
        btn.frame = CGRect(x: 40, y: 120, width: 300, height: 48)
        view.addSubview(btn)
    }

    @objc private func toggle() {
        capturing ? stop() : start()
    }

    private func start() {
        core.start()
        RPScreenRecorder.shared().startCapture(handler: { [weak self] sb, type, err in
            guard err == nil else { return }
            switch type {
            case .video:    self?.core.handleVideo(sb)
            case .audioApp: self?.core.handleAudio(sb)
            default: break
            }
        }, completionHandler: { [weak self] err in
            if err == nil { self?.capturing = true; DispatchQueue.main.async { self?.btn.setTitle("Durdur", for: .normal) } }
        })
    }

    private func stop() {
        RPScreenRecorder.shared().stopCapture { [weak self] _ in
            self?.core.stop(); self?.capturing = false
            DispatchQueue.main.async { self?.btn.setTitle("Uygulama-ici testi baslat", for: .normal) }
        }
    }
}
