import CoreTransferable
import SwiftUI
import PhotosUI
import QuickLook
import AVFoundation
import UniformTypeIdentifiers

extension Library {
    var shelf: Shelf { book.notebook ?? Shelf() }
    func mediaURL(_ f: Media) -> URL {
        url.deletingLastPathComponent().appending(path:url.lastPathComponent+"-media",directoryHint:.isDirectory).appending(path:f.path)
    }
    func attach(_ source: URL, name: String) throws -> Media {
        let f = Media(name:name)
        let dest = mediaURL(f)
        let fm = FileManager.default
        try fm.createDirectory(at:dest.deletingLastPathComponent(),withIntermediateDirectories:true)
        do {
            try fm.copyItem(at:source,to:dest)
            try fm.setAttributes([.protectionKey:FileProtectionType.complete],ofItemAtPath:dest.path)
            return f
        } catch { try? fm.removeItem(at:dest); throw error }
    }
    func discard(_ files: [Media]) {
        for file in files where !shelf.notes.contains(where: { $0.files.contains(file) }) {
            try? FileManager.default.removeItem(at:mediaURL(file))
        }
    }
    func amend(_ update:(inout Shelf)->Void) throws {
        var value = shelf
        update(&value)
        try write { $0.notebook = value }
    }
}

struct Notebook: View {
    @EnvironmentObject var lib: Library
    @State private var folder: UUID?
    @State private var editing: Memo?
    @State private var query = ""
    @State private var name = ""
    @State private var folderDialog = false
    @State private var rename = false
    @State private var confirm = false
    @State private var error = ""
    var group: Folder? { lib.shelf.folders.first { $0.id == folder } }
    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text("Folders").font(.headline)
                Spacer()
                if let group {
                    Menu {
                        Button("Rename") { name = group.name; rename = true; folderDialog = true }
                        Button("Delete folder",role:.destructive) { confirm = true }
                    } label: { Image(systemName:"ellipsis.circle").padding(6) }.accessibilityLabel("Manage folder")
                }
                Button("New folder") { name = ""; rename = false; folderDialog = true }
            }
            ScrollView(.horizontal,showsIndicators:false) {
                HStack {
                    chip(nil,"All notes")
                    ForEach(lib.shelf.folders) { f in chip(f.id,f.name) }
                }
            }
            HStack {
                Image(systemName:"magnifyingglass")
                TextField("Search notes and files",text:$query)
                if !query.isEmpty { Button("Clear") { query = "" } }
            }.glass()
            if !error.isEmpty { Text(error).foregroundStyle(.orange) }
            let notes = lib.shelf.matching(folder,query)
            if notes.isEmpty { Text(query.isEmpty ? "Create a note with text, photos, videos or voice memos." : "No matching notes.").foregroundStyle(.secondary) }
            ForEach(notes) { note in
                Button { editing = note } label: {
                    VStack(alignment:.leading,spacing:7) {
                        HStack {
                            Text(lib.shelf.folders.first(where:{$0.id == note.folder})?.name ?? "Unfiled")
                            Spacer()
                            Text(note.updated.formatted(date:.abbreviated,time:.shortened))
                        }.font(.caption)
                        Text(note.label).font(.headline).foregroundStyle(.white).lineLimit(2)
                        if !note.title.isEmpty && !note.body.isEmpty { Text(note.body).lineLimit(3).foregroundStyle(.secondary) }
                        if !note.files.isEmpty { Label("\(note.files.count) attached",systemImage:"paperclip").font(.caption).foregroundStyle(mint) }
                    }.multilineTextAlignment(.leading).glass()
                }.accessibilityLabel(note.label)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for:.init("NewMemo"))) { _ in editing = Memo(folder:folder) }
        .sheet(item:$editing) { note in
            MemoEditor(note:note) { destination in folder = destination; query = "" }
        }
        .alert(rename ? "Rename folder" : "New folder",isPresented:$folderDialog) {
            TextField("Folder name",text:$name)
            Button("Cancel",role:.cancel) {}
            Button("Save") { saveFolder() }
        }
        .confirmationDialog("Move notes to Unfiled and delete this folder?",isPresented:$confirm,titleVisibility:.visible) {
            Button("Delete folder",role:.destructive) {
                guard let folder else { return }
                do { try lib.amend { $0.removeFolder(folder) }; self.folder = nil }
                catch { self.error = error.localizedDescription }
            }
        }
    }
    func chip(_ id: UUID?,_ title:String) -> some View {
        Button { folder = id; query = "" } label: {
            Label(title,systemImage:id == nil ? "square.stack" : "folder")
                .padding(.horizontal,13).padding(.vertical,10)
                .foregroundStyle(folder == id ? Color.black : lilac)
                .background(folder == id ? lilac : .white.opacity(0.08),in:Capsule())
        }.accessibilityLabel(title)
    }
    func saveFolder() {
        let title = name.trimmingCharacters(in:.whitespacesAndNewlines)
        let id = rename ? folder ?? UUID() : UUID()
        guard !title.isEmpty, !lib.shelf.folders.contains(where:{$0.id != id && $0.name.lowercased() == title.lowercased()}) else { error = "Choose a unique folder name."; return }
        do {
            try lib.amend { s in s.folders.removeAll { $0.id == id }; s.folders.append(Folder(id:id,name:title)) }
            folder = id; query = ""; error = ""
        } catch { self.error = error.localizedDescription }
    }
}

