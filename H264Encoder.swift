// VideoToolbox ile H.264 kodlayici. Cikis AVCC (uzunluk onekli) -- OLDUGU GIBI yollanir.
// Hedef cozucu (DecodeFilter.dll / MAE) AVC1/AVCC ister, bu yuzden Annex-B'ye CEVIRMIYORUZ.
// Config olarak avcC yapilandirma kaydi (SPS/PPS) CMFormatDescription'dan alinip bir kez yollanir.
import Foundation
import VideoToolbox
import CoreMedia

final class H264Encoder {
    private var session: VTCompressionSession?
    private let width: Int32
    private let height: Int32
    private var sentConfig = false

    var onConfig: ((Data) -> Void)?       // avcC (MP4 'avcC' kutusu)
    var onVideo: ((Data, Bool) -> Void)?  // (AVCC erisim birimi, keyframe)

    init(width: Int32 = 800, height: Int32 = 480) { self.width = width; self.height = height }

    func start() {
        var s: VTCompressionSession?
        let st = VTCompressionSessionCreate(allocator: kCFAllocatorDefault,
            width: width, height: height, codecType: kCMVideoCodecType_H264,
            encoderSpecification: nil, imageBufferAttributes: nil, compressedDataAllocator: nil,
            outputCallback: nil, refcon: nil, compressionSessionOut: &s)
        guard st == noErr, let sess = s else { return }
        VTSessionSetProperty(sess, key: kVTCompressionPropertyKey_RealTime, value: kCFBooleanTrue)
        VTSessionSetProperty(sess, key: kVTCompressionPropertyKey_AllowFrameReordering, value: kCFBooleanFalse)
        VTSessionSetProperty(sess, key: kVTCompressionPropertyKey_ProfileLevel, value: kVTProfileLevel_H264_Main_3_1)
        VTSessionSetProperty(sess, key: kVTCompressionPropertyKey_AverageBitRate, value: 4_000_000 as CFNumber)
        VTSessionSetProperty(sess, key: kVTCompressionPropertyKey_MaxKeyFrameInterval, value: 60 as CFNumber)
        VTCompressionSessionPrepareToEncodeFrames(sess)
        session = sess
    }

    func encode(_ pb: CVPixelBuffer, pts: CMTime) {
        guard let sess = session else { return }
        VTCompressionSessionEncodeFrame(sess, imageBuffer: pb, presentationTimeStamp: pts,
            duration: .invalid, frameProperties: nil, infoFlagsOut: nil) { [weak self] status, _, sample in
            guard status == noErr, let sb = sample, CMSampleBufferDataIsReady(sb) else { return }
            self?.handle(sb)
        }
    }

    func stop() { if let s = session { VTCompressionSessionInvalidate(s) }; session = nil }

    private func handle(_ sb: CMSampleBuffer) {
        // keyframe?
        var keyframe = true
        if let arr = CMSampleBufferGetSampleAttachmentsArray(sb, createIfNecessary: false) as? [[CFString: Any]],
           let first = arr.first, let notSync = first[kCMSampleAttachmentKey_NotSync] as? Bool {
            keyframe = !notSync
        }
        // Anahtar karede avcC'yi (SPS/PPS) bir kez config olarak yolla.
        if keyframe, !sentConfig, let fmt = CMSampleBufferGetFormatDescription(sb),
           let avcc = Self.extractAvcC(fmt) {
            onConfig?(avcc); sentConfig = true
        }
        // AVCC veriyi (uzunluk onekli) OLDUGU GIBI yolla.
        guard let bb = CMSampleBufferGetDataBuffer(sb) else { return }
        var total = 0; var dp: UnsafeMutablePointer<Int8>?
        guard CMBlockBufferGetDataPointer(bb, atOffset: 0, lengthAtOffsetOut: nil,
              totalLengthOut: &total, dataPointerOut: &dp) == noErr, let base = dp else { return }
        let data = Data(bytes: base, count: total)
        onVideo?(data, keyframe)
    }

    // CMFormatDescription -> 'avcC' extradata (SampleDescriptionExtensionAtoms["avcC"]).
    private static func extractAvcC(_ fmt: CMFormatDescription) -> Data? {
        guard let ext = CMFormatDescriptionGetExtension(fmt,
                extensionKey: kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms) as? [String: Any],
              let avcc = ext["avcC"] as? Data else { return nil }
        return avcc
    }
}
