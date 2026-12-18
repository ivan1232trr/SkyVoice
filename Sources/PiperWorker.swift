// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation

func now() -> Double { ProcessInfo.processInfo.systemUptime * 1000 }

struct Render {
    let data: Data
    let loadMS: Double
    let synthesisMS: Double
}

// One serialized, pipe-only worker. No shell, socket, text arguments or audio files.
final class PiperWorker: @unchecked Sendable {
    private let runtime: Runtime?
    init(_ runtime: Runtime? = nil) { self.runtime = runtime }
    private let lock = NSLock()
    private let lifecycle = NSLock()
    private var cancelled = false
    private var running: Process?
    private var process: Process?

    func cancel() {
        lifecycle.withLock {
            cancelled = true
            if let p = running, p.isRunning { p.terminate() }
        }
        DispatchQueue.global().async { self.close() }
    }
    private var writer: FileHandle?
    private var reader: FileHandle?

    private func reset() {
        try? writer?.close()
        try? reader?.close()
        if let p = process, p.isRunning { p.terminate() }
        lifecycle.withLock { running = nil }
        process = nil
        writer = nil
        reader = nil
    }

    func close() { lock.withLock { reset() } }
    deinit { reset() }

    private func launch() throws {
        reset()
        let p = Process()
        let input = Pipe(), output = Pipe()
        let config = try (runtime ?? Runtime.configured()).validated()
        // Check catalog identity on the worker queue before each worker launch.
        if let voice = VoiceEntry.matching(config.model) { try voice.validatePair(config.modelURL) }
        p.executableURL = config.pythonURL
        p.arguments = ["-I", "-B", "-u", "-c", """
            import io, sys, wave, struct, json, time
            from piper_tts import PiperVoice
            start = time.perf_counter()
            voice = PiperVoice.load(sys.argv[1])
            load = (time.perf_counter() - start) * 1000
            for line in sys.stdin.buffer:
                text = json.loads(line)
                start = time.perf_counter()
                data = io.BytesIO()
                if text:
                    with wave.open(data, 'wb') as wav:
                        voice.synthesize_wav(text, wav)
                elapsed = (time.perf_counter() - start) * 1000
                payload = data.getvalue()
                sys.stdout.buffer.write(struct.pack('>Idd', len(payload), load, elapsed))
                sys.stdout.buffer.write(payload)
                load = 0.
                del text, line, data, payload
            """, config.modelURL.path]
        p.standardInput = input
        p.standardOutput = output
        p.standardError = FileHandle.nullDevice
        p.environment = ["PATH": "/usr/bin:/bin", "LANG": "en_US.UTF-8"]
        try lifecycle.withLock {
            guard !cancelled else { throw CancellationError() }
            try p.run()
            running = p
        }
        process = p
        writer = input.fileHandleForWriting
        reader = output.fileHandleForReading
    }

    func render(_ phrase: String) throws -> Render {
        lock.lock()
        defer { lock.unlock() }
        guard lifecycle.withLock({ !cancelled }) else { throw CancellationError() }
        if process?.isRunning != true { try launch() }
        guard let p = process, let writer, let reader else { throw CocoaError(.fileReadUnknown) }
        let timeout = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 45, execute: timeout)
        defer { timeout.cancel() }
        func read(_ count: Int) throws -> Data {
            var bytes = Data()
            while bytes.count < count {
                guard let part = try reader.read(upToCount: count - bytes.count), !part.isEmpty
                else { throw CocoaError(.fileReadCorruptFile) }
                bytes.append(part)
            }
            return bytes
        }
        do {
            var message = try JSONEncoder().encode(phrase)
            message.append(10)
            try writer.write(contentsOf: message)
            let header = try read(20)
            func number(_ offset: Int) -> Double {
                Double(bitPattern: UInt64(bigEndian: header.withUnsafeBytes {
                    $0.loadUnaligned(fromByteOffset: offset, as: UInt64.self)
                }))
            }
            let size = Int(UInt32(bigEndian: header.withUnsafeBytes { $0.loadUnaligned(as: UInt32.self) }))
            guard size <= 64 * 1024 * 1024, phrase.isEmpty ? size == 0 : size > 44
            else { throw CocoaError(.fileReadCorruptFile) }
            return Render(data: try read(size), loadMS: number(4), synthesisMS: number(12))
        } catch {
            reset()
            throw error
        }
    }
}
