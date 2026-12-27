import SwiftUI

// Keep the original saved identifiers and use the image set names for new styles.
private enum Wardrobe {
    static let fringe = ["short","long","bun"] + (4...7).map { "hair_front\($0)" }
    static let hair = ["short","long","bun"] + (4...11).map { "hair_back\($0)" }
    static let eyes = ["round","droopy","almond","eye4","eye5"]
    static let outfits = ["apron","casual","dress"] + (4...10).map { "cloth\($0)" }
    static let accessories = ["","bow","flower"] + (3...20).map { "accessory\($0)" }
}

struct CharacterView: View {
    let p: Profile
    var interactive = false
    var pose = 1
    @State private var waving = false
    private var wave: Bool { tick > 0 }
    private var speaking: Bool { wave }
    private var bangsIndex: Int {
        (Wardrobe.fringe.firstIndex(of: p.bangs ?? p.hair) ?? 0) + 1
    }
    @State private var tick = 0
    @State private var eye = 1
    private var arm: String {
        wave ? "hand_\(tone)_\([1,2,3,4,3,2][tick % 6])" : "hand_\(tone)_\(pose)"
    }
    private var tone: String { p.tone == "light" ? "light" : "dark" }
    private var outfitIndex: Int { (Wardrobe.outfits.firstIndex(of: p.outfit) ?? 0) + 1 }
    private var eyeIndex: Int { (Wardrobe.eyes.firstIndex(of: p.eyes) ?? 0) + 1 }
    private var browIndex: Int { p.brows == "straight" ? 1 : p.brows == "curved" ? 2 : 3 }
    private var hairIndex: Int { (Wardrobe.hair.firstIndex(of: p.hair) ?? 0) + 1 }
    private var skin: Color {
        p.tone == "light" ? Color(red: 1,green: 0.84,blue: 0.70) : Color(red: 0.76,green: 0.49,blue: 0.32)
    }
    @ViewBuilder func layer<V: View>(_ key: String, @ViewBuilder fallback: () -> V) -> some View {
        if let pic = UIImage(named: key) {
            Image(uiImage: pic).resizable().frame(width: 400,height: 400)
        } else { fallback() }
    }
    var body: some View {
        GeometryReader { g in
            ZStack {
                layer("hair_back\(hairIndex)") {
                    Capsule().fill(Color.ink).frame(width: 202,height: p.hair == "long" ? 279 : 195).offset(y: p.hair == "long" ? -20 : -56)
                }
                layer("body_" + tone) { Capsule().fill(skin).frame(width: 105,height: 104).offset(y: 72) }
                layer(arm) {
                    ForEach([CGFloat(-1),CGFloat(1)], id: \.self) { side in
                        Capsule().fill(skin).frame(width: 35,height: 110)
                            .rotationEffect(.degrees(wave && side > 0 ? Double(25 + 10 * (tick % 4)) : Double(side) * 12))
                            .offset(x: side * (wave && side > 0 ? 116 : 85),y: wave && side > 0 ? 43 : 126)
                    }
                }
                layer("cloth\(outfitIndex)") {
                    RoundedRectangle(cornerRadius: 52).fill(p.outfit == "dress" ? Color.pink : p.outfit == "casual" ? Color.teal : Color.clay)
                        .frame(width: 166,height: 177).overlay { Text("♡").font(.largeTitle).foregroundStyle(.white) }.offset(y: 130)
                }
                layer("head_" + tone) { Circle().fill(skin).frame(width: 170).offset(y: -48) }
                face
            }.frame(width:400,height:400).clipped().foregroundStyle(Color.ink)
                .scaleEffect(min(g.size.width,g.size.height)/400)
                .position(x:g.size.width/2,y:g.size.height/2)
        }.aspectRatio(1,contentMode:.fit)
        .contentShape(Rectangle())
        .onTapGesture { if interactive { waving = true } }
        .allowsHitTesting(interactive)
        .accessibilityLabel(interactive ? "點一下，和\(p.name)揮手" : p.name)
        .task(id: waving) {
            guard interactive && waving else { return }
            defer { tick = 0; waving = false }
            for frame in 1...11 {
                tick = frame
                do { try await Task.sleep(for: .milliseconds(115)) } catch { return }
            }
        }
        .task {
            guard interactive else { return }
            defer { eye = 1 }
            while !Task.isCancelled {
                do {
                    try await Task.sleep(for: .seconds(4))
                    for frame in [2,3,2,1] {
                        eye = frame
                        try await Task.sleep(for: .milliseconds(75))
                    }
                } catch { return }
            }
        }
    }
    @ViewBuilder var face: some View {
        layer("eye\(eyeIndex)_\(eye)") {
            HStack(spacing: 53) {
                ForEach(0..<2) { _ in
                    Capsule().frame(width: p.eyes == "almond" ? 24 : 18,height: eye == 1 ? (p.eyes == "droopy" ? 12 : 21) : eye == 2 ? 9 : 3)
                }
            }.offset(y:-44)
        }
        layer("brow\(browIndex)") {
            HStack(spacing: 48) {
                ForEach([-1,1],id:\.self) { i in
                    Capsule().frame(width:25,height:5).rotationEffect(.degrees(p.brows == "straight" ? 0 : Double(i)*(p.brows == "soft" ? 16 : -12)))
                }
            }.offset(y:-68)
        }
        layer("nose") { EmptyView() }
        layer("mouth1_\(speaking ? [1,2,3,4,2][tick % 5] : 1)") {
            Capsule().fill(Color.clay).frame(width:26,height:speaking ? CGFloat(5+tick%4*5) : 5).offset(y:-6)
        }
        layer("hair_front\(bangsIndex)") {
            Ellipse().fill(Color.ink).frame(width: 145,height: 63).rotationEffect(.degrees(-10)).offset(x:-17,y:-115)
            if bangsIndex == 3 { Circle().fill(Color.ink).frame(width:67).offset(y:-164) }
        }
        if !p.glasses.isEmpty {
            layer(p.glasses == "round" ? "glass1" : "glass2") {
                HStack(spacing:9) {
                    ForEach(0..<2) { _ in
                        RoundedRectangle(cornerRadius: p.glasses == "round" ? 30 : 9).stroke(lineWidth:4).frame(width:62,height:53)
                    }
                }.offset(y:-44)
            }
        }
        if !p.accessory.isEmpty, let index = Wardrobe.accessories.firstIndex(of: p.accessory) {
            layer("accessory\(index)") {
                Text(p.accessory == "bow" ? "🎀" : "🌼").font(.system(size:46)).offset(x:67,y:-115)
            }
        }
    }
}

