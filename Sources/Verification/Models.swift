import Foundation

public enum Mode: String, Codable, CaseIterable {
    case quick = "Quick", metadata = "Metadata", full = "Full"
    public var evidence: String {
        switch self {
        case .quick: return "Name and size only · Contents unchecked"
        case .metadata: return "Name, size, capture time, camera model and dimensions · Partial evidence"
        case .full: return "Fresh SHA-256 · Reads file contents · Allows renames outside structure checks"
        }
    }
}
public enum Policy: String, Codable, CaseIterable {
    case superset = "Superset", exact = "Exact collection", structure = "Exact structure"
}
public struct Job: Codable {
    public var sources = [String](), destinations = [String]()
    public var mode = Mode.quick, policy = Policy.superset
    public var photos = true, hidden = true, normalize = false
    public var formats = "arw jpg jpeg heic heif png tif tiff dng cr2 cr3 nef raf rw2 orf webp"
    public var focus: [String]?
    public init() {}
}
public struct Entry: Codable, Hashable {
    public let path: String, relative: String, pair: Int, size: Int64
    let stamp: Stamp
    public var name: String { (path as NSString).lastPathComponent }
}
public enum State: String, Codable, CaseIterable {
    case missing, sizeMismatch = "size mismatch", ambiguous, different, unavailable, matched, extra, skipped, filtered, error
}
public struct Row: Codable, Identifiable {
    public var id = UUID()
    public let state: State, path: String, bytes: Int64, other: String?, detail: String
    public var excluded = false
    init(_ state: State, _ path: String, _ bytes: Int64 = 0, _ other: String? = nil, _ detail: String = "") {
        self.state = state
        self.path = path
        self.bytes = bytes
        self.other = other
        self.detail = detail
    }
    public var review: Bool { ![.matched,.extra,.filtered,.skipped,.error].contains(state) }
}
public struct Report: Codable, Identifiable {
    public var id = UUID()
    public let job: Job
    public var date = Date(), duration = 0.0, volumes = [String](), rows = [Row]()
    public var sourceCount = 0, destinationCount = 0
    public var sourceBytes: Int64 = 0, destinationBytes: Int64 = 0
    public var interrupted: String?
    public init(_ job: Job) { self.job = job }
    public var status: String {
        if let reason = interrupted { return "Incomplete · " + reason }
        if rows.contains(where: { $0.state == .error }) { return "Incomplete · Errors" }
        if job.focus != nil { return "Partial recheck" }
        if sourceCount == 0 { return "No eligible source files" }
        if rows.contains(where: { !$0.excluded && ($0.review || ($0.state == .extra && job.policy != .superset)) }) { return "Review needed" }
        if rows.contains(where: { $0.excluded || $0.state == .skipped }) { return "Limited · Exclusions or skips" }
        return "In-scope files matched · " + job.mode.rawValue
    }
}
