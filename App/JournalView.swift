import SwiftUI
import Photos

private enum JournalArt {
    static let papers = ["橘子條紋","粉紅波浪","抹茶蝴蝶結","黑糖圓點","晴空雛菊","草莓縫線","星月薰衣草","拿鐵早餐"]
    static let stickers = [
        ("onigiri","小飯糰"),("egg","荷包蛋"),("tomato","番茄"),("toast","奶油吐司"),
        ("bun","熱包子"),("ramen","拉麵"),("pot","小紅鍋"),("mitt","隔熱手套"),
        ("cake","草莓蛋糕"),("pudding","焦糖布丁"),("tea","珍珠奶茶"),("strawberry","草莓"),
        ("hearts","愛心"),("star","星星"),("cat","碗裡的小貓"),("ribbon","蝴蝶結")
    ]
    static func title(_ item:Sticker) -> String {
        if let id = item.decoration { return stickers.first { $0.0 == id }?.1 ?? "裝飾貼紙" }
        return item.caption ?? item.dish?.title ?? item.profile.name
    }
}

private struct Paper: View {
    let number: Int
    var body: some View {
        let key = "script_book\(number)_b1"
        Image(UIImage(named:key) == nil ? "journal_page" : key).resizable()
    }
}

private struct DishSticker: View {
    let recipe: Recipe
    var body: some View {
        CookingArt(recipe:recipe,stage:.serve,beat:0,complete:true,
                   plated:recipe.style == .salad ? recipe.ingredients.map(\.food) : [],
                   showScene:false)
            .scaleEffect(1.22)
            .accessibilityLabel(recipe.title)
    }
}

private struct ScrapPage: View {
    @State private var dragStart: CGPoint?
    let entry: MemoryEntry
    var move: ((UUID,Double,Double) -> Void)?
    var edit: ((Sticker) -> Void)?

    @ViewBuilder private func art(_ sticker:Sticker, width:CGFloat) -> some View {
        if let id = sticker.decoration {
            Image("journal_deco_" + id).resizable().scaledToFit()
                .frame(width:width*0.23,height:width*0.23)
                .accessibilityLabel(JournalArt.title(sticker))
        } else if let caption = sticker.caption {
            Text(caption).font(.system(size:width*0.052,weight:.bold,design:.rounded))
                .multilineTextAlignment(.center).foregroundStyle(Color.clay)
                .lineLimit(3).minimumScaleFactor(0.65)
                .padding(8).background(Color.paper.opacity(0.94),in:RoundedRectangle(cornerRadius:12))
                .frame(maxWidth:width*0.54)
        } else if let dish = sticker.dish {
            DishSticker(recipe:dish).frame(width:width*0.4,height:width*0.32)
        } else if sticker.portrait == true {
            Portrait(profile:sticker.profile).frame(width:width*0.3,height:width*0.3)
        } else {
            CharacterView(p:sticker.profile,pose:sticker.pose).frame(width:width*0.38,height:width*0.38)
        }
    }

    var body: some View {
        Paper(number:entry.paper ?? 1).aspectRatio(0.71,contentMode:.fit)
            .overlay {
                GeometryReader { g in
                    let w = g.size.width
                    let h = g.size.height
                    if let data = entry.photo, let image = UIImage(data:data) {
                        Image(uiImage:image).resizable().scaledToFit()
                            .frame(width:w*0.76,height:h*0.56)
                            .padding(6).background(.white)
                            .shadow(color:.brown.opacity(0.18),radius:4,y:4)
                            .overlay(alignment:.top) {
                                Image("journal_tape").resizable().scaledToFit().frame(width:w*0.34).offset(y:-w*0.17)
                            }
                            .rotationEffect(.degrees(-3)).position(x:w/2,y:h*0.4)
                    } else if !entry.note.isEmpty {
                        Text(entry.note).font(.body).lineSpacing(6)
                            .foregroundStyle(Color.ink)
                            .frame(width:w*0.66,height:h*0.42,alignment:.topLeading)
                            .padding(8).background(Color.paper.opacity(0.85),in:RoundedRectangle(cornerRadius:10))
                            .position(x:w/2,y:h*0.41)
                    } else if entry.stickers?.isEmpty != false {
                        Image("journal_stamp").resizable().scaledToFit().frame(width:w*0.45)
                            .rotationEffect(.degrees(-10)).position(x:w/2,y:h*0.4)
                    }
                    VStack(spacing:4) {
                        Text(entry.title).font(.headline).lineLimit(2)
                        Text(entry.date,style:.date).font(.caption)
                    }.foregroundStyle(Color.ink).padding(10)
                        .background(Color.paper.opacity(0.92),in:RoundedRectangle(cornerRadius:12))
                        .frame(width:w*0.8).position(x:w/2,y:h*0.84)
                    ForEach(entry.stickers ?? []) { sticker in
                        let x = w * sticker.x
                        let y = h * sticker.y
                        art(sticker,width:w * (sticker.size ?? 1))
                            .shadow(color:.white,radius:2).shadow(color:.brown.opacity(0.22),radius:2,y:3)
                            .overlay(Color.clear.contentShape(Rectangle()))
                            .onTapGesture { edit?(sticker) }
                            .highPriorityGesture(DragGesture(coordinateSpace:.named("page")).onChanged { drag in
                                let start = dragStart ?? CGPoint(x:x,y:y)
                                dragStart = start
                                move?(sticker.id,(start.x + drag.translation.width)/w,
                                      (start.y + drag.translation.height)/h)
                            }.onEnded { _ in dragStart = nil },including:move == nil ? .none : .all)
                            .allowsHitTesting(move != nil)
                            .position(x:x,y:y)
                    }
                }.coordinateSpace(name:"page")
            }.clipShape(RoundedRectangle(cornerRadius:12)).contentShape(Rectangle())
            .shadow(color:.brown.opacity(0.14),radius:6,y:4)
    }
}

