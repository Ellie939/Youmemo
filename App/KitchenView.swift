import SwiftUI
import AVFoundation

@main
struct YoumemoApp: App {
    @StateObject private var store = Store()
    @AppStorage("welcomed") var welcomed = false
    var body: some Scene {
        WindowGroup {
            Group {
                if welcomed {
                    HomeTabs()
                } else {
                    ZStack {
                        Color.paper.ignoresSafeArea()
                        VStack(spacing:20) {
                            Art(UIImage(named:"Umemoriilogo") == nil ? "bundled_Umemoriilogo" : "Umemoriilogo")
                                .aspectRatio(0.75,contentMode:.fit).frame(maxHeight:410).shadow(radius:6,y:6)
                            Text("Youmemo 好煮憶").font(.largeTitle.bold())
                            Text("Your recipes, your memories.").font(.subheadline)
                            Button { welcomed = true } label: { Text("走進小廚房").recipeButton() }
                        }.padding()
                    }
                }
            }.environmentObject(store).tint(.clay).preferredColorScheme(.light)
                .alert("儲存提醒",isPresented:Binding(get:{store.message != nil},set:{if !$0 {store.message = nil}})) {
                    Button("知道了") { store.message = nil }
                } message: { Text(store.message ?? "") }
        }
    }
}

private struct HomeTabs: View {
    enum Tab { case character, kitchen, create, recipes, memories }
    @State private var selected = Tab.kitchen
    @State private var draft: Recipe?

    var body: some View {
        TabView(selection: Binding(get: { selected }, set: { tab in
            if tab == .create { draft = Recipe() }
            else { selected = tab }
        })) {
            NavigationStack { CharacterEditor() }
                .tabItem { Label("角色", systemImage: "person.crop.circle") }.tag(Tab.character)
            NavigationStack { KitchenView { selected = .recipes } }
                .tabItem { Label("小廚房", systemImage: "house.fill") }.tag(Tab.kitchen)
            Color.clear.tabItem { Image(systemName: "plus.circle.fill").accessibilityLabel("新增食譜") }.tag(Tab.create)
            NavigationStack { CookbookView() }
                .tabItem { Label("食譜", systemImage: "book.closed.fill") }.tag(Tab.recipes)
            NavigationStack { JournalView() }
                .tabItem { Label("回憶", systemImage: "heart.fill") }.tag(Tab.memories)
        }
        .sheet(item: $draft) { recipe in
            RecipeEditor(recipe: recipe) { selected = .recipes }
        }
    }
}

struct Dialogue: View {
    var name:String
    var text:String
    var finished: (() -> Void)?
    @State private var visible = ""
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            Text(name).bold().foregroundStyle(Color.clay)
            Text(visible).frame(maxWidth:.infinity,alignment:.leading).frame(minHeight:50)
            Image(systemName:"chevron.down").frame(maxWidth:.infinity,alignment:.trailing)
        }.padding().background(Color.paper.opacity(0.97),in:RoundedRectangle(cornerRadius:18))
            .overlay(RoundedRectangle(cornerRadius:18).stroke(Color.ink.opacity(0.45)))
            .foregroundStyle(Color.ink).onTapGesture { visible = text; finished?() }
            .task(id:text) {
                visible = ""
                for ch in text {
                    if Task.isCancelled || visible == text { return }
                    visible.append(ch)
                    try? await Task.sleep(for:.milliseconds(52))
                }
                if !Task.isCancelled { finished?() }
            }
    }
}

struct KitchenScene: View {
    var person: Profile?
    @EnvironmentObject var store: Store
    var body: some View {
        GeometryReader { g in
            let w = max(g.size.width,g.size.height*1206/2622)
            let h = w*2622/1206
            ZStack {
                Image(UIImage(named:"kitchen_scene_b1") == nil ? "kitchen_background" : "kitchen_scene_b1").resizable()
                CharacterView(p:person ?? store.book.profile,interactive:true)
                    .frame(width:w*0.73,height:w*0.73).offset(y:h*0.036)
                Image(UIImage(named:"kitchen_scene_b2") == nil ? "kitchen_foreground" : "kitchen_scene_b2").resizable().allowsHitTesting(false)
            }.frame(width:w,height:h).position(x:g.size.width/2,y:g.size.height/2)
        }.clipped()
    }
}

