import SwiftUI
import Verification

enum Page: String, CaseIterable {
    case photo = "Photo Transfer", folder = "Folder Transfer", video = "Video Transfer", history = "History", settings = "Settings"
    var icon: String {
        switch self {
        case .photo: return "photo.on.rectangle"
        case .folder: return "folder"
        case .video: return "film"
        case .history: return "clock"
        case .settings: return "gearshape"
        }
    }
}

@MainActor final class Session: ObservableObject {
    @Published var page = Page.photo
    @Published var photo = Job()
    @Published var folder = Job()
    @Published var report: Report?
    @Published var history = [Report]()
    @Published var notice = ""
    @Published var phase = ""
    @Published var started = Date()
    @Published var worker: Task<Report,Never>?
    @Published var presets = UserDefaults.standard.stringArray(forKey:"presets") ?? [] {
        didSet { UserDefaults.standard.set(presets,forKey:"presets") }
    }
    @Published var volumes = [URL]()
    private var disconnected = false
    private let storage = DispatchQueue(label:"AfterCopy.history")
    private let directory = URL.applicationSupportDirectory.appending(path:"AfterCopy/Runs")
    var job: Job {
        get { page == .folder ? folder : photo }
        set { if page == .folder { folder = newValue } else { photo = newValue } }
    }
    init() {
        folder.photos = false
        let defaults = UserDefaults.standard
        let mode = Mode(rawValue:defaults.string(forKey:"mode") ?? "") ?? .quick
        photo.mode = mode
        folder.mode = mode
        photo.formats = defaults.string(forKey:"formats") ?? photo.formats
        photo.hidden = !defaults.bool(forKey:"hide")
        folder.hidden = photo.hidden
        refreshVolumes()
        storage.async { [directory] in
            do {
                try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
                let urls = try FileManager.default.contentsOfDirectory(at:directory,includingPropertiesForKeys:nil)
                for url in urls where url.pathExtension == "json" {
                    do {
                        let record = try JSONDecoder().decode(Report.self,from:Data(contentsOf:url))
                        DispatchQueue.main.async { self.history.append(record) }
                    } catch { self.failure(error) }
                }
            } catch { self.failure(error) }
        }
    }
    nonisolated func failure(_ error: Error) {
        DispatchQueue.main.async { self.notice = "History error · " + error.localizedDescription }
    }
    func save(_ record: Report) {
        if let i = history.firstIndex(where: { $0.id == record.id }) { history[i] = record }
        else { history.append(record) }
        storage.async { [directory] in
            do {
                let file = directory.appending(path:record.id.uuidString + ".json")
                try JSONEncoder().encode(record).write(to:file,options:.atomic)
            } catch { self.failure(error) }
        }
    }
    func refreshVolumes() {
        volumes = (FileManager.default.mountedVolumeURLs(includingResourceValuesForKeys:[.volumeIsRemovableKey,.volumeIsInternalKey],options:.skipHiddenVolumes) ?? []).filter {
            guard let info = try? $0.resourceValues(forKeys:[.volumeIsRemovableKey,.volumeIsInternalKey]) else { return false }
            return info.volumeIsRemovable == true || info.volumeIsInternal == false
        }
    }
    func unmount(_ note: Notification) {
        refreshVolumes()
        guard let url = note.userInfo?[NSWorkspace.volumeURLUserInfoKey] as? URL else { return }
        func affected(_ path: String) -> Bool {
            let prefix = url.path.lowercased()
            return path.lowercased() == prefix || path.lowercased().hasPrefix(prefix + "/")
        }
        if (job.sources + job.destinations).contains(where:affected) {
            disconnected = true
            worker?.cancel()
            if page != .history { report = nil }
            notice = "Volume disconnected · Select folders again."
        }
        photo.sources.removeAll(where:affected)
        folder.sources.removeAll(where:affected)
        photo.destinations.removeAll(where:affected)
        folder.destinations.removeAll(where:affected)
    }
    func run(_ input: Job) {
        guard worker == nil else { return }
        report = nil
        disconnected = false
        started = Date()
        phase = "Preparing"
        let task = Task.detached(priority:.userInitiated) { [weak self] in
            verify(input) { [weak self] label,count in
                DispatchQueue.main.async { [weak self] in self?.phase = "\(label) · \(count) entries" }
            }
        }
        worker = task
        Task {
            var value = await task.value
            if disconnected { value.interrupted = "Volume disconnected" }
            else if task.isCancelled { value.interrupted = "Cancelled" }
            save(value)
            if !disconnected { report = value }
            worker = nil
        }
    }
    func add(_ urls: [URL], source: Bool) {
        for url in urls {
            guard url.isFileURL, (try? url.resourceValues(forKeys:[.isDirectoryKey]).isDirectory) == true else {
                notice = "Folder unavailable · " + url.path
                continue
            }
            if source { job.sources.append(url.path) }
            else { job.destinations.append(url.path) }
        }
    }
    func pick(_ source: Bool) {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        if panel.runModal() == .OK { add(panel.urls,source:source) }
    }
}