struct PickedMovie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType:.movie) { received in
            let target = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+"."+received.file.pathExtension)
            try FileManager.default.copyItem(at:received.file,to:target)
            return PickedMovie(url:target)
        }
    }
}

struct MemoEditor: View {
    @EnvironmentObject var lib: Library
    @Environment(\.dismiss) var dismiss
    @State var note: Memo
    let saved: (UUID?) -> Void
    @State private var added = [Media]()
    @State private var preview: URL?
    @State private var pickFiles = false
    @State private var selections = [PhotosPickerItem]()
    @State private var error = ""
    @State private var confirm = false
    @State private var busy = false
    @State private var recorder: AVAudioRecorder?
    @State private var pending: Task<Void,Never>?
    var original: Memo? { lib.shelf.notes.first { $0.id == note.id } }
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Folder",selection:$note.folder) {
                        Text("Unfiled").tag(nil as UUID?)
                        ForEach(lib.shelf.folders) { f in Text(f.name).tag(Optional(f.id)) }
                    }
                    TextField("Note title",text:$note.title)
                    TextEditor(text:$note.body).frame(minHeight:135).accessibilityLabel("Note text")
                }
                attachments
                if !error.isEmpty { Text(error).foregroundStyle(.orange) }
                if let original {
                    Text("Added "+original.created.formatted()).font(.caption)
                    Button("Delete note",role:.destructive) { confirm = true }
                }
            }
            .navigationTitle(original == nil ? "New note" : "Edit note").navigationBarTitleDisplayMode(.inline)
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("Cancel") { cancel() } }
                ToolbarItem(placement:.confirmationAction) {
                    Button("Save") { finish(false) }
                        .disabled(busy || recorder != nil || (note.files.isEmpty && (note.title+note.body).trimmingCharacters(in:.whitespacesAndNewlines).isEmpty))
                }
            }
            .confirmationDialog("Delete note and attachments?",isPresented:$confirm,titleVisibility:.visible) {
                Button("Delete",role:.destructive) { finish(true) }
            }
        }.interactiveDismissDisabled()
        .quickLookPreview($preview)
        .fileImporter(isPresented:$pickFiles,allowedContentTypes:[.image,.movie,.audio],allowsMultipleSelection:true) { result in
            do {
                for url in try result.get() {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    try attach(url,url.lastPathComponent)
                }
            } catch { self.error = error.localizedDescription }
        }
        .onChange(of:selections) {
            guard !selections.isEmpty else { return }
            let items = selections
            busy = true
            pending = Task { await importMedia(items); selections = []; busy = false }
        }
    }
    var attachments: some View {
        Section("Attachments") {
            PhotosPicker(selection:$selections,matching:.any(of:[.images,.videos])) {
                Label("Photos and videos",systemImage:"photo.on.rectangle")
            }.disabled(busy || recorder != nil)
            Button { pickFiles = true } label: { Label("Choose files",systemImage:"paperclip") }.disabled(busy || recorder != nil)
            Button { toggleVoice() } label: {
                Label(recorder != nil ? "Stop recording" : "Record audio",systemImage:recorder != nil ? "stop.circle.fill" : "mic.fill")
                    .foregroundStyle(recorder != nil ? Color.red : lilac)
            }.disabled(busy)
            if busy { ProgressView() }
            ForEach(note.files) { file in
                HStack {
                    Button { preview = lib.mediaURL(file) } label: { Label(file.name,systemImage:"paperclip").lineLimit(2) }
                    Spacer()
                    Button(role:.destructive) { note.files.removeAll { $0.id == file.id } } label: { Image(systemName:"minus.circle") }.accessibilityLabel("Remove "+file.name)
                }.buttonStyle(.borderless)
            }
        }
    }
    func attach(_ url: URL,_ name:String) throws {
        let file = try lib.attach(url,name:name)
        added.append(file)
        note.files.append(file)
    }
    func importMedia(_ items:[PhotosPickerItem]) async {
        for item in items {
            do {
                if item.supportedContentTypes.contains(where:{$0.conforms(to:.movie)}) {
                    guard let movie = try await item.loadTransferable(type:PickedMovie.self) else { throw CocoaError(.fileReadUnknown) }
                    defer { try? FileManager.default.removeItem(at:movie.url) }
                    try Task.checkCancellation()
                    try attach(movie.url,"Video \(note.files.count+1)."+movie.url.pathExtension)
                } else {
                    guard let data = try await item.loadTransferable(type:Data.self) else { throw CocoaError(.fileReadUnknown) }
                    try Task.checkCancellation()
                    let url = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString)
                    defer { try? FileManager.default.removeItem(at:url) }
                    try data.write(to:url,options:.completeFileProtection)
                    try attach(url,"Photo \(note.files.count+1)."+(item.supportedContentTypes.first?.preferredFilenameExtension ?? "jpg"))
                }
            } catch { self.error = error.localizedDescription }
        }
    }
    func stopVoice(save:Bool) {
        guard let recorder else { return }
        recorder.stop()
        self.recorder = nil
        try? AVAudioSession.sharedInstance().setActive(false,options:.notifyOthersOnDeactivation)
        defer { try? FileManager.default.removeItem(at:recorder.url) }
        if save {
            do { try attach(recorder.url,"Voice memo \(note.files.count+1).m4a") }
            catch { self.error = error.localizedDescription }
        }
    }
    func toggleVoice() {
        if recorder != nil { stopVoice(save:true); return }
        busy = true
        pending = Task {
            defer { busy = false }
            do {
                guard await AVAudioApplication.requestRecordPermission() else { throw CocoaError(.fileReadNoPermission) }
                try Task.checkCancellation()
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playAndRecord,options:[.defaultToSpeaker])
                try session.setActive(true)
                let target = FileManager.default.temporaryDirectory.appending(path:UUID().uuidString+".m4a")
                let rec = try AVAudioRecorder(url:target,settings:[AVFormatIDKey:kAudioFormatMPEG4AAC,AVSampleRateKey:44100,AVNumberOfChannelsKey:1])
                guard rec.record() else { throw CocoaError(.fileWriteUnknown) }
                recorder = rec
            } catch { try? AVAudioSession.sharedInstance().setActive(false); self.error = "Recording unavailable. Check microphone permission in Settings." }
        }
    }
    func cancel() {
        pending?.cancel()
        stopVoice(save:false)
        lib.discard(added)
        dismiss()
    }
    func finish(_ deleting:Bool) {
        do {
            let old = original?.files ?? []
            note.updated = .now
            if original == nil { note.created = note.updated }
            try lib.amend { s in
                if deleting { s.notes.removeAll { $0.id == note.id } }
                else { s.save(note) }
            }
            lib.discard(old+added)
            saved(note.folder)
            cancel()
        } catch { self.error = error.localizedDescription }
    }
}