private struct StoryPreview: View {
    let entry: MemoryEntry
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var image: UIImage?
    @State private var saving = false
    @State private var saved = false
    @State private var message: String?

    var body: some View {
        NavigationStack {
            VStack(spacing:14) {
                if let image {
                    let picture = Image(uiImage:image)
                    picture.resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius:14))
                        .shadow(color:.brown.opacity(0.18),radius:5,y:3)
                        .accessibilityLabel("限時動態預覽，" + entry.title)
                    Text(saved ? "已存到相簿。新增 IG 限時動態時，選取剛存的圖片即可。" : "確認預覽後存到相簿，就能在 IG 限時動態中選取這張圖。")
                            .font(.subheadline).multilineTextAlignment(.center)
                        if saved {
                            Button("開啟 Instagram") {
                                if let url = URL(string:"instagram://app") {
                                    openURL(url) { ok in
                                        if !ok { message = "圖片已存到相簿。這台裝置無法開啟 Instagram，可稍後再分享。" }
                                    }
                                }
                            }.buttonStyle(.bordered)
                        }
                    VStack(spacing:12) {
                        Button(saved ? "已存入相簿" : (saving ? "正在儲存…" : "儲存到相簿"),systemImage:saved ? "checkmark" : "square.and.arrow.down") {
                            saving = true
                            Task { await save(image) }
                        }.recipeButton().disabled(saving || saved)
                        ShareLink(item:picture,preview:SharePreview("好煮憶",image:picture)) {
                            Label("其他分享",systemImage:"square.and.arrow.up")
                        }
                    }.font(.subheadline.bold())
                } else {
                    ContentUnavailableView("無法產生圖片",systemImage:"photo",description:Text("請關閉預覽後重試。"))
                }
            }.padding().frame(maxWidth:.infinity,maxHeight:.infinity)
                .background(Color.paper).navigationTitle("限動預覽").navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("完成") { dismiss() } }
                .onAppear { if image == nil { image = Self.render(entry) } }
                .alert("分享提醒",isPresented:Binding(get:{message != nil},set:{if !$0 {message = nil}})) {
                    Button("知道了") { message = nil }
                } message: { Text(message ?? "") }
        }
    }

    @MainActor static func render(_ entry: MemoryEntry) -> UIImage? {
        let canvas = ZStack {
            Color.paper
            ScrapPage(entry:entry).frame(width:332,height:332/0.71)
            if entry.photo != nil && !entry.note.isEmpty {
                Text(entry.note).font(.subheadline).foregroundStyle(Color.ink)
                    .multilineTextAlignment(.center).lineLimit(2).frame(width:312)
                    .offset(y:261)
            }
        }.frame(width:360,height:640).environment(\.colorScheme,.light)
            .environment(\.dynamicTypeSize,.large)
        let renderer = ImageRenderer(content:canvas)
        renderer.scale = 3
        return renderer.uiImage
    }

    @MainActor private func save(_ image:UIImage) async {
        defer { saving = false }
        let status = await PHPhotoLibrary.requestAuthorization(for:.addOnly)
        guard status == .authorized || status == .limited else {
            message = "沒有新增照片的權限。可以改用「其他分享」，或到設定允許加入照片。"
            return
        }
        do {
            try await PHPhotoLibrary.shared().performChanges {
                PHAssetChangeRequest.creationRequestForAsset(from:image)
            }
            saved = true
        } catch { message = "儲存失敗，請重試或使用其他分享方式。" }
    }


}

