import SwiftUI
import AudioToolbox

struct CookingView: View {
    let recipe: Recipe
    let servings: Int
    @State private var index = 0
    @State private var plateOrder: [String]?
    @State private var placements: [String:CGPoint] = [:]
    @State private var automatic = false
    @State private var saved = false
    @Environment(\.dismiss) var dismiss
    var steps: [Stage] {
        let foods = recipe.ingredients.map(\.food)
        var plan: [Stage] = [.greeting,.collect]
        let actions = recipe.playback
        if !actions.isEmpty {
            return plan + actions.map(recipe.stageForAction) + [.serve]
        }
        if let directions = recipe.directions, !directions.isEmpty {
            return plan + directions.map(recipe.stageForLine) + [.serve]
        }
        for food in foods {
            if !food.cuts.isEmpty { plan.append(.cut(food,food.cuts.count)) }
            if food == .tomato || food == .cucumber { plan.append(.cut(food,recipe.style == .salad || food == .tomato ? 4 : 3)) }
        }
        if recipe.style == .fry {
            if foods.contains(.egg) { plan += [.crack,.mix] }
            if recipe.seasonings.contains("油") { plan.append(.season("油")) }
            if foods.contains(.egg) { plan.append(.pourEgg) }
            plan += recipe.seasonings.filter { $0 != "油" }.map(Stage.season)
            plan.append(.fry)
        } else {
            for food in foods where [.noodle,.shrimp,.sprouts,.rice].contains(food) { plan.append(.boil(food)) }
            plan += foods.map(Stage.plate)
            plan += recipe.seasonings.map(Stage.season)
        }
        if !recipe.toppings.isEmpty { plan.append(.garnish) }
        return plan + [.serve]
    }
    private var stepRecipe: Recipe {
        var copy = recipe
        copy.plating = placements
        copy.plateOrder = plateOrder ?? recipe.plateOrder
        let actions = recipe.playback
        if actions.indices.contains(index-2) {
            copy.actions = Array(actions.prefix(index-1))
            let inputs = actions[index-2].inputs
            if actions[index-2].method != "點綴" {
                copy.ingredients.removeAll { !inputs.contains($0.food.title) }
            }
        }
        return copy
    }
    private var line: String? {
        let actions = recipe.playback
        if !actions.isEmpty { return actions.indices.contains(index-2) ? actions[index-2].line : nil }
        guard let lines = recipe.directions, lines.indices.contains(index-2) else { return nil }
        return lines[index-2]
    }
    var body: some View {
        let plan = steps
        let prior = plan.prefix(index)
        VStack(spacing:8) {
            HStack {
                Toggle("自動播放",isOn:$automatic)
                Text("短動畫示範").foregroundStyle(Color.clay)
            }.font(.subheadline.bold()).padding(.horizontal)
            ProgressView(value:Double(index+1),total:Double(plan.count)).padding(.horizontal)
            StepPlayer(plateOrder:$plateOrder,placements:$placements,automatic:$automatic,line:line,recipe:stepRecipe,servings:servings,stage:plan[index],
                       plated:prior.compactMap { if case .plate(let food) = $0 { return food }; return nil },
                       back:index > 0 ? { index -= 1 } : nil,
                       next:{ if index+1 == plan.count { saved = true } else { index += 1 } }).id(index)
        }.background(Color.paper).navigationTitle("\(recipe.title) · \(index+1)/\(plan.count)")
        .navigationBarTitleDisplayMode(.inline).toolbar(.hidden,for:.tabBar)
        .sheet(isPresented:$saved) { EntryEditor(recipe:stepRecipe) { saved = false; dismiss() } }
    }
}
private struct StepPlayer: View {
    @Binding var plateOrder: [String]?
    @Binding var placements: [String:CGPoint]
    @State private var selection: Ingredient?
    @GestureState private var dragOrigin: CGPoint?
    @Binding var automatic: Bool
    let line: String?
    let recipe: Recipe
    let servings: Int
    let stage: Stage
    let plated: [Ingredient]
    let back: (() -> Void)?
    let next: () -> Void
    @EnvironmentObject var store: Store
    @AppStorage("sound") var sound = true
    @State private var picked: Set<String> = []
    @State private var beat = 0
    @State private var done = false
    @State private var running = false

    @State private var revealed = 0

