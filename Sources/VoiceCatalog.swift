// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import CryptoKit

struct VoiceEntry: Identifiable, Equatable {
    static let revision = "890beba2eedb4aa016bdea94cd4f8b0b47dfd359"
    static let corpus = "https://www.mohammadmahoor.com/pages/databases/ryanspeech/"
    static let form = corpus + "forms/ryanspeech/"
    static let repo = "https://github.com/roholazandie/ryan-tts"
    static let credit = "RyanSpeech (Interspeech 2021) by Rohola Zandie, Mohammad H. Mahoor, Julia Madsen and Eshrat S. Emamian."
    static let rights = "Piper High cites CC BY-NC-SA 4.0 for the dataset. The corpus form says BY-NC-ND 4.0 with research and education restrictions. Ryan-TTS shows BY-NC 4.0 for its repository. These conflict. Rights to the weights and output remain unclear, even for noncommercial use. Check your use before downloading."
    let id: String
    let name: String
    let evidence: String
    let terms: String
    let sha: String
    let configSHA: String
    var filename: String { id + ".onnx" }
    var region: String { id.hasPrefix("en_GB") ? "UK" : "US" }
    var directory: String { "en/" + id.replacingOccurrences(of: "-", with: "/") }
    private func link(_ operation: String, _ file: String) -> URL {
        URL(string: "https://huggingface.co/rhasspy/piper-voices/\(operation)/\(Self.revision)/\(directory)/\(file)")!
    }
    var card: URL { link("blob","MODEL_CARD") }
    var model: URL { link("resolve",filename + "?download=true") }
    var config: URL { link("resolve",filename + ".json?download=true") }

    static let ryan = VoiceEntry(id:"en_US-ryan-high",name:"Ryan",evidence:credit,terms:"https://creativecommons.org/licenses/by-nc-sa/4.0/",
        sha:"b3990d7606e183ec8dbfba70a4607074f162de1a0c412e0180d1ff60bb154eca",
        configSHA:"c6d3b98f08315cb4bebf0d49d50fc4ff491b503c64b940cd3d5ca28543b48011")
    static let all: [VoiceEntry] = [
        ryan,
        VoiceEntry(id:"en_US-norman-medium",name:"Norman",evidence:"The trainer describes public-domain LibriVox sources. Check local rights and the specific files.",terms:"https://brycebeattie.com/files/tts/",
            sha:"b9739443232a80a59c7d18810dd856899bf16a7964725f5ab81ea49b1351cb71",configSHA:"6c2db7f558a4a8deb9fe822583c1c5105f6c4e834dd0f9de8ad17a888ee9fe1d"),
        VoiceEntry(id:"en_US-ljspeech-medium",name:"LJ Speech",evidence:"The dataset page describes US public-domain recordings. Verify rights to the weights separately.",terms:"https://keithito.com/LJ-Speech-Dataset/",
            sha:"6f52a751e2349abe7a76735eb09dc1875298c77ea2342ffd2fef79ff81b87f22",configSHA:"141d612cc0a95ed7efc1ca936b845c2364967f2e9217c5dbfcf69fc4d6c65860"),
        VoiceEntry(id:"en_GB-alba-medium",name:"Alba",evidence:"The dataset is listed as CC BY 4.0. Check attribution and the Hi-Fi TTS base model too. Requires Piper 1.5 or newer.",terms:"https://creativecommons.org/licenses/by/4.0/",
            sha:"1f9da809b6da1ef4190bb5dd6cce4f4af803274539e9cf9e0693085150bac3d7",configSHA:"ed4b1f015a8aae5eb26d4bdeed7b712c660f5698a0dd954aa6df9c8be60b900b"),
        VoiceEntry(id:"en_US-lessac-medium",name:"Lessac",evidence:"Blizzard source materials have research and transfer restrictions. Weight and output rights remain uncertain.",terms:"https://www.cstr.ed.ac.uk/projects/blizzard/2013/lessac_blizzard2013/license.html",
            sha:"5efe09e69902187827af646e1a6e9d269dee769f9877d17b16b1b46eeaaf019f",configSHA:"efe19c417bed055f2d69908248c6ba650fa135bc868b0e6abb3da181dab690a0")
    ]
    static func matching(_ path: String) -> VoiceEntry? {
        all.first { $0.filename == URL(fileURLWithPath:path).lastPathComponent }
    }
    static func digest(_ data: Data) -> String {
        SHA256.hash(data:data).map { String(format:"%02x",$0) }.joined()
    }
    func validatePair(_ file: URL) throws {
        let json = try Data(contentsOf:file.appendingPathExtension("json"))
        guard file.lastPathComponent == filename, Self.digest(json) == configSHA,
              Self.digest(try Data(contentsOf:file,options:.mappedIfSafe)) == sha else { throw InstallFailure.integrity }
        try Runtime.checkVoice(json)
    }
}

