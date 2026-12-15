import AVFoundation

let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
defer { try? FileManager.default.removeItem(at: directory) }
let engine = Compression(folder: directory)
for (channels, rate) in [(1, 96000.0), (2, 44100.0), (2, 48000.0)] {
    let base = directory.appendingPathComponent("audio-\(channels)-\(rate)")
    let wav = base.appendingPathExtension("wav")
    let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: AVAudioChannelCount(channels))!
    try autoreleasepool {
        var settings = format.settings
        settings[AVLinearPCMIsNonInterleaved] = false
        let writer = try AVAudioFile(forWriting: wav, settings: settings)
        let block = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(rate))!
        block.frameLength = block.frameCapacity
        for c in 0..<channels {
            for i in 0..<Int(rate) {
                block.floatChannelData![c][i] = Float(sin(2 * .pi * 440 * Double(i) / rate) * 0.3)
            }
        }
        for _ in 0..<65 { try writer.write(from: block) }
    }
    let inputSize = try engine.bytes(wav)
    precondition(inputSize > 20_000_000)
    let result = try engine.nativeAudio(wav, base)
    let file = try AVAudioFile(forReading: result)
    let bytes = try engine.bytes(result)
    precondition(bytes <= engine.limit && file.processingFormat.channelCount == channels)
    precondition(abs(Double(file.length) / file.processingFormat.sampleRate - 65) < 0.2)
    print("AAC OK", channels, rate, inputSize, bytes)
}
