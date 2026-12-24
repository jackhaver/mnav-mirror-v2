// ReplayKit app-ses CMSampleBuffer -> PCM 48 kHz / 16-bit / stereo (interleaved).
// Head unit audio.c tam da bu bicimi waveOut'a verir. AVAudioConverter ile yeniden
// orneklenir/bicimlendirilir. Donustururucu kaynak bicime gore bir kez kurulur (oturum boyu sabit).
import Foundation
import AVFoundation
import CoreMedia

final class AudioEncoder {
    // Hedef: 48 kHz, 16-bit tam sayi, 2 kanal, interleaved (PROTOKOL.md type=2)
    private let dstFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                          sampleRate: Double(48000),
                                          channels: 2,
                                          interleaved: true)!
    private var converter: AVAudioConverter?
    private var srcFormat: AVAudioFormat?

    // PCM verisi hazir oldukca cagrilir.
    var onPCM: ((Data) -> Void)?

    func handle(_ sb: CMSampleBuffer) {
        guard let inBuf = pcmBuffer(from: sb) else { return }
        guard let conv = converterFor(inBuf.format) else { return }

        let ratio = dstFormat.sampleRate / inBuf.format.sampleRate
        let outCap = AVAudioFrameCount(Double(inBuf.frameLength) * ratio) + 2048
        guard let outBuf = AVAudioPCMBuffer(pcmFormat: dstFormat, frameCapacity: outCap) else { return }

        var fed = false
        var err: NSError?
        let st = conv.convert(to: outBuf, error: &err) { _, outStatus in
            if fed { outStatus.pointee = .noDataNow; return nil }
            fed = true
            outStatus.pointee = .haveData
            return inBuf
        }
        guard st != .error, outBuf.frameLength > 0 else { return }

        // interleaved int16 -> ham baytlar
        let abl = outBuf.audioBufferList.pointee
        let mb = abl.mBuffers
        if let p = mb.mData, mb.mDataByteSize > 0 {
            onPCM?(Data(bytes: p, count: Int(mb.mDataByteSize)))
        }
    }

    // CMSampleBuffer -> AVAudioPCMBuffer (kaynak bicimde)
    private func pcmBuffer(from sb: CMSampleBuffer) -> AVAudioPCMBuffer? {
        guard let fd = CMSampleBufferGetFormatDescription(sb),
              let asbd = CMAudioFormatDescriptionGetStreamBasicDescription(fd) else { return nil }
        let fmt = AVAudioFormat(streamDescription: asbd)
        let frames = AVAudioFrameCount(CMSampleBufferGetNumSamples(sb))
        guard frames > 0, let fmt = fmt,
              let buf = AVAudioPCMBuffer(pcmFormat: fmt, frameCapacity: frames) else { return nil }
        buf.frameLength = frames
        let r = CMSampleBufferCopyPCMDataIntoAudioBufferList(sb, at: 0, frameCount: Int32(frames),
                                                             into: buf.mutableAudioBufferList)
        return r == noErr ? buf : nil
    }

    private func converterFor(_ src: AVAudioFormat) -> AVAudioConverter? {
        if let c = converter, srcFormat == src { return c }
        let c = AVAudioConverter(from: src, to: dstFormat)
        converter = c; srcFormat = src
        return c
    }
}