    var ready: Bool {
        switch stage {
        case .guide: return true
        case .greeting,.serve: return true
        case .collect: return Set(supplies.map(\.id)).isSubset(of:picked)
        default: return done
        }
    }
    var supplies: [Supply] {
        var items = recipe.ingredients.map { Supply(id:$0.food.rawArt,name:$0.food.title,count:$0.count*servings,unit:$0.food.unit,art:$0.food.rawArt) }
        + (recipe.extras ?? []).map { Supply(id:$0.id.uuidString,name:$0.name,count:$0.amount*servings,unit:$0.unit,art:nil) }
        for key in recipe.seasonings {
            items.append(Supply(id:"spice"+key,name:key,count:1,unit:"種",art:nil,shelf:.cabinet,bottle:recipe.bottles?[key],amount:recipe.seasoningAmounts?[key]))
        }
        for key in recipe.toppings {
            items.append(Supply(id:key,name:Recipe.garnish(key),count:1,unit:"份",art:key,shelf:.cabinet))
        }
        let defaults = recipe.style == .fry ? ["菜刀","砧板","平底鍋","鍋鏟"] : ["菜刀","砧板","湯鍋"]
        for key in recipe.equipment ?? defaults {
            items.append(Supply(id:"tool"+key,name:key,count:1,unit:"件",art:nil,shelf:.drawer))
        }
        return items
    }
    var instruction: String {
        if let line { return line }
        switch stage {
        case .wash(let food): return "清洗" + (food?.title ?? "食材")
        case .marinate(let step): return step.line
        case .sunny: return "煎荷包蛋"
        case .appliance(let tool,_): return "使用" + tool
        case .guide(let text): return text
        case .greeting: return "今天做 \(servings) 人份的\(recipe.title)，先把材料準備好。"
        case .collect: return "準備 " + recipe.ingredients.map { $0.text(servings) }.joined(separator:"、")
        case .cut(let food,let target): return "切\(food.title)，共 \(target-1) 刀。已完成 \(beat/2) 刀。"
        case .crack: return "將雞蛋打入攪拌鍋。"
        case .mix: return "用筷子攪成均勻的蛋液。"
        case .pourEgg: return "把蛋液倒入平底鍋。"
        case .boil(let food):
            if food.standalone { return "水煮動畫僅示意狀態，請依食譜確認時間與熟度。" }
            if food == .noodle { return "已熟鮮粄條短暫汆燙，生或乾粄條請依包裝煮熟。" }
            return "水滾後放入\(food.title)，煮熟再撈起。"
        case .season(let name): return "加入\(name)，依 \(servings) 人份的份量與口味調整。"
        case .fry: return recipe.cue
        case .plate(let food): return "把\(food.title)放進盤裡。"
        case .garnish: return "加上" + recipe.toppings.map(Recipe.garnish).joined(separator:"和")
        case .serve: return "盛盤完成，寫下今天的味道。"
        }
    }
    var actionTitle: String {
        switch stage {
        case .cut: return "開始切菜"
        case .season: return "加入"
        case .fry: return "開始翻炒"
        case .boil: return "放入鍋中"
        case .plate: return "鋪上配料"
        default: return "開始操作"
        }
    }
    var body: some View {
        Group {
            if case .collect = stage {
                SupplyTray(items:supplies,picked:$picked)
            } else {
                ScrollView {
                    VStack(spacing:14) {
                        if dialogue {
                            KitchenScene(person:recipe.author).frame(height:310)
                            Dialogue(name:recipe.author?.name ?? store.book.profile.name,text:instruction)
                        } else {
                            HStack(alignment:.top,spacing:10) {
                                let author = recipe.author ?? store.book.profile
                                Portrait(profile:author).frame(width:60,height:60)
                                VStack(alignment:.leading,spacing:4) {
                                    Text(author.name).font(.caption.bold()).foregroundStyle(Color.clay)
                                    Text(instruction).font(.headline).lineSpacing(3)
                                }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                                    .background(.white.opacity(0.85),in:RoundedRectangle(cornerRadius:18))
                            }
                            CookingArt(recipe:recipe,stage:stage,beat:beat,complete:done,plated:plated,revealed:revealed)
                                .overlay {
                                    if let food = placing {
                                        placementCanvas(food)
                                    }
                                }
                                .padding(.horizontal, -16)
                                .onTapGesture { if placing == nil { start() } }
                            if let food = placing {
                                placementTools(food)
                            }
                        }
                        if recipe.actions?.last?.timed == true && line != nil {
                            Text("時間供實際料理參考，動畫會快速示範。").font(.caption).foregroundStyle(.secondary)
                        }
                    }.padding().frame(maxWidth:520).frame(maxWidth:.infinity)
                }
            }
        }.safeAreaInset(edge:.bottom) {
            HStack {
                if let back { Button("上一步",action:back).disabled(running) }
                Spacer()
                if ready {
                    Button(action:next) { Text(isLast ? "寫下回憶" : "下一步").recipeButton() }
                } else if running {
                    ProgressView()
                } else if case .collect = stage {
                    Button("一次備齊") { picked = Set(supplies.map(\.id)) }.buttonStyle(.borderedProminent)
                } else {
                    Button(action:start) { Text(actionTitle).recipeButton() }
                }
            }.padding().background(Color.paper)
        }.task(id: automatic && !running && !isLast) {
            guard automatic && !running && !isLast else { return }
            do {
                if case .collect = stage { picked = Set(supplies.map(\.id)) }
                let delay = dialogue ? max(4,instruction.count / 4) : 3
                try await Task.sleep(for:.seconds(delay))
                try Task.checkCancellation()
                if ready {
                    next()
                } else { start() }
            } catch { return }
        }.task(id:running) {
            guard running else { return }
            do { try await play() } catch { return }
        }
    }
    private var placing: Ingredient? {
        guard !automatic && !running && recipe.saladPlating && recipe.soupStep == nil else { return nil }
        switch stage {
        case .plate(let food): return food
        case .serve, .garnish: return selection ?? recipe.ingredients.first?.food
        default: return nil
        }
    }

