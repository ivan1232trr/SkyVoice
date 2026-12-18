// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

// Only read local configuration. Model path is passed in worker argv.
struct Runtime: Codable {
    let python: String
    let model: String
    var additionalModels: [String]? = nil
    var pythonURL: URL { URL(fileURLWithPath: python) }
    var modelURL: URL { URL(fileURLWithPath: model) }

    static func parse(_ data: Data) throws -> Runtime {
        let settings = try JSONDecoder().decode(Runtime.self, from: data)
        guard settings.python.hasPrefix("/"), settings.model.hasPrefix("/"),
              settings.model.hasSuffix(".onnx") else { throw CocoaError(.fileReadCorruptFile) }
        return settings
    }

    // Restrict support to English eSpeak voices, avoiding optional language
    // processors that can fetch extra data on demand.
    static func checkVoice(_ data: Data) throws {
        guard let config = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              config["phoneme_type"] == nil || config["phoneme_type"] as? String == "espeak",
              (config["num_speakers"] as? Int ?? 1) == 1,
              let espeak = config["espeak"] as? [String: Any],
              let voice = espeak["voice"] as? String,
              voice == "en" || voice.hasPrefix("en-") else {
            throw CocoaError(.fileReadCorruptFile)
        }
    }

    static func configured() throws -> Runtime {
        #if TESTING
        guard let python = ProcessInfo.processInfo.environment["SKYVOICE_PYTHON"],
              let model = ProcessInfo.processInfo.environment["SKYVOICE_MODEL"] else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        let settings = try parse(JSONEncoder().encode(["python": python, "model": model]))
        #else
        let base = VoiceHome.root
        let settings = try parse(Data(contentsOf: base.appendingPathComponent("runtime.json")))
        #endif
        return settings
    }

    func validated() throws -> Runtime {
        let fm = FileManager.default
        let settings = self
        guard python.hasPrefix("/"), model.hasPrefix("/"), model.hasSuffix(".onnx"),
              fm.isExecutableFile(atPath: settings.python),
              fm.isReadableFile(atPath: settings.model),
              (try? modelURL.resourceValues(forKeys: [.isRegularFileKey,.fileSizeKey])).map({ $0.isRegularFile == true && ($0.fileSize ?? 0) > 0 }) == true,
              fm.isReadableFile(atPath: settings.model + ".json") else {
            throw CocoaError(.fileReadNoSuchFile)
        }
        try Self.checkVoice(Data(contentsOf: settings.modelURL.appendingPathExtension("json")))
        return settings
    }

    func voices() -> [Runtime] {
        var seen = Set<String>()
        return ([model] + (additionalModels ?? [])).compactMap { path in
            guard seen.insert(path).inserted else { return nil }
            return try? Runtime(python: python, model: path).validated()
        }
    }
}