enum VoiceHome {
    #if TESTING
    static var root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    #else
    static var root: URL {
        FileManager.default.urls(for:.applicationSupportDirectory,in:.userDomainMask)[0]
            .appendingPathComponent("SkyVoice Arm Review",isDirectory:true)
    }
    #endif
    static var managed: URL { root.appendingPathComponent("Ryan-High").appendingPathComponent(VoiceEntry.ryan.filename) }
    static var settings: URL { root.appendingPathComponent("runtime.json") }
}

enum InstallFailure: String, Error {
    case exists = "Ryan-High already exists. Inspect it in Application Support. Nothing was overwritten."
    case integrity = "Unexpected file or checksum. Check the pinned model and matching JSON. No voice was added."
    case transfer = "Download failed. Check connectivity and available storage, then retry."
    case storage = "Cannot write to Application Support. Check storage and folder access."
}

final class VoiceNetwork: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let progress: @Sendable (TransferPhase, Int) -> Void
    init(progress:@escaping @Sendable (TransferPhase, Int) -> Void) { self.progress=progress }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        // The async download API returns ownership of its temporary file to fetch().
    }
    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        if downloadTask.originalRequest?.url == VoiceEntry.ryan.model {
            if totalBytesWritten > 120786792 { downloadTask.cancel(); return }
            if totalBytesWritten/524288 != (totalBytesWritten-bytesWritten)/524288 {
                progress(.model,Int(totalBytesWritten))
            }
        } else if downloadTask.originalRequest?.url == VoiceEntry.ryan.config && totalBytesWritten > 4166 { downloadTask.cancel() }
    }
    static func permits(_ url: URL?) -> Bool {
        guard let url, url.scheme == "https", let host=url.host?.lowercased(),
              url.user == nil, url.password == nil, url.port == nil || url.port == 443 else { return false }
        return host == "huggingface.co" || host.hasSuffix(".huggingface.co") || host.hasSuffix(".hf.co")
    }
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(Self.permits(request.url) ? request : nil)
    }
    func fetch(_ url: URL, _ file: URL, _ size: Int) async throws {
        guard Self.permits(url) else { throw InstallFailure.transfer }
        let c = URLSessionConfiguration.ephemeral
        c.httpCookieStorage = nil
        c.urlCredentialStorage = nil
        c.urlCache = nil
        c.timeoutIntervalForResource = 600
        let session = URLSession(configuration:c,delegate:self,delegateQueue:nil)
        defer { session.invalidateAndCancel() }
        let (tmp,response) = try await session.download(from:url,delegate:self)
        defer { try? FileManager.default.removeItem(at:tmp) }
        guard let http=response as? HTTPURLResponse, http.statusCode == 200,
              Self.permits(http.url) else { throw InstallFailure.transfer }
        guard try tmp.resourceValues(forKeys:[.fileSizeKey]).fileSize == size else { throw InstallFailure.integrity }
        try FileManager.default.moveItem(at:tmp,to:file)
    }
}