    private var draggableFoods: [Ingredient] {
        if case .plate(let food) = stage { return [food] }
        return recipe.ingredients.map(\.food)
    }

    private func placementCanvas(_ selected: Ingredient) -> some View {
        GeometryReader { geo in
            let side = min(geo.size.width,geo.size.height)
            let scale = side / 500
            let foods = draggableFoods
            ZStack {
                Color.clear.contentShape(Ellipse())
                    .frame(width:360*scale,height:216*scale)
                    .highPriorityGesture(DragGesture(minimumDistance:3,coordinateSpace:.named("serving"))
                        .onChanged { drag in
                            place(selected,at:CGPoint(x:drag.location.x/scale,y:drag.location.y/scale))
                        })
                    .onTapGesture(coordinateSpace:.named("serving")) { point in
                        let target = CGPoint(x:point.x/scale,y:point.y/scale)
                        guard hypot((target.x-236)/180,(target.y-237)/108) <= 1 else { return }
                        place(selected,at:target)
                    }
                    .position(x:236*scale,y:237*scale)
                    .allowsHitTesting(selection != nil || foods.count == 1)
                ForEach(foods) { food in
                    let offset = placements[food.rawValue] ?? .zero
                    let center = CGPoint(x:food.servingOrigin.x+offset.x,y:food.servingOrigin.y+offset.y)
                    let active = food == selection
                    Color.clear.frame(width:active ? 104*scale : 78*scale,height:active ? 104*scale : 78*scale)
                        .contentShape(Circle())
                        .onTapGesture {
                            let nearby = foods.filter { item in
                                let delta = placements[item.rawValue] ?? .zero
                                return hypot(item.servingOrigin.x + delta.x - center.x,
                                             item.servingOrigin.y + delta.y - center.y) < 52
                            }
                            if let current = selection, current == food, let index = nearby.firstIndex(of:current) {
                                selection = nearby[(index+1) % nearby.count]
                            } else { selection = food }
                            if case .plate = stage { place(food,at:center) }
                        }
                        .highPriorityGesture(DragGesture(minimumDistance:3,coordinateSpace:.named("serving"))
                            .updating($dragOrigin) { _, start, _ in
                                if start == nil { start = center }
                            }.onChanged { drag in
                                let start = dragOrigin ?? center
                                selection = food
                                place(food,at:CGPoint(x:start.x+drag.translation.width/scale,
                                                      y:start.y+drag.translation.height/scale))
                            })
                        .position(x:center.x*scale,y:center.y*scale)
                        .zIndex(active ? 1 : 0)
                }
            }.frame(width:side,height:side).coordinateSpace(name:"serving")
                .position(x:geo.size.width/2,y:geo.size.height/2)
        }
    }

    private func place(_ food:Ingredient,at target:CGPoint) {
        placements[food.rawValue] = food.plateOffset(at:target)
        if !done && !isLast { done = true }
    }

    @ViewBuilder private func placementTools(_ food:Ingredient) -> some View {
        if case .plate = stage {
            Text("在盤面拖動或輕點，放好\(food.title)。").font(.caption)
        } else {
            Text("直接拖動食材，重疊時輕點切換。").font(.caption)
        }
        if selection != nil || draggableFoods.count == 1 {
            if recipe.ingredients.count > 1 {
                HStack {
                    Button("移到上層",systemImage:"square.3.layers.3d.top.filled") { move(food,front:true) }
                    Button("移到下層",systemImage:"square.3.layers.3d.bottom.filled") { move(food,front:false) }
                }.font(.caption).buttonStyle(.bordered)
            }
            if placements[food.rawValue] != nil {
                Button("還原\(food.title)位置") { placements[food.rawValue] = nil }
            }
        }
    }

