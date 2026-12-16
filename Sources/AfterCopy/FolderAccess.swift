import Foundation
import Security
import Verification

/// Keep ephemeral bookmarks in memory. Converting a path back to a URL loses
/// the sandbox extension. No authorization tokens are stored in history.
struct FolderAccess {
    private var selections = [Data:Data]()

    static var protectedBuild: Bool {
        guard let task = SecTaskCreateFromSelf(nil) else { return false }
        func enabled(_ key: String) -> Bool {
            SecTaskCopyValueForEntitlement(task, key as CFString, nil) as? Bool == true
        }
        return enabled("com.apple.security.app-sandbox")
            && enabled("com.apple.security.files.user-selected.read-only")
            && !enabled("com.apple.security.files.user-selected.read-write")
    }

    mutating func remember(_ url: URL) throws {
        selections[Data(url.path.utf8)] = try url.bookmarkData(options:[],includingResourceValuesForKeys:nil,relativeTo:nil)
    }

    mutating func remove(where affected: (String) -> Bool) {
        selections = selections.filter { !affected(String(decoding:$0.key,as:UTF8.self)) }
    }

    func withAccess<T>(to paths: [String], _ body: () -> T) -> T? {
        var active = [URL]()
        defer { for url in active.reversed() { url.stopAccessingSecurityScopedResource() } }
        for key in Set(paths.map({ Data($0.utf8) })) {
            var stale = false
            // Resolving an implicit bookmark starts the scope automatically.
            guard let data = selections[key],
                  let url = try? URL(resolvingBookmarkData:data,options:[.withoutUI,.withoutMounting],
                                     relativeTo:nil,bookmarkDataIsStale:&stale) else { return nil }
            active.append(url)
            guard !stale, Data(url.path.utf8) == key else { return nil }
        }
        return body()
    }
}