enum Shelf: String, Identifiable, CaseIterable {
    case drawer = "抽屜", cabinet = "櫥櫃", fridge = "冰箱"
    var id:String { rawValue }
    var key:String {
        switch self { case .drawer:return "drawer_open";case .cabinet:return "cupboard_scene";case .fridge:return "refrigerator_scene" }
    }
    var image:UIImage? {
        if let pic = UIImage(named:key) ?? UIImage(named:"bundled_"+key) { return pic }
        guard let cg = UIImage(named:"storage")?.cgImage else {return nil}
        let rect:CGRect
        switch self {
        case .drawer: rect = CGRect(x:5,y:12,width:680,height:525)
        case .cabinet: rect = CGRect(x:5,y:560,width:680,height:550)
        case .fridge: rect = CGRect(x:701,y:10,width:700,height:1100)
        }
        guard let cropped = cg.cropping(to:rect) else { return nil }
        return UIImage(cgImage:cropped)
    }
}
struct KitchenView: View {
    @EnvironmentObject var store:Store
    @State private var visible = false
    @State private var editingChat = false
    @State private var currentClips: [UUID] = []
    @StateObject private var audio = ConversationAudio()
    @State private var thread = UUID()
    @State private var round = 0
    @State private var completed = false
    @State private var response: String?
    let openRecipes: () -> Void
    @AppStorage("sound") var sound = true
    var body: some View {
        ZStack {
            KitchenScene().ignoresSafeArea()
            VStack {
                HStack {
                    Menu {
                        ForEach(Array(store.book.people.enumerated()),id:\.offset) { i, person in
                            Button(person.name) { store.book.activate(i) }
                        }
                    } label: { Label(store.book.profile.name,systemImage:"person.crop.circle") }
                    Spacer()
                    Button("對話",systemImage:"bubble.left.and.pencil") {
                        audio.stop()
                        editingChat = true
                    }
                    Button { sound.toggle() } label: { Image(systemName:sound ? "speaker.wave.2.fill" : "speaker.slash") }
                }.padding().background(.thinMaterial,in:Capsule())
                Spacer()
                let profile = store.book.profile
                let chats = profile.conversation
                Dialogue(name:profile.name,text:response ?? profile.greeting ?? defaultGreeting) {
                    completed = true
                }.id(round).id(thread)
                HStack {
                    if chats.indices.contains(round) {
                        let chat = chats[round]
                        Button(chat.first) { advance(chat.a,[chat.firstClip,chat.aClip]) }
                        if chat.hasAlternative {
                            Button(chat.second) { advance(chat.b,[chat.secondClip,chat.bClip]) }
                        }
                    } else {
                        Button("再聊一下") { restart() }
                        Button("推薦一道菜") {
                            audio.stop()
                            currentClips = []
                            let name = store.book.recipes.randomElement()?.title
                            response = name.map { "今天一起做「\($0)」吧！" } ?? "一起寫下第一道菜吧！"
                        }
                    }
                }.font(.subheadline.bold()).buttonStyle(.bordered)
                    .padding(4).background(Color.paper,in:RoundedRectangle(cornerRadius:18))
                    .opacity(completed ? 1 : 0).disabled(!completed)
                Button(action: openRecipes) { Text("翻開食譜").recipeButton() }
            }.padding()
        }
        .sheet(isPresented:$editingChat) { ConversationEditor(profile:store.book.profile) }
        .onChange(of:store.book.profile) { restart() }
        .onChange(of:sound) {
            if !sound { audio.stop() }
            else if response == nil { playGreeting() }
            else { audio.play(currentClips) }
        }
        .onAppear { visible = true; if response == nil { playGreeting() } }
        .onDisappear { visible = false; audio.stop() }
    }

