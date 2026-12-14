import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Compression {
    let limit = 19_800_000
    let folder: URL

    enum Failure: LocalizedError {
        case message(String)
        var errorDescription: String? {
            switch self { case .message(let text): return text }
        }
    }

    func bytes(_ url: URL) throws -> Int {
        guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > 0 else {
            throw Failure.message("File vuoto o illeggibile.")
        }
        return size
    }

    func prepare(_ input: URL) throws -> URL {
        guard try input.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true else {
            throw Failure.message("Scegli un file, non una cartella.")
        }
        if try bytes(input) <= 20_000_000 { return input }
        let directory = folder.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let base = directory.appendingPathComponent(input.deletingPathExtension().lastPathComponent + " - Piccolo")
        do {
            let result = try ["wav", "wave"].contains(input.pathExtension.lowercased())
                ? audio(input, base) : photo(input, base)
            guard try bytes(result) <= limit else { throw Failure.message("File ancora troppo grande.") }
            return result
        } catch {
            try? FileManager.default.removeItem(at: directory)
            throw error
        }
    }

    func photo(_ input: URL, _ base: URL) throws -> URL {
        guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
              CGImageSourceGetCount(source) == 1,
              let type = CGImageSourceGetType(source), UTType(type as String)?.conforms(to: .image) == true
        else { throw Failure.message("Formato non supportato. Usa una foto singola o un WAV.") }
        var side = 16384
        while side >= 512 {
            let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side]
            guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { break }
            let alpha = ![CGImageAlphaInfo.none, .noneSkipFirst, .noneSkipLast].contains(image.alphaInfo)
            let output = base.appendingPathExtension(alpha ? "png" : "jpg")
            for quality in alpha ? [1.0] : [0.96, 0.90, 0.82, 0.74] {
                let data = NSMutableData()
                let format = alpha ? UTType.png : UTType.jpeg
                guard let dest = CGImageDestinationCreateWithData(data, format.identifier as CFString, 1, nil) else {
                    throw Failure.message("Impossibile creare la foto.")
                }
                CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
                if CGImageDestinationFinalize(dest), data.length <= limit {
                    try (data as Data).write(to: output, options: .atomic)
                    return output
                }
            }
            side = Int(Double(max(image.width, image.height)) * 0.8)
        }
        throw Failure.message("Impossibile ridurre la foto.")
    }

    func run(_ tool: String, _ arguments: [String]) throws -> String {
        let process = Process()
        guard let path = ["/opt/homebrew/bin/", "/usr/local/bin/"].map({ $0 + tool })
            .first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else {
            throw Failure.message("Installa FFmpeg con Homebrew per convertire i WAV.")
        }
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = ["-v", "error"] + arguments
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        process.standardInput = FileHandle.nullDevice
        try process.run()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Failure.message("Conversione WAV fallita.") }
        return String(decoding: data, as: UTF8.self)
    }

    func audio(_ input: URL, _ base: URL) throws -> URL {
        let info = try run("ffprobe", ["-f","wav","-show_entries","stream=duration,sample_fmt,bits_per_sample","-of","json",input.path])
        struct Probe: Decodable {
            struct Stream: Decodable { let duration: String?; let sample_fmt: String?; let bits_per_sample: Int? }
            let streams: [Stream]
        }
        guard let stream = try JSONDecoder().decode(Probe.self, from: Data(info.utf8)).streams.first,
              let seconds = Double(stream.duration ?? ""), seconds.isFinite, seconds > 0 else {
            throw Failure.message("Durata WAV illeggibile.")
        }
        let args = ["-nostdin","-y","-f","wav","-i",input.path,"-map","0:a:0","-map_metadata","-1"]
        if ["s16","s32","u8"].contains(stream.sample_fmt), (stream.bits_per_sample ?? 32) <= 24 {
            let flac = base.appendingPathExtension("flac")
            _ = try run("ffmpeg", args + ["-c:a","flac",flac.path])
            if try bytes(flac) <= limit { return flac }
            try FileManager.default.removeItem(at: flac)
        }
        let mp3 = base.appendingPathExtension("mp3")
        for rate in [320,256,224,192,160,128,112,96,80,64,56,48,40,32]
            where seconds * Double(rate) * 125 < Double(limit - 8192) {
            _ = try run("ffmpeg", args + ["-c:a","libmp3lame","-ar",rate < 96 ? "24000" : "44100",
                                          "-ac",rate < 96 ? "1" : "2","-b:a","\(rate)k",mp3.path])
            if try bytes(mp3) <= limit { return mp3 }
        }
        throw Failure.message("Audio troppo lungo. Dividilo in più parti.")
    }
}
