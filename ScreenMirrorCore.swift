// Ekran ornek-tamponlarini alir, 800x480'e olcekler, H.264 kodlar ve head unit'e yollar.
// Hem yayin uzantisi (SampleHandler) hem uygulama-ici test (RPScreenRecorder) bunu kullanir.
import Foundation
import CoreMedia
import CoreVideo
import CoreImage

final class ScreenMirrorCore {
    private let sender = FrameSender()
    private let encoder = H264Encoder(width: 800, height: 480)
    private let audio = AudioEncoder()
    private let ci = CIContext(options: [.cacheIntermediates: false])
    private var pool: CVPixelBufferPool?

    func start() {
        encoder.onConfig = { [weak self] cfg in
            self?.sender.send(MirrorProto.frame(.config, cfg))
        }
        encoder.onVideo = { [weak self] nalus, key in
            guard let self = self else { return }
            // Soket tikandiysa anahtar-olmayan kareleri at (en yeni IDR'yi bekle)
            if self.sender.isCongested && !key { return }
            self.sender.send(MirrorProto.frame(.video, nalus, keyframe: key))
        }
        audio.onPCM = { [weak self] pcm in
            self?.sender.send(MirrorProto.frame(.audio, pcm))
        }
        encoder.start()
        sender.start(discover: true)
        makePool()
    }

    func stop() { encoder.stop(); sender.stop() }

    // ReplayKit video ornek-tamponu
    func handleVideo(_ sb: CMSampleBuffer) {
        guard let src = CMSampleBufferGetImageBuffer(sb) else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sb)
        guard let scaled = scaleTo800x480(src) else { return }
        encoder.encode(scaled, pts: pts)
    }

    // ReplayKit app-ses ornek-tamponu -> PCM 48k/16/stereo -> type=2 cerceve.
    func handleAudio(_ sb: CMSampleBuffer) {
        audio.handle(sb)
    }

    // --- olcekleme (aspect-fit, siyah kenar) ---
    private func makePool() {
        let attrs: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
            kCVPixelBufferWidthKey as String: 800,
            kCVPixelBufferHeightKey as String: 480,
            kCVPixelBufferIOSurfacePropertiesKey as String: [:]
        ]
        var p: CVPixelBufferPool?
        CVPixelBufferPoolCreate(nil, nil, attrs as CFDictionary, &p)
        pool = p
    }

    private func scaleTo800x480(_ src: CVPixelBuffer) -> CVPixelBuffer? {
        guard let pool = pool else { return nil }
        var dst: CVPixelBuffer?
        guard CVPixelBufferPoolCreatePixelBuffer(nil, pool, &dst) == noErr, let out = dst else { return nil }
        let sw = CGFloat(CVPixelBufferGetWidth(src)), sh = CGFloat(CVPixelBufferGetHeight(src))
        let scale = min(800.0/sw, 480.0/sh)
        let dw = sw*scale, dh = sh*scale
        let tx = (800.0 - dw)/2.0, ty = (480.0 - dh)/2.0
        let img = CIImage(cvPixelBuffer: src)
            .transformed(by: CGAffineTransform(scaleX: scale, y: scale))
            .transformed(by: CGAffineTransform(translationX: tx, y: ty))
        // siyah arka plan + goruntu
        let bg = CIImage(color: .black).cropped(to: CGRect(x: 0, y: 0, width: 800, height: 480))
        ci.render(img.composited(over: bg), to: out)
        return out
    }
}