    private func move(_ food:Ingredient,front:Bool) {
        let foods: [Ingredient] = recipe.ingredients.map { $0.food }
        let sortedFoods = foods.sorted { $0 == .noodle && $1 != .noodle }
        let initial: [String] = sortedFoods.map { $0.rawValue }
        var order: [String] = plateOrder ?? recipe.plateOrder ?? initial
        order.removeAll { $0 == food.rawValue }
        if front { order.append(food.rawValue) }
        else { order.insert(food.rawValue,at:0) }
        plateOrder = order
    }

    private var dialogue: Bool {
        switch stage { case .guide,.greeting: return true; case .serve: return recipe.ingredients.isEmpty; default: return false }
    }
    var isLast: Bool { if case .serve = stage { return true }; return false }
    func start() {
        if !ready && !running { running = true }
    }
    @MainActor func play() async throws {
        if sound { AudioServicesPlaySystemSound(1104) }
        if case .appliance(_,let inputs) = stage {
            let foods = inputs.filter { !recipe.seasonings.contains($0) }
            let cycle = ApplianceCycle(count:foods.count)
            for frame in 1...cycle.last {
                beat = frame
                try await Task.sleep(for:.milliseconds(frame == cycle.closed ? 850 : 440))
            }
            done = true
            running = false
            return
        }
        switch stage {
        case .cut(_,let target):
            for frame in 1...(2 * (target-1)) {
                beat = frame
                try await Task.sleep(for:.milliseconds(180))
            }
            done = true
        case .boil,.fry:
            let count = recipe.fryLayers.count
            let late = recipe.actions?.last?.lateEgg == true
            let pourAt = late ? recipe.fryLayers.firstIndex(of:"egg_fried_b1") : nil
            let ticks: Int
            if case .fry = stage { ticks = 32 } else { ticks = 22 }
            let clock = ContinuousClock()
            let start = clock.now
            for tick in 1...ticks {
                if case .fry = stage {
                    // First strokes set the egg base, then uncover one layer at a time.
                    let intro = max(1,ticks * 3 / 4)
                    revealed = min(count,max(0,tick-1) * count / intro)
                    beat = 1 + tick/2
                    if let pourAt, count > 0 {
                        let frame = tick - (pourAt * intro / count)
                        if (1...6).contains(frame) {
                            revealed = pourAt
                            beat = -((frame+1)/2)
                        }
                    }
                } else { beat = tick }
                try await clock.sleep(until:start.advanced(by:.milliseconds(tick * 100)))
            }
            done = true
        default:
            let frames: Int
            switch stage {
            case .wash: frames = 22
            case .marinate: frames = 22
            case .sunny,.appliance: frames = 10
            case .mix: frames = 12
            case .pourEgg: frames = 3
            default: frames = 2
            }
            for frame in 1...frames {
                beat = frame
                try await Task.sleep(for:.milliseconds(frames == 22 ? 100 : 220))
            }
            done = true
        }
        running = false
    }
}

private struct Supply: Identifiable {
    let id: String
    let name: String
    let count: Int
    let unit: String
    let art: String?
    var shelf: Shelf = .fridge
    var bottle:Int?
    var amount:String?
    var description:String { name + "  " + (amount ?? "\(count) \(unit)") }
}

