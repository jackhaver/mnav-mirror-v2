// ReplayKit yayin yukleme uzantisi. TUM ekrani yakalar (kullanici baslatir).
// Kodla + head unit'e yolla. ScreenMirrorCore tum isi yapar.
// Hedef: Broadcast Upload Extension (RPBroadcastSampleHandler alt sinifi).
import ReplayKit

class SampleHandler: RPBroadcastSampleHandler {
    private let core = ScreenMirrorCore()

    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        core.start()
    }
    override func broadcastFinished() {
        core.stop()
    }
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with type: RPSampleBufferType) {
        switch type {
        case .video:     core.handleVideo(sampleBuffer)
        case .audioApp:  core.handleAudio(sampleBuffer)
        case .audioMic:  break            // mikrofon istenmiyor
        @unknown default: break
        }
    }
}
