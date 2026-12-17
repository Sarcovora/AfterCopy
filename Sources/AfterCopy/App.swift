import SwiftUI
import Verification

@main struct AfterCopy: App {
    @StateObject var session = Session()
    var body: some Scene {
        Window("AfterCopy",id:"main") {
            Workspace(model:session)
                .frame(minWidth:860,minHeight:570)
                .onAppear {
                    NSApplication.shared.setActivationPolicy(.regular)
                    NSApplication.shared.activate()
                }
        }.defaultSize(width:1050,height:700)
        .windowToolbarStyle(.unified)
        .commands {
            CommandGroup(replacing:.appSettings) {
                Button("Settings…") { session.page = .settings }
                    .keyboardShortcut(",",modifiers:.command)
                    .disabled(session.worker != nil)
            }
        }
    }
}

struct Workspace: View {
    @ObservedObject var model: Session
    let events = NSWorkspace.shared.notificationCenter
    var body: some View {
        NavigationSplitView {
            List(selection:$model.page) {
                Section("Verification") {
                    ForEach(Page.allCases.prefix(3),id:\.self) { page in
                        Label(page.rawValue,systemImage:page.icon).tag(page)
                    }
                }
                Section {
                    ForEach(Page.allCases.suffix(2),id:\.self) { page in
                        Label(page.rawValue,systemImage:page.icon).tag(page)
                    }
                }
            }.disabled(model.worker != nil).navigationSplitViewColumnWidth(195)
        } detail: {
            VStack(alignment:.leading,spacing:16) {
                if !model.notice.isEmpty {
                    HStack {
                        Label(model.notice,systemImage:"exclamationmark.triangle").foregroundStyle(.orange)
                        Spacer()
                        Button("Dismiss") { model.notice = "" }
                    }
                }
                if model.worker != nil {
                    VStack(spacing:18) {
                        if let total = model.total, total > 0, !model.stopping {
                            ProgressView(value: Double(model.completed), total: Double(total))
                                .frame(maxWidth: 260)
                                .accessibilityLabel(model.phase)
                            Text("\(model.completed.formatted()) / \(total.formatted()) files processed")
                                .monospacedDigit()
                        } else {
                            ProgressView()
                        }
                        Text(model.stopping ? "Stopping…" : model.phase).font(.headline)
                        if model.total == nil && model.completed > 0 && !model.stopping {
                            Text("\(model.completed.formatted()) entries scanned").monospacedDigit()
                        }
                        Text(model.started,style:.timer).monospacedDigit()
                        Button("Cancel") { model.cancelVerification() }
                            .keyboardShortcut(.cancelAction)
                            .disabled(model.stopping)
                    }.frame(maxWidth:.infinity,maxHeight:.infinity)
                } else if let report = model.report {
                    Review(model:model,report:report).id(report.id)
                } else {
                    switch model.page {
                    case .photo,.folder: Setup(model:model)
                    case .video: ContentUnavailableView("Coming Soon",systemImage:"film",description:Text("Use Folder Transfer to check video files today."))
                    case .history:
                        Text("Past checks · Files may have changed since verification.").foregroundStyle(.secondary)
                        List(model.history.sorted { $0.date > $1.date }) { item in
                            Button { model.report = item } label: {
                                VStack(alignment:.leading,spacing:5) {
                                    Text(item.date.formatted() + "   ·   " + item.job.mode.rawValue + "   ·   " + item.status).font(.headline)
                                    Text(item.job.sources.joined(separator:", ") + " → " + item.job.destinations.joined(separator:", ")).foregroundStyle(.secondary)
                                }.padding(.vertical,6)
                            }.buttonStyle(.plain)
                        }.overlay { if model.history.isEmpty { ContentUnavailableView("No past checks",systemImage:"clock") } }
                    case .settings: Preferences(model:model)
                    }
                }
            }.padding(24).navigationTitle(model.page.rawValue)
        }
        .onChange(of:model.page) { model.report = nil }
        .onReceive(events.publisher(for:NSWorkspace.didMountNotification)) { _ in model.refreshVolumes() }
        .onReceive(events.publisher(for:NSWorkspace.didUnmountNotification)) { model.unmount($0) }
    }
}

struct Setup: View {
    @ObservedObject var model: Session
    var body: some View {
        GeometryReader { viewport in
            ScrollView {
                // Fill the available height, but let expanded controls scroll
                // when the window is too short for the folder pickers.
                form.frame(minHeight: viewport.size.height, alignment: .top)
            }
        }
        .toolbar {
            ToolbarItem(placement:.primaryAction) {
                Button("Verify",systemImage:"checkmark.circle") { model.run(model.job) }
                    .labelStyle(.titleAndIcon)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(model.job.sources.isEmpty || model.job.destinations.isEmpty)
                    .help("Verify the selected folders without modifying files")
            }
        }
    }