private struct SupplyTray: View {
    let items: [Supply]
    @State private var shelf: Shelf?
    @Binding var picked: Set<String>
    var body: some View {
        ScrollView {
            LazyVStack(spacing:12) {
                Text("準備食材  ·  已備齊 \(picked.count) / \(items.count) 種").font(.headline)
                HStack {
                    ForEach(Shelf.allCases) { group in
                        Button(group.rawValue) { shelf = group }.disabled(!items.contains { $0.shelf == group })
                    }
                }.buttonStyle(.bordered)
                cards(items)
            }.padding()
        }.sheet(item:$shelf) { group in
            NavigationStack {
                ScrollView {
                    LazyVStack(spacing:12) { cards(items.filter { $0.shelf == group }) }.padding()
                }.background {
                    if let image = group.image {
                        Image(uiImage:image).resizable().scaledToFill().opacity(0.55).ignoresSafeArea()
                    }
                }.navigationTitle(group.rawValue)
                .toolbar { Button("收好") { shelf = nil } }
            }
        }
    }
    private func cards(_ supplies:[Supply]) -> some View {
                ForEach(supplies) { item in
                    let checked = picked.contains(item.id)
                    Button {
                        if checked { picked.remove(item.id) } else { picked.insert(item.id) }
                    } label: {
                        VStack(alignment:.leading) {
                            Label(item.description,systemImage:checked ? "checkmark.circle.fill" : "circle")
                            LazyVGrid(columns:[GridItem(.adaptive(minimum:item.count > 12 ? 30 : 60))]) {
                                ForEach(0..<item.count,id:\.self) { _ in
                                    if let art = item.art {
                                        FoodThumbnail(key:art).frame(height:item.count > 12 ? 32 : 55)
                                    } else if item.shelf == .drawer {
                                        ToolIcon(name:item.name).frame(height:58)
                                    } else if item.shelf == .cabinet {
                                        SeasoningIcon(name:item.name,bottle:item.bottle).frame(height:58)
                                    } else { Image(systemName:"takeoutbag.and.cup.and.straw") }
                                }
                            }
                        }.padding(12).choiceTile(checked)
                    }.buttonStyle(.plain)
                }
    }
}

extension Recipe {
    func stageForAction(_ step:KitchenAction) -> Stage {
        let devices = ["燜煮":"燉鍋","煮湯":"湯鍋","燉煮":"燉鍋","清蒸":"電鍋","蒸籠":"蒸籠","烘烤":"烤箱","油炸":"炸鍋","氣炸":"氣炸鍋","微波":"微波爐","攪打":"果汁機"]
        if let device = devices[step.method] { return .appliance(device,step.inputs) }
        let foods = ingredients.map(\.food).filter { step.inputs.contains($0.title) }
        let fallback = Stage.guide(step.line)
        switch step.method {
        case "清洗":
            return .wash(foods.first)
        case "醃製": return .marinate(step)
        case "荷包蛋": if foods.contains(.egg) { return .sunny }
        case "切片","切段","切":
            if foods.count == 1, let food = foods.first {
                let count = cutFrameCount(food,step:step)
                if count > 1 { return .cut(food,count) }
            }
        case "倒入蛋液": return .pourEgg
        case "水煮蛋": return .boil(.egg)
        case "打蛋": if foods.contains(.egg) { return .crack }
        case "攪拌": if foods.contains(.egg) { return .mix }
        case "調味": if let key = seasonings.first(where:step.inputs.contains) { return .season(key) }
        case "水煮","汆燙":
            if foods.count > 1 && foods.contains(where: \.standalone) { return .appliance("湯鍋",step.inputs) }
            if let f = foods.first { return .boil(f) }
        case "炒蛋","煎炒":
            if !foods.isEmpty && foods.allSatisfy(Style.fry.allowed.contains) && !(extras ?? []).contains(where:{step.inputs.contains($0.name)}) { return .fry }
        case "點綴": return .garnish
        case "涼拌","盛盤","壓泥": if !foods.isEmpty && saladPlating { return .garnish }
        default: break
        }
        return fallback
    }

    func stageForLine(_ line:String) -> Stage {
        let foods = ingredients.map(\.food)
        if (extras ?? []).contains(where:{line.contains($0.name)}) { return .guide(line) }
        if line.contains("切"), let food = foods.first(where:{ ($0 == .tomato || $0 == .cucumber) && line.contains($0.title) }) {
            return .cut(food,food == .tomato || style == .salad ? 4 : 3)
        }
        if foods.contains(.egg) && line.contains("蛋") {
            if line.contains("打散") || line.contains("攪") { return .mix }
            if line.contains("打入") || line.contains("敲") { return .crack }
            if line.contains("倒") && style == .fry { return .pourEgg }
        }
        if line.contains("煮") || line.contains("燙") {
            if let food = foods.first(where:{ [.noodle,.shrimp,.sprouts].contains($0) && line.contains($0.title) }) { return .boil(food) }
        }
        if style == .salad && (line.contains("鋪") || line.contains("擺")), let food = foods.first(where:{line.contains($0.title)}) { return .plate(food) }
        if style == .fry && line.contains("炒") && !foods.isEmpty { return .fry }
        if let spice = seasonings.sorted(by:{$0.count > $1.count}).first(where:{ line.contains($0) && !($0 == "油" && line.contains("醬油")) }) { return .season(spice) }
        if toppings.contains(where:{line.contains(Recipe.garnish($0))}) { return .garnish }
        return .guide(line)
    }
}
