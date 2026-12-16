import SwiftUI
import Verification
import ImageIO

struct Review: View {
    @ObservedObject var model: Session
    let report: Report
    @SwiftUI.State private var selection = Set<UUID>()
    @SwiftUI.State private var filter = "Review"
    @SwiftUI.State private var preview: Row?
    var historical: Bool { model.page == .history }
    var unresolved: [Row] { report.rows.filter { $0.review && !$0.excluded } }
    var selected: [Row] { report.rows.filter { selection.contains($0.id) } }
    func visible(_ row: Row) -> Bool {
        switch filter {
        case "All": return true
        case "Review": return row.review && !row.excluded || [.error,.skipped].contains(row.state) || (row.state == .extra && report.job.policy != .superset)
        case "Excluded": return row.excluded
        default: return row.state.rawValue == filter
        }
    }
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            summary
            controls
            results
            tools
        }
        .toolbar {
            ToolbarItem(placement:.navigation) {
                Button(historical ? "History" : "Setup",systemImage:"chevron.left") { model.report = nil }
                    .help(historical ? "Back to history" : "Back to setup")
            }
            ToolbarItemGroup(placement:.primaryAction) { actions }
        }
        .sheet(item:$preview) { Preview(row:$0,access:model.access,roots:report.job.sources) }
    }
    @ViewBuilder var actions: some View {
                Button("Export JSON",systemImage:"square.and.arrow.up") { export() }.help("Create a new JSON report in AfterCopy and reveal it in Finder")
                if !historical {
                    if report.job.mode != .full {
                        Button("Run Full") { model.job.mode = .full; model.run(model.job) }
                    }
                    Button("Recheck unresolved") {
                        var input = report.job
                        input.focus = unresolved.map(\.path)
                        model.run(input)
                    }.disabled(unresolved.isEmpty || report.interrupted != nil)
                    Button("Fresh scan") { model.run(model.job) }.buttonStyle(.borderedProminent)
                }
    }
    @ViewBuilder var summary: some View {
            if historical { Label("Historical record · " + report.date.formatted(),systemImage:"clock").foregroundStyle(.orange) }
            Text(report.status).font(.title.bold()).textSelection(.enabled)
            Text(report.job.mode.rawValue + " · " + report.job.policy.rawValue + " · " + report.job.mode.evidence)
            if report.job.focus != nil { Text("Rechecked unresolved paths only. Totals cover the entire scan. Run a fresh scan for a complete result.").foregroundStyle(.orange) }
            HStack {
                Text("\(report.sourceCount) sources · \(report.sourceBytes.formatted(.byteCount(style:.file)))")
                Spacer()
                Text("\(report.destinationCount) destinations · \(report.destinationBytes.formatted(.byteCount(style:.file)))")
                Spacer()
                Text("\(report.duration, specifier:"%.2f") s")
            }.foregroundStyle(.secondary)
            DisclosureGroup("Folders and scope") {
                ScrollView {
                    Text(scope)
                        .textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading)
                }.frame(maxHeight:100)
            }
    }
    @ViewBuilder var results: some View {
            List(report.rows.filter(visible),selection:$selection) { row in
                HStack {
                    Text(row.excluded ? "Excluded" : row.state.rawValue.capitalized)
                        .foregroundStyle(row.state == .error ? Color.red : row.review ? Color.orange : Color.secondary).frame(width:110,alignment:.leading)
                    VStack(alignment:.leading,spacing:3) {
                        Text(row.path).lineLimit(1).truncationMode(.middle).help(row.path)
                        if let other = row.other { Text("→ " + other).lineLimit(1).truncationMode(.middle).foregroundStyle(.secondary).help(other) }
                        if !row.detail.isEmpty { Text(row.detail).font(.caption) }
                    }
                    Spacer()
                    Text(row.bytes.formatted(.byteCount(style:.file))).monospacedDigit().help("\(row.bytes) bytes")
                }.padding(.vertical,3).tag(row.id)
            }.onChange(of:filter) { selection.removeAll() }
            .overlay { if !report.rows.contains(where:visible) { Text("No entries in this view").foregroundStyle(.secondary) } }
    }
    @ViewBuilder var tools: some View {
            HStack {
                Text("\(selection.count) selected")
                Spacer()
                if !historical {
                    Button("Exclude") { exclude(true) }.disabled(!selected.contains { $0.review && !$0.excluded })
                    Button("Undo exclusion") { exclude(false) }.disabled(!selected.contains { $0.excluded })
                    Button("Reveal") {
                        NSWorkspace.shared.activateFileViewerSelecting(selected.map { URL(fileURLWithPath:$0.path) })
                    }.disabled(selection.isEmpty)
                    if report.job.photos {
                        Button("Preview") { preview = selected.first }.keyboardShortcut(.space,modifiers:[])
                            .disabled(selection.count != 1 || selected.first?.review != true)
                    }
                }
            }
    }
    var scope: String {
        let j = report.job
        var lines = j.sources
        lines.append("→")
        lines += j.destinations
        lines += report.volumes
        lines.append(j.photos ? j.formats : "All regular files")
        lines.append(j.hidden ? "Including hidden" : "Hidden filtered")
        lines.append(j.normalize ? "Unicode NFC" : "Literal names")
        return lines.joined(separator:"\n")
    }
    var controls: some View {
        let counts = Dictionary(grouping:report.rows,by: \.state).mapValues(\.count)
        let excluded = report.rows.filter(\.excluded).count
        return HStack {
            Picker("Show",selection:$filter) {
                Text("Review").tag("Review")
                Text("All (\(report.rows.count))").tag("All")
                Text("Excluded (\(excluded))").tag("Excluded")
                ForEach(Verification.State.allCases,id:\.self) { state in
                    Text("\(state.rawValue.capitalized) (\(counts[state,default:0]))").tag(state.rawValue)
                }
            }.frame(width:220)
            Spacer()
            Text("\(counts[.matched,default:0]) matched · \(unresolved.count) unresolved · \(counts[.extra,default:0]) extra · \(counts[.filtered,default:0]) filtered · \(excluded) excluded").font(.callout)
        }
    }
    func exclude(_ value: Bool) {
        var copy = report
        for i in copy.rows.indices where selection.contains(copy.rows[i].id) && copy.rows[i].review {
            copy.rows[i].excluded = value
        }
        model.report = copy
        model.save(copy)
        selection.removeAll()
    }
    func export() {
        do {
            let directory = URL.applicationSupportDirectory.appending(path:"AfterCopy/Exports")
            try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true)
            let url = directory.appending(path:"AfterCopy-\(UUID().uuidString).json")
            try JSONEncoder().encode(report).write(to:url,options:.withoutOverwriting)
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch { model.notice = "Export failed · " + error.localizedDescription }
    }
}

private struct Preview: View {
    let row: Row
    let access: FolderAccess
    let roots: [String]
    @Environment(\.dismiss) var dismiss
    @SwiftUI.State var image: CGImage?
    @SwiftUI.State var time = ""
    @SwiftUI.State var loading = true
    var body: some View {
        VStack {
            Text(row.path).lineLimit(1).truncationMode(.middle)
            if loading { ProgressView().frame(maxHeight:.infinity) }
            else if let image { Image(decorative:image,scale:1).resizable().scaledToFit().frame(maxHeight:.infinity) }
            else { ContentUnavailableView("No embedded preview",systemImage:"photo") }
            HStack {
                Text(time.isEmpty ? "Capture time unavailable" : time)
                Spacer()
                Button("Reveal in Finder") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath:row.path)]) }
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
        }.padding().frame(width:720,height:520)
        .task {
            let output = await Task.detached { [path = row.path] in
                access.withAccess(to:roots) { embeddedPreview(path) } ?? (nil,"Folder access expired")
            }.value
            (image,time) = output
            loading = false
        }
    }
}