    private var form: some View {
        VStack(alignment:.leading,spacing:18) {
            Text("Verify a transfer").font(.title.bold())
            Text("Choose the originals and their copies. AfterCopy leaves both folders untouched.").foregroundStyle(.secondary)
            HStack(spacing:14) {
                roots(true,$model.job.sources)
                roots(false,$model.job.destinations)
            }
            .frame(minHeight: 155)
            Picker("Verification",selection:$model.job.mode) {
                ForEach(Mode.allCases,id:\.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented)
            Text(model.job.mode.evidence).font(.callout).foregroundStyle(.secondary)
            Picker("Policy",selection:$model.job.policy) {
                ForEach(Policy.allCases,id:\.self) { Text($0.rawValue) }
            }.frame(maxWidth:350)
            Text(model.job.policy == .structure ? "Pair folders by row number. Relative file paths must match. Empty folders are ignored." :
                    model.job.policy == .exact ? "Same file counts on both sides. Folder layout may differ." : "Extra destination files are allowed. Folder layout may differ.").font(.callout).foregroundStyle(.secondary)
            DisclosureGroup("Scope · " + (model.job.photos ? "Selected photo extensions" : "All regular files") + (model.job.hidden ? " including hidden files" : " excluding hidden files")) {
                VStack(alignment:.leading) {
                    if model.job.photos { TextField("Extensions",text:$model.job.formats) }
                    Toggle("Include hidden entries",isOn:$model.job.hidden)
                    Toggle("Normalize Unicode names to NFC (case-sensitive)",isOn:$model.job.normalize)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }
    func roots(_ source: Bool,_ paths: Binding<[String]>) -> some View {
        GroupBox {
            VStack {
                HStack {
                    Label(source ? "Sources" : "Destinations",systemImage:source ? "sdcard" : "externaldrive").font(.headline)
                    Spacer()
                    if source && model.job.photos && !model.volumes.isEmpty {
                        Menu("Try DCIM") {
                            ForEach(model.volumes,id:\.self) { url in
                                Button(url.lastPathComponent) { model.pick(true,startingAt:url.appending(path:"DCIM",directoryHint:.isDirectory)) }
                            }
                        }.fixedSize()
                    }
                    if !source && !model.presets.isEmpty {
                        Menu("Presets") {
                            ForEach(model.presets,id:\.self) { path in
                                Button(path) { model.pick(false,startingAt:URL(fileURLWithPath:path,isDirectory:true)) }
                            }
                        }.fixedSize()
                    }
                    Button { model.pick(source) } label: { Image(systemName:"plus") }.accessibilityLabel(source ? "Add sources" : "Add destinations").help("Add folders")
                }
                if paths.wrappedValue.isEmpty {
                    Button { model.pick(source) } label: {
                        VStack(spacing:10) {
                            Image(systemName:source ? "folder.badge.plus" : "folder")
                                .font(.system(size:32,weight:.light)).foregroundStyle(Color.accentColor)
                            Text("Choose folders…").font(.headline)
                            Text("or drop them here").foregroundStyle(.secondary)
                        }.frame(maxWidth:.infinity,maxHeight:.infinity).contentShape(Rectangle())
                    }.buttonStyle(.plain)
                } else {
                ScrollView {
                    ForEach(paths.wrappedValue.indices,id:\.self) { index in
                        let path = paths.wrappedValue[index]
                        HStack {
                            Text("\(index+1)").foregroundStyle(.secondary)
                            Text(path).lineLimit(2).truncationMode(.middle).help(path)
                            Spacer()
                            if !source && !model.presets.contains(path) {
                                Button { model.presets.append(path) } label: { Image(systemName:"star") }.accessibilityLabel("Save destination preset").help("Save preset")
                            }
                            Button { paths.wrappedValue.remove(at:index) } label: { Image(systemName:"minus.circle") }.accessibilityLabel("Remove from selection").help("Remove from selection")
                        }.padding(6)
                    }
                }
                }
            }.padding(8).frame(minWidth:235,minHeight:85).contentShape(Rectangle())
                .dropDestination(for:URL.self) { urls,_ in model.add(urls,source:source); return true }
        }
    }
}
struct Preferences: View {
    @ObservedObject var model: Session
    @AppStorage("mode") var mode = Mode.quick
    @AppStorage("formats") var formats = Job().formats
    @AppStorage("hide") var hide = false
    var body: some View {
        Form {
            Section("Defaults") {
                Picker("Verification",selection:$mode) { ForEach(Mode.allCases,id:\.self) { Text($0.rawValue) } }
                TextField("Photo extensions",text:$formats)
                Toggle("Exclude hidden entries",isOn:$hide)
            }
            Section("Destination presets") {
                if model.presets.isEmpty { Text("Use the star beside a destination to save it.") }
                ForEach(model.presets,id:\.self) { path in
                    LabeledContent(path) { Button("Remove") { model.presets.removeAll { $0 == path } } }
                }
            }
        }.formStyle(.grouped)
        .onChange(of:mode) { model.photo.mode = mode; model.folder.mode = mode }
        .onChange(of:formats) { model.photo.formats = formats }
        .onChange(of:hide) { model.photo.hidden = !hide; model.folder.hidden = !hide }
    }
}