    private func playGreeting() {
        audio.stop()
        if visible && sound, let clip = store.book.profile.greetingClip { audio.play([clip]) }
    }
    private func advance(_ text:String,_ clips:[UUID?]) {
        currentClips = clips.compactMap { $0 }
        if sound { audio.play(currentClips) }
        completed = false
        response = text
        round += 1
    }
    private func restart() {
        currentClips = []
        playGreeting()
        thread = UUID()
        completed = false
        response = nil
        round = 0
    }
}

private let defaultGreeting = "回來啦！聞到香味了嗎？今天想聊點什麼？"

@MainActor
private final class ConversationAudio: NSObject, ObservableObject, AVAudioPlayerDelegate {
    @Published var recording: UUID?
    @Published var message: String?
    @Published var playing: UUID?
    @Published var level: Float = 0
    @Published var heardInput = false
    private var meter: Task<Void,Never>?
    private var player: AVAudioPlayer?
    private var queue: [UUID] = []
    private var silentMessage:String {
        #if targetEnvironment(simulator)
        return "這段錄音沒有收到聲音。請檢查模擬器的音訊輸入和 Mac 的麥克風權限，再重新錄製。"
        #else
        return "這段錄音沒有收到聲音。請檢查麥克風，確認說話時音量條有動再重錄。"
        #endif
    }
    private var recorder: AVAudioRecorder?
    private var draftFiles = Set<UUID>()
    private var current: UUID?
    private let session = AVAudioSession.sharedInstance()

    private func url(_ id:UUID) -> URL {
        URL.documentsDirectory.appendingPathComponent("chat-" + id.uuidString + ".m4a")
    }
    func play(_ clips:[UUID]) {
        guard recording == nil else { return }
        stop()
        queue = clips
        playNext()
    }
    private func playNext() {
        while !queue.isEmpty {
            let id = queue.removeFirst()
            do {
                guard try RecordingCheck.hasSignal(url(id)) else {
                    message = silentMessage
                    continue
                }
                let next = try AVAudioPlayer(contentsOf:url(id))
                try session.setCategory(.playback,mode:.default,options:.mixWithOthers)
                try session.setActive(true)
                next.delegate = self
                player = next
                if next.prepareToPlay(), next.play() {
                    playing = id
                    return
                }
                message = "無法開始播放，請檢查音訊輸出裝置。"
            } catch {
                message = "錄音檔無法讀取或播放，請檢查音訊裝置或重新錄音。"
            }
        }
        releasePlayer()
    }
    nonisolated func audioPlayerDidFinishPlaying(_ player:AVAudioPlayer,successfully flag:Bool) {
        Task { @MainActor [weak self] in
            guard let self, self.player === player else { return }
            if !flag { self.message = "錄音播放中斷，請再試一次。" }
            self.playNext()
        }
    }
    private func releasePlayer() {
        player?.stop()
        if player != nil { try? session.setActive(false,options:.notifyOthersOnDeactivation) }
        player = nil
        playing = nil
    }
    func stop() {
        message = nil
        queue.removeAll()
        releasePlayer()
    }
    func begin(_ field:UUID) async {
        guard recording == nil else { return }
        stop()
        level = 0
        heardInput = false
        recording = field
        let granted = await AVAudioApplication.requestRecordPermission()
        guard recording == field else { return }
        guard granted else {
            recording = nil
            message = "如要錄音，請在「設定」中允許 Youmemo 好煮憶 使用麥克風。仍可儲存文字對話。"
            return
        }
        do {
            try session.setCategory(.playAndRecord,mode:.default,options:.defaultToSpeaker)
            try session.setActive(true)
            let id = UUID()
            draftFiles.insert(id)
            let rec = try AVAudioRecorder(url:url(id),settings:[
                AVFormatIDKey:kAudioFormatMPEG4AAC, AVSampleRateKey:44100,
                AVNumberOfChannelsKey:1, AVEncoderBitRateKey:64000
            ])
            rec.isMeteringEnabled = true
            guard rec.prepareToRecord(), rec.record() else { throw CocoaError(.fileWriteUnknown) }
            current = id
            recorder = rec
            meter = Task { [weak self] in
                while !Task.isCancelled && rec.isRecording {
                    rec.updateMeters()
                    let peak = rec.peakPower(forChannel:0)
                    self?.level = max(0,min(1,(peak+65)/65))
                    if peak > -65 { self?.heardInput = true }
                    try? await Task.sleep(for:.milliseconds(80))
                }
            }
        } catch {
            _ = finish()
            message = "無法開始錄音，請檢查麥克風與儲存空間。"
        }
    }
    func finish() -> UUID? {
        guard recording != nil else { return nil }
        meter?.cancel()
        meter = nil
        let id = current
        recorder?.stop()
        recorder = nil
        current = nil
        recording = nil
        try? session.setActive(false,options:.notifyOthersOnDeactivation)
        guard let id else { return nil }
        guard (try? RecordingCheck.hasSignal(url(id))) == true else {
            message = silentMessage
            return nil
        }
        return id
    }
    func discard(_ files:Set<UUID>) {
        for id in files { try? FileManager.default.removeItem(at:url(id)) }
    }
    func close(keeping clips:Set<UUID>) {
        stop()
        _ = finish()
        discard(draftFiles.subtracting(clips))
        draftFiles.removeAll()
    }
}