struct Portrait: View {
    let profile: Profile
    var body: some View {
        CharacterView(p: profile)
            .scaleEffect(2.45, anchor: UnitPoint(x: 0.5, y: 0.16))
            .background(Color.paper).clipShape(Circle())
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .accessibilityLabel(profile.name)
    }
}

private enum Part: String, CaseIterable {
    case fringe = "瀏海", hair = "頭髮", eyes = "眼睛", brows = "眉毛"
    case accessory = "髮飾", outfit = "衣服", glasses = "眼鏡", tone = "膚色"

    var icon: String {
        switch self {
        case .fringe: return "comb"
        case .hair: return "person.crop.circle"
        case .eyes: return "eye"
        case .brows: return "eyebrow"
        case .accessory: return "sparkles"
        case .outfit: return "tshirt"
        case .glasses: return "eyeglasses"
        case .tone: return "paintpalette"
        }
    }
    var names: [String] {
        switch self {
        case .fringe: return Wardrobe.fringe.indices.map { "瀏海 \($0 + 1)" }
        case .hair: return Wardrobe.hair.indices.map { "後髮 \($0 + 1)" }
        case .eyes: return ["圓眼","垂眼","杏眼","眼睛 4","眼睛 5"]
        case .brows: return ["平眉","彎眉","八字眉"]
        case .accessory: return ["不戴"] + Wardrobe.accessories.indices.dropFirst().map { "髮飾 \($0)" }
        case .outfit: return Wardrobe.outfits.indices.map { "衣服 \($0 + 1)" }
        case .glasses: return ["不戴","圓框","方框"]
        case .tone: return ["淺膚","小麥"]
        }
    }
    func applying(_ i: Int, to original: Profile) -> Profile {
        var p = original
        switch self {
        case .fringe: p.bangs = Wardrobe.fringe[i]
        case .hair:
            p.hair = Wardrobe.hair[i]
        case .eyes: p.eyes = Wardrobe.eyes[i]
        case .brows: p.brows = ["straight","curved","soft"][i]
        case .accessory: p.accessory = Wardrobe.accessories[i]
        case .outfit: p.outfit = Wardrobe.outfits[i]
        case .glasses: p.glasses = ["","round","square"][i]
        case .tone: p.tone = ["light","tan"][i]
        }
        return p
    }
}