struct RyanInstaller {
    typealias Fetch = (URL, URL, Int) async throws -> Void
    let voice: VoiceEntry
    let root: URL
    let sizes: [Int]
    let fetch: Fetch
    let progress: @Sendable (TransferPhase, Int) -> Void
    init(progress:@escaping @Sendable (TransferPhase, Int) -> Void = { _,_ in }) {
        self.progress=progress
        voice = .ryan
        root = VoiceHome.root
        sizes = [4166,120786792]
        fetch = VoiceNetwork(progress:progress).fetch
    }
    #if TESTING
    init(root:URL, fixture:VoiceEntry, sizes:[Int], progress:@escaping @Sendable (TransferPhase,Int)->Void = { _,_ in }, fetch:@escaping Fetch) {
        self.progress = progress
        self.root=root; self.voice=fixture; self.sizes=sizes; self.fetch=fetch
    }
    #endif
    func install() async throws -> URL {
        let fm=FileManager.default
        let destination=root.appendingPathComponent("Ryan-High")
        guard !fm.fileExists(atPath:destination.path) else { throw InstallFailure.exists }
        let temp=root.appendingPathComponent(".partial-" + UUID().uuidString)
        do { try fm.createDirectory(at:temp,withIntermediateDirectories:true) }
        catch { throw InstallFailure.storage }
        defer { try? fm.removeItem(at:temp) }
        let file=temp.appendingPathComponent(voice.filename)
        for (i, url) in [voice.config,voice.model].enumerated() {
            let target = i == 0 ? file.appendingPathExtension("json") : file
            try Task.checkCancellation()
            progress(i == 0 ? .connecting : .model,0)
            try await fetch(url,target,sizes[i])
            try Task.checkCancellation()
            progress(i == 0 ? .metadata : .checking,0)
            let data=try Data(contentsOf:target,options:.mappedIfSafe)
            guard data.count == sizes[i], VoiceEntry.digest(data) == (i == 0 ? voice.configSHA : voice.sha)
            else { throw InstallFailure.integrity }
            if i == 0 { try Runtime.checkVoice(data) }
        }
        try Task.checkCancellation()
        progress(.saving,0)
        // Same parent volume, exclusive rename. Never merge or replace another installation.
        guard renameatx_np(AT_FDCWD,temp.path,AT_FDCWD,destination.path,UInt32(RENAME_EXCL)) == 0 else {
            throw errno == EEXIST ? InstallFailure.exists : InstallFailure.storage
        }
        return destination.appendingPathComponent(voice.filename)
    }

    static func cli() -> Int32 {
        let v=VoiceEntry.ryan
        print("Ryan High • rhasspy/piper-voices • Hugging Face • 121 MB")
        print(VoiceEntry.credit,VoiceEntry.rights,separator:"\n")
        print("High card reports training from scratch. The Lessac reference concerns a different variant.")
        for s in [v.card.absoluteString,VoiceEntry.corpus,VoiceEntry.form,VoiceEntry.repo,v.terms,
                  "https://creativecommons.org/licenses/by-nc-nd/4.0/","https://creativecommons.org/licenses/by-nc/4.0/",
                  v.model.absoluteString,v.config.absoluteString] { print(s) }
        print("Unmodified files will go to Application Support/SkyVoice Arm Review/Ryan-High. Type DOWNLOAD to request them or press Return to cancel.")
        guard readLine() == "DOWNLOAD" else { print("Cancelled"); return 1 }
        let done=DispatchSemaphore(value:0)
        Task.detached {
            do { _ = try await RyanInstaller().install(); print("Verified both files. Reload SkyVoice."); done.signal() }
            catch { print((error as? InstallFailure ?? .transfer).rawValue); exit(1) }
        }
        done.wait()
        return 0
    }
}