enum RecordingCheck {
    static func hasSignal(_ url:URL) throws -> Bool {
        let file = try AVAudioFile(forReading:url)
        guard let buffer = AVAudioPCMBuffer(pcmFormat:file.processingFormat,frameCapacity:4096) else { return false }
        while file.framePosition < file.length {
            try file.read(into:buffer)
            guard buffer.frameLength > 0, let channels = buffer.floatChannelData else { break }
            for channel in 0..<Int(buffer.format.channelCount) {
                let samples = UnsafeBufferPointer(start:channels[channel],count:Int(buffer.frameLength))
                if samples.contains(where:{ abs($0) > 0.0001 }) { return true }
            }
        }
        return false
    }
}

private struct VoiceLine:View {
    let title:String
    @Binding var text:String
    @Binding var clip:UUID?
    @ObservedObject var audio:ConversationAudio
    @State private var field = UUID()
    @Environment(\.scenePhase) private var scenePhase
    private var active:Bool { audio.recording == field }
    var body:some View {
        VStack(alignment:.leading,spacing:6) {
            HStack {
                Text(title).font(.subheadline.bold())
                Spacer()
                if let clip, !active {
                    let playing = audio.playing == clip
                    Button(playing ? "停止" : "試聽",systemImage:playing ? "stop.circle.fill" : "play.circle.fill") {
                        if playing { audio.stop() } else { audio.play([clip]) }
                    }.font(.subheadline)
                    Button("移除錄音",systemImage:"trash") {
                        audio.stop()
                        self.clip = nil
                    }.labelStyle(.iconOnly)
                }
                Button(active ? "停止錄音" : (clip == nil ? "錄音" : "重錄"),
                       systemImage:active ? "stop.circle.fill" : "mic.fill") {
                    if active { end() }
                    else { Task { await audio.begin(field) } }
                }.foregroundStyle(active ? Color.red : Color.clay)
            }.disabled(audio.recording != nil && !active)
            if active {
                ProgressView(value:Double(audio.level)).tint(audio.heardInput ? .green : .orange)
                Text(audio.heardInput ? "已收到聲音" : "請說話，確認音量條有動。").font(.caption)
            }
            TextField(title,text:$text,axis:.vertical).textFieldStyle(.roundedBorder)
        }.onChange(of:scenePhase) { if scenePhase == .background && active { end() } }
    }
    private func end() {
        if let id = audio.finish() { clip = id }
    }
}