private extension Profile {
    // Older profiles used a single selection for both layers.
    var withResolvedBangs: Profile {
        var copy = self
        copy.bangs = bangs ?? hair
        return copy
    }
}

struct CharacterEditor: View {
    @EnvironmentObject var store: Store
    @State private var part = Part.fringe
    @FocusState private var naming: Bool
    @State private var talking = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var draftName: String?

    private func commitName() {
        guard let name = draftName else { return }
        draftName = nil
        if name != store.book.profile.name { store.book.profile.name = name }
    }

    var body: some View {
        let profile = store.book.profile.withResolvedBangs
        GeometryReader { geo in
            VStack(spacing: 10) {
                HStack {
                    Button("新增",systemImage:"person.badge.plus") {
                        commitName()
                        store.book.createPerson()
                        naming = true
                    }.labelStyle(.iconOnly)
                    TextField("角色名字", text: Binding(
                        get: { draftName ?? store.book.profile.name },
                        set: { draftName = $0 }
                    ))
                        .submitLabel(.done)
                        .onSubmit { commitName(); naming = false }
                        .onChange(of: naming) { if !naming { commitName() } }
                        .onChange(of: scenePhase) { if scenePhase != .active { commitName() } }
                        .onDisappear { commitName() }
                        .focused($naming).multilineTextAlignment(.center).font(.title3.bold())
                        .frame(maxWidth: 160)
                    Button("改名",systemImage:"pencil") { naming = true }.labelStyle(.iconOnly)
                    Button("對話",systemImage:"bubble.left") {
                        naming = false
                        commitName()
                        talking = true
                    }.font(.subheadline.bold())
                }.padding(.top, 8)
                .sheet(isPresented:$talking) { ConversationEditor(profile:store.book.profile) }
                if store.book.people.count > 1 {
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack {
                            ForEach(Array(store.book.people.enumerated()),id:\.offset) { i, person in
                                Button { commitName(); naming = false; store.book.activate(i) } label: {
                                    HStack {
                                        Portrait(profile:person).frame(width:34,height:34)
                                        Text(person.name).font(.caption.bold())
                                    }.padding(4).choiceTile(i == 0)
                                }
                            }
                        }.padding(.horizontal)
                    }.frame(height:48)
                }
                CharacterView(p: profile, interactive: true)
                    .frame(height: max(90, geo.size.height * (store.book.people.count > 1 ? 0.31 : 0.37)))
                    .background(Circle().fill(.white.opacity(0.66)))
                Text("點一下，跟我打招呼！").font(.caption).foregroundStyle(.secondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 4) {
                        ForEach(Part.allCases, id: \.self) { category in
                            Button {
                                naming = false
                                part = category
                            } label: {
                                VStack(spacing: 5) {
                                    Image(systemName: category.icon).font(.title3).frame(height: 24)
                                    Text(category.rawValue).font(.caption.bold())
                                }.frame(width: 56,height: 62)
                                    .foregroundStyle(part == category ? .white : Color.ink)
                                    .background(part == category ? Color.clay : .clear,in: RoundedRectangle(cornerRadius: 16))
                            }
                        }
                    }.padding(6)
                }.background(.white.opacity(0.8))
                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()),count: 3)) {
                        ForEach(part.names.indices, id: \.self) { i in
                            let candidate = part.applying(i, to: profile)
                            let selected = candidate == profile
                            Button {
                                commitName()
                                naming = false
                                store.book.profile = part.applying(i, to: store.book.profile.withResolvedBangs)
                            } label: {
                                VStack {
                                    if part == .outfit || part == .hair {
                                        CharacterView(p: candidate).scaleEffect(1.15).clipped()
                                    } else {
                                        Portrait(profile: candidate).padding(6)
                                    }
                                    Text(part.names[i]).font(.caption.bold())
                                }.padding(6).choiceTile(selected)
                            }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }.padding().frame(maxWidth: 500)
                }.id(part)
            }.frame(maxWidth: .infinity)
        }.background(Color.paper).foregroundStyle(Color.ink)
        .toolbar(.hidden, for: .navigationBar)
    }
}