struct JournalView: View {
    @State private var sharing: MemoryEntry?
    @EnvironmentObject var store:Store
    @State private var draft: MemoryEntry?
    @State private var pending:UUID?
    @State private var expanded = Set<UUID>()

    private func create() { draft = MemoryEntry(title:"",date:Date(),note:"") }

    var body: some View {
        ScrollView {
            LazyVStack(spacing:28) {
                if store.book.entries.isEmpty {
                    Image("journal_cover").resizable().scaledToFit().frame(maxHeight:310)
                        .rotationEffect(.degrees(-5)).padding()
                    Text("第一頁，留給今天").font(.title2.bold())
                    Button(action:create) { Text("寫下回憶").recipeButton() }
                }
                ForEach(store.book.entries.sorted { $0.date > $1.date }) { entry in
                    VStack(alignment:.leading,spacing:14) {
                        ScrapPage(entry:entry)
                        if !entry.note.isEmpty {
                            if entry.photo != nil || expanded.contains(entry.id) {
                                Text(entry.note).lineSpacing(6).padding(.horizontal,6)
                            }
                            if entry.photo == nil {
                                Button(expanded.contains(entry.id) ? "收起全文" : "閱讀全文") {
                                    if !expanded.insert(entry.id).inserted { expanded.remove(entry.id) }
                                }.font(.subheadline)
                            }
                        }
                        HStack {
                            Button("編輯這一頁",systemImage:"pencil") { draft = entry }
                            Spacer()
                            Button("匯出限動圖",systemImage:"square.and.arrow.down") { sharing = entry }
                            Spacer()
                            Button("刪除回憶",systemImage:"trash",role:.destructive) { pending = entry.id }
                                .labelStyle(.iconOnly)
                        }
                    }
                }
            }.frame(maxWidth:480).padding(20).frame(maxWidth:.infinity)
        }.background(Color.paper).navigationTitle("回憶手帳")
            .toolbar { Button("新增回憶",systemImage:"plus",action:create) }
            .sheet(item:$sharing) { StoryPreview(entry:$0) }
            .sheet(item:$draft) { EntryEditor(entry:$0) }
            .confirmationDialog("確定刪除這一頁？",isPresented:Binding(get:{pending != nil},set:{if !$0 {pending = nil}}),titleVisibility:.visible) {
                if let id = pending { Button("刪除",role:.destructive) { store.book.entries.removeAll { $0.id == id } } }
            }
    }
}

struct EntryEditor: View {
    @EnvironmentObject var store:Store
    @Environment(\.dismiss) var dismiss
    @State private var sharing: MemoryEntry?
    @State private var entry: MemoryEntry
    @State private var loading = false
    @State private var selected:UUID?
    private enum ArtPanel: Identifiable {
        case paper, stickers
        var id: Self { self }
    }
    @State private var artPanel: ArtPanel?
    @State private var stickerPerson: Profile?
    @State private var writing = false
    @State private var caption = ""
    @State private var editingID: UUID?
    private let complete: () -> Void