struct ConversationEditor: View {
    @EnvironmentObject private var store: Store
    @Environment(\.dismiss) private var dismiss
    @StateObject private var audio = ConversationAudio()
    @State private var greeting:String
    @State private var greetingClip:UUID?
    @State private var rounds:[ChatRound]
    @State private var saved = Set<UUID>()
    init(profile:Profile) {
        _greeting = State(initialValue:profile.greeting ?? defaultGreeting)
        _greetingClip = State(initialValue:profile.greetingClip)
        _rounds = State(initialValue:profile.conversation)
    }
    private var invalid:Int? { rounds.firstIndex { !$0.valid } }
    var body: some View {
        NavigationStack {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment:.leading,spacing:16) {
                        HStack {
                            Portrait(profile:store.book.profile).frame(width:58,height:58)
                            Text("和" + store.book.profile.name + "的對話").font(.title3.bold())
                        }
                        Text("每輪寫下你說的話和角色的回答。想讓對話有選擇，可以再填第二組。錄音只存在這台裝置。").font(.subheadline)
                        VoiceLine(title:"角色開場白",text:$greeting,clip:$greetingClip,audio:audio)
                            .padding().background(.white.opacity(0.75),in:RoundedRectangle(cornerRadius:18))
                        HStack {
                            Text("對話內容").font(.headline)
                            Spacer()
                            Menu("快速設定") {
                                Button("從一輪空白對話開始") { rounds = [ChatRound("","","","")] }
                                Button("使用範例五輪") { rounds = Profile().conversation }
                            }.disabled(audio.recording != nil)
                        }
                        ForEach(rounds.indices,id:\.self) { i in
                            roundCard(i).id(i)
                        }
                        Button("新增一輪對話",systemImage:"plus.circle.fill") {
                            rounds.append(ChatRound("","","",""))
                            Task { @MainActor in
                                await Task.yield()
                                reader.scrollTo(rounds.count-1,anchor:.top)
                            }
                        }.disabled(audio.recording != nil)
                        if let invalid { Text("第 \(invalid+1) 輪的台詞和回答要成對填寫。").font(.caption) }
                    }.padding()
                }.scrollDismissesKeyboard(.interactively)
            }.background(Color.paper).navigationTitle("小廚房對話").navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement:.cancellationAction) { Button("取消") { dismiss() } }
                    ToolbarItem(placement:.confirmationAction) {
                        Button("儲存",action:save).disabled(invalid != nil || audio.recording != nil)
                    }
                }
        }.interactiveDismissDisabled(audio.recording != nil)
            .alert("錄音提醒",isPresented:Binding(get:{audio.message != nil},set:{ if !$0 { audio.message = nil } })) {
                Button("知道了") { audio.message = nil }
            } message: { Text(audio.message ?? "") }
            .onDisappear { audio.close(keeping:saved) }
    }
    private func roundCard(_ i:Int) -> some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Text("第 \(i+1) 輪").font(.headline).foregroundStyle(Color.clay)
                Spacer()
                Button("刪除此輪",systemImage:"trash") { rounds.remove(at:i) }
                    .disabled(audio.recording != nil).font(.caption)
            }
            VoiceLine(title:"我說・選項一",text:$rounds[i].first,clip:$rounds[i].firstClip,audio:audio)
            VoiceLine(title:"角色回答",text:$rounds[i].a,clip:$rounds[i].aClip,audio:audio)
            Divider()
            VoiceLine(title:"我說・選項二（選填）",text:$rounds[i].second,clip:$rounds[i].secondClip,audio:audio)
            VoiceLine(title:"角色回答",text:$rounds[i].b,clip:$rounds[i].bClip,audio:audio)
        }.padding().background(.white.opacity(0.75),in:RoundedRectangle(cornerRadius:18))
    }
    private func save() {
        var profile = store.book.profile
        let clean = greeting.trimmingCharacters(in:.whitespacesAndNewlines)
        profile.greeting = clean.isEmpty || clean == defaultGreeting ? nil : clean
        profile.greetingClip = greetingClip
        profile.chats = rounds
        let previous = store.book.profile.clipIDs
        saved = profile.clipIDs
        audio.stop()
        store.book.profile = profile
        if store.message == nil {
            let retained = Set(store.book.people.flatMap { $0.clipIDs })
            audio.discard(previous.subtracting(retained))
        }
        dismiss()
    }
}