    init(entry: MemoryEntry) {
        _entry = State(initialValue:entry)
        complete = {}
    }
    init(recipe:Recipe, complete:@escaping () -> Void) {
        var dish = recipe
        dish.cover = nil
        let sticker = Sticker(profile:Profile(),pose:1,dish:dish,x:0.26,y:0.65)
        _entry = State(initialValue:MemoryEntry(title:recipe.title,date:Date(),note:"",paper:recipe.paper,stickers:[sticker],author:recipe.author))
        self.complete = complete
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    TextField("回憶的名字",text:$entry.title).font(.title2.bold())
                    DatePicker("日期",selection:$entry.date,displayedComponents:.date)
                    ScrapPage(entry:entry,move:move,edit:{ sticker in
                        selected = sticker.id
                        guard sticker.caption != nil else { return }
                        editingID = sticker.id
                        caption = sticker.caption ?? ""
                        writing = true
                    })
                    HStack {
                        Button("換底紙",systemImage:"rectangle.portrait.on.rectangle.portrait") {
                            artPanel = .paper
                        }
                        Spacer()
                        Button("裝飾貼紙",systemImage:"face.smiling") {
                            artPanel = .stickers
                        }
                    }.buttonStyle(.bordered)
                    stickerControls
                    if let selected {
                        HStack {
                            Button("移回中央",systemImage:"scope") { move(selected,0.5,0.5) }
                            Spacer()
                            Button("移除",systemImage:"trash",role:.destructive) { remove(selected) }
                        }.font(.subheadline)
                    }
                    if let items = entry.stickers, !items.isEmpty {
                        ScrollView(.horizontal,showsIndicators:false) {
                            HStack {
                                ForEach(Array(items.enumerated()),id:\.element.id) { index,item in
                                    Button { selected = item.id } label: {
                                        Text("\(index+1) " + JournalArt.title(item))
                                            .lineLimit(1).padding(8).choiceTile(selected == item.id)
                                    }
                                }
                            }
                        }
                    }
                    PhotoControl(data:$entry.photo,loading:$loading).frame(maxWidth:.infinity)
                    Button("加入文字",systemImage:"textformat") {
                        editingID = nil
                        caption = ""
                        writing = true
                    }.buttonStyle(.bordered)
                    Text("超出頁面的部分會裁掉。找不到貼紙時，從上方清單選取再按「移回中央」。").font(.caption)
                    dishes
                    characterStickers
                    TextField("今天和誰一起下廚？寫下這一刻…",text:$entry.note,axis:.vertical)
                        .lineLimit(4...12).padding().background(.white,in:RoundedRectangle(cornerRadius:16))
                }.frame(maxWidth:420).padding()
            }.frame(maxWidth:.infinity).background(Color.paper).scrollDismissesKeyboard(.interactively)
            .onAppear {
                if entry.author == nil && entry.stickers?.isEmpty == false {
                    entry.author = entry.stickerAuthor(in:store.book)
                }
            }
            .sheet(item:$sharing) { StoryPreview(entry:$0) }
            .sheet(item:$artPanel) { panel in
                artPicker(panel).presentationDetents([.medium,.large]).presentationDragIndicator(.visible)
            }
            .alert("文字貼紙",isPresented:$writing) {
                TextField("寫一句話",text:$caption)
                Button("取消",role:.cancel) {}
                Button("完成") {
                    let value = caption.trimmingCharacters(in:.whitespacesAndNewlines)
                    if let i = entry.stickers?.firstIndex(where:{$0.id == editingID}) {
                        entry.stickers?[i].caption = value
                    } else {
                        add(Sticker(profile:Profile(),pose:1,caption:value))
                    }
                }.disabled(caption.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty || caption.count > 24)
            } message: { Text("每張最多 24 字") }
            .navigationTitle("寫下回憶").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement:.topBarTrailing) {
                    Button("匯出限動圖",systemImage:"square.and.arrow.down") { sharing = entry }
                        .labelStyle(.iconOnly).disabled(loading)
                }
                ToolbarItem(placement:.confirmationAction) {
                    Button("儲存") {
                        entry.author = entry.stickerAuthor(in:store.book)
                        if let i = store.book.entries.firstIndex(where:{$0.id == entry.id}) {
                            store.book.entries[i] = entry
                        } else { store.book.entries.append(entry) }
                        dismiss()
                        complete()
                    }.disabled(loading || entry.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }

    private var characterStickers: some View {
        let author = entry.stickerAuthor(in:store.book)
        let person = stickerPerson ?? author
        let people = [author] + store.book.people.filter { $0 != author }
        return VStack(alignment:.leading,spacing:10) {
            Text("角色貼紙").font(.headline)
            if people.count > 1 {
                ScrollView(.horizontal,showsIndicators:false) {
                    HStack {
                        ForEach(people.indices,id:\.self) { i in
                            let candidate = people[i]
                            Button { stickerPerson = candidate } label: {
                                HStack(spacing:6) {
                                    Portrait(profile:candidate).frame(width:36,height:36)
                                    Text(candidate.name).font(.caption.bold())
                                }.padding(6).choiceTile(candidate == person)
                            }
                        }
                    }.padding(3)
                }
            }
            HStack {
                Button {
                    add(Sticker(profile:person,portrait:true,pose:1))
                } label: {
                    Portrait(profile:person).choiceTile(false)
                }.accessibilityLabel("加入" + person.name + "的圓形頭貼")
                ForEach(1...4,id:\.self) { pose in
                    Button {
                        add(Sticker(profile:person,pose:pose))
                    } label: {
                        CharacterView(p:person,pose:pose).choiceTile(false).overlay(Color.clear.contentShape(Rectangle()))
                    }.accessibilityLabel("加入" + person.name + "的姿勢 \(pose)")
                }
            }
        }
    }

    private func artPicker(_ panel: ArtPanel) -> some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:10),count:4),spacing:12) {
                    if panel == .paper {
                        ForEach(JournalArt.papers.indices,id:\.self) { i in
                            Button {
                                entry.paper = i+1
                                artPanel = nil
                            } label: {
                                VStack(spacing:5) {
                                    Paper(number:i+1).aspectRatio(0.71,contentMode:.fit)
                                        .clipShape(RoundedRectangle(cornerRadius:6))
                                    Text(JournalArt.papers[i]).font(.caption).lineLimit(1).minimumScaleFactor(0.7)
                                }.padding(5).choiceTile((entry.paper ?? 1) == i+1)
                            }
                        }
                    } else {
                        ForEach(JournalArt.stickers,id:\.0) { id,name in
                            Button {
                                add(Sticker(profile:Profile(),pose:1,decoration:id))
                                artPanel = nil
                            } label: {
                                Image("journal_deco_" + id).resizable().scaledToFit()
                                    .padding(5).background(.white.opacity(0.72),in:RoundedRectangle(cornerRadius:14))
                            }.accessibilityLabel("加入" + name)
                        }
                    }
                }.padding()
            }.background(Color.paper)
                .navigationTitle(panel == .paper ? "選擇底紙" : "裝飾貼紙")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { Button("關閉") { artPanel = nil } }
        }
    }

    @ViewBuilder private var dishes: some View {
        if !store.book.recipes.isEmpty {
            Text("料理貼紙").font(.headline)
            ScrollView(.horizontal,showsIndicators:false) {
                LazyHStack(alignment:.top) {
                    ForEach(store.book.recipes) { recipe in
                        Button {
                            var dish = recipe
                            dish.cover = nil
                            add(Sticker(profile:Profile(),pose:1,dish:dish))
                        } label: {
                            VStack(spacing:0) {
                                DishSticker(recipe:recipe).frame(width:108,height:84)
                                Text(recipe.title).font(.caption.bold()).lineLimit(1)
                            }.padding(.bottom,10).frame(width:116).choiceTile(false)
                        }
                    }
                }
            }
        }
    }

    @ViewBuilder private var stickerControls: some View {
        if let item = entry.stickers?.first(where:{$0.id == selected}), item.caption == nil {
            HStack {
                Image(systemName:"minus.magnifyingglass")
                Slider(value:Binding(get:{
                    entry.stickers?.first(where:{$0.id == item.id})?.size ?? 1
                },set:{ size in
                    guard let i = entry.stickers?.firstIndex(where:{$0.id == item.id}) else { return }
                    entry.stickers?[i].size = size
                }),in:0.5...2,step:0.05).accessibilityLabel("貼紙大小")
                Text("\(Int(((item.size ?? 1)*100).rounded()))%").monospacedDigit()
                if item.dish == nil && item.decoration == nil {
                    Button(item.portrait == true ? "全身" : "圓形") {
                        if let i = entry.stickers?.firstIndex(where:{$0.id == item.id}) {
                            entry.stickers?[i].portrait = item.portrait != true
                        }
                    }
                }
            }
        }
    }

    private func add(_ sticker:Sticker) {
        if let dish = sticker.dish {
            let person = dish.author ?? store.book.profile
            if entry.author == nil { entry.author = person }
            stickerPerson = person
        }
        var stickers = entry.stickers ?? []
        var item = sticker
        item.x = item.caption == nil ? [0.76,0.24,0.5][stickers.count % 3] : 0.5
        item.y = item.caption == nil ? (stickers.count % 2 == 0 ? 0.66 : 0.28) : 0.18 + Double(stickers.count % 4)*0.12
        selected = item.id
        stickers.append(item)
        entry.stickers = stickers
    }

    private func move(_ id:UUID,_ x:Double,_ y:Double) {
        guard let i = entry.stickers?.firstIndex(where:{$0.id == id}) else { return }
        selected = id
        entry.stickers?[i].x = x
        entry.stickers?[i].y = y
    }
    private func remove(_ id:UUID) {
        if selected == id { selected = nil }
        entry.stickers?.removeAll { $0.id == id }
    }
}
