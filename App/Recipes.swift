import SwiftUI

enum Ingredient: String, Codable, CaseIterable, Identifiable {
    case egg, tomato, cucumber, shrimp, noodle, sprouts, carrot, tofu, onion, rice
    case pork = "pork_slice", chicken = "chicken_breast", cabbage, scallion, garlic, potato
    case bokChoy = "bok_choy", broccoli, corn, eggplant
    case ginger, shiitake, spinach, pumpkin, radish, pepper = "bell_pepper"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .ginger: return "薑"
        case .shiitake: return "香菇"
        case .bokChoy: return "青江菜"
        case .broccoli: return "花椰菜"
        case .corn: return "玉米"
        case .eggplant: return "茄子"
        case .spinach: return "菠菜"
        case .pumpkin: return "南瓜"
        case .radish: return "白蘿蔔"
        case .pepper: return "甜椒"
        case .pork: return "豬肉片"
        case .chicken: return "雞胸肉"
        case .cabbage: return "高麗菜"
        case .scallion: return "青蔥"
        case .garlic: return "大蒜"
        case .potato: return "馬鈴薯"
        case .carrot: return "紅蘿蔔"
        case .tofu: return "豆腐"
        case .onion: return "洋蔥"
        case .rice: return "白飯"
        case .egg: return "雞蛋"
        case .tomato: return "番茄"
        case .cucumber: return "小黃瓜"
        case .shrimp: return "蝦仁"
        case .noodle: return "粄條"
        case .sprouts: return "豆芽"
        }
    }
    var unit: String {
        switch self {
        case .bokChoy: return "株"
        case .ginger: return "塊"
        case .shiitake: return "朵"
        case .broccoli: return "顆"
        case .corn: return "根"
        case .eggplant: return "條"
        case .spinach: return "把"
        case .pumpkin,.pepper: return "顆"
        case .radish: return "根"
        case .pork: return "片"
        case .chicken: return "塊"
        case .cabbage: return "份"
        case .garlic: return "瓣"
        case .potato: return "顆"
        case .carrot,.scallion: return "根"
        case .tofu: return "塊"
        case .rice: return "碗"
        case .egg, .tomato, .onion: return "顆"
        case .cucumber: return "條"
        case .shrimp: return "隻"
        case .noodle, .sprouts: return "份"
        }
    }
    var rawArt: String {
        switch self {
        case .carrot,.tofu,.onion,.rice,.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper: return rawValue + "_raw"
        case .egg: return "egg_break_1"
        case .tomato, .cucumber: return rawValue + "_s1"
        case .shrimp: return "shrimp_uncook"
        case .noodle: return "noodle1_uncook"
        case .sprouts: return "beansprouts_small"
        }
    }
    var bowlArt: String {
        switch self {
        case .pepper,.radish: return rawValue + "_small"
        case .ginger: return "ginger_slice"
        case .spinach,.pumpkin,.pork,.chicken,.bokChoy,.broccoli,.corn,.shiitake,.eggplant: return rawValue + "_boiled"
        case .cabbage: return "cabbage_s2"
        case .scallion,.garlic: return rawValue + "_small"
        case .potato: return "potato_plated"
        case .carrot: return "carrot_s3"
        case .onion: return "onion_slice"
        case .rice: return "rice_cooked"
        case .noodle: return "noodle1_cooked"
        case .shrimp: return "shrimp_small"
        case .tomato, .cucumber: return rawValue + "_small"
        default: return rawArt
        }
    }
}
enum Style: String, Codable, CaseIterable {
    case fry = "煎炒", salad = "涼拌"
    var allowed: [Ingredient] {
        switch self {
        case .fry: return [.egg,.tomato,.cucumber,.shrimp,.carrot,.tofu,.onion,.rice,.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper]
        case .salad: return [.noodle,.cucumber,.shrimp,.sprouts,.tomato,.carrot,.tofu,.onion,.rice,.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper]
        }
    }
}
struct Portion: Identifiable, Codable {
    var id: Ingredient { food }
    var food: Ingredient
    var count: Int
    func text(_ servings: Int) -> String { "\(food.title) \(count * servings) \(food.unit)" }
}
struct Recipe: Codable, Identifiable {
    var id = UUID()
    var title = ""
    var story = ""
    var style = Style.fry
    var ingredients: [Portion] = []
    var seasonings: [String] = []
    var seasoningAmounts: [String:String]?
    var toppings: [String] = []
    var serveInBowl: Bool?
    var bowl: Int?
    var plate = 1
    var paper = 1
    var seconds = 180
    var cue = "炒至食材熟透、均勻混合"
    var favorite = false
    var plating: [String:CGPoint]?
    var plateOrder: [String]?
    var actions: [KitchenAction]?
    var equipment: [String]?
    var bottles: [String:Int]?
    var materials: [String] {
        ingredients.map { $0.food.title } + (extras ?? []).map(\.name) + seasonings + toppings.map(Self.garnish)
    }
    var methodTitle: String {
        guard let actions, !actions.isEmpty else { return style.rawValue }
        return actions.map(\.label).joined(separator:" → ")
    }
    var directions: [String]?
    var extras: [ExtraFood]?
    var cover: Data?
    var author: Profile?

    static let spices = ["油","鹽","糖","醬油","醬油膏","蠔油","米酒","醋","烏醋","魚露","香油","麻油","胡椒粒","胡椒鹽","白胡椒粉","黑胡椒粉","五香粉","辣椒粉","味精","番茄醬","豆瓣醬","沙茶醬","辣椒醬","味噌","蜂蜜"]
    static let garnishes = ["greenonion","sesame"]
    static func garnish(_ key: String) -> String { key == "greenonion" ? "蔥花" : "白芝麻" }
    static var cookingTemplates: [Recipe] {
        [
            Recipe(title:"香菇炒青江菜", story:"香菇先下鍋，等香氣飄出來，再放進一把青江菜。",
                   ingredients:[Portion(food:.shiitake,count:3),Portion(food:.bokChoy,count:2)],
                   seasonings:["油","鹽"],plate:2,paper:2,actions:[
                    KitchenAction(inputs:["香菇","青江菜"],method:"清洗"),
                    KitchenAction(inputs:["香菇"],method:"切片"),
                    KitchenAction(inputs:["青江菜"],method:"切段"),
                    KitchenAction(inputs:["香菇","青江菜","油","鹽"],method:"煎炒",batches:["香菇":0,"青江菜":1])
                   ]),
            Recipe(title:"香菇雞丁湯", story:"把香菇切成薄片，讓每一匙熱湯都吃得到。",
                   style:.salad,ingredients:[Portion(food:.shiitake,count:2),Portion(food:.chicken,count:1)],
                   seasonings:["鹽"],serveInBowl:true,bowl:1,paper:3,cue:"煮至雞丁熟透、香菇柔軟",actions:[
                    KitchenAction(inputs:["香菇"],method:"清洗"),
                    KitchenAction(inputs:["香菇"],method:"切片"),
                    KitchenAction(inputs:["雞胸肉"],method:"切",cutsByName:["雞胸肉":"切丁"]),
                    KitchenAction(inputs:["雞胸肉"],method:"水煮",note:"確認雞丁已熟透。"),
                    KitchenAction(inputs:["雞胸肉","香菇","鹽"],method:"煮湯",liquid:"水",milliliters:400)
                   ]),
            Recipe(title:"薑燒豬肉", story:"小火把薑片煸香，醬汁裹上肉片時，就可以準備添飯了。",
                   ingredients:[Portion(food:.ginger,count:1),Portion(food:.pork,count:5)],
                   seasonings:["油","醬油","糖"],seasoningAmounts:["油":"1 茶匙","醬油":"1 大匙","糖":"半茶匙"],
                   plate:3,paper:1,actions:[
                    KitchenAction(inputs:["薑"],method:"清洗"),
                    KitchenAction(inputs:["薑"],method:"切片"),
                    KitchenAction(inputs:["薑","豬肉片","油","醬油","糖"],method:"煎炒",
                                  note:"等醬汁薄薄裹住肉片就可以起鍋了。",batches:["薑":0,"豬肉片":1])
                   ])
        ]
    }
    static let examples = [
        Recipe(title:"番茄炒蛋", story:"酸甜的番茄配上柔軟的蛋，是家裡最熟悉的味道。",
               ingredients:[Portion(food:.egg,count:2),Portion(food:.tomato,count:1)],seasonings:["油","鹽"],toppings:["greenonion"]),
        Recipe(title:"小黃瓜蝦仁炒蛋", story:"把清脆的小黃瓜和蝦仁一起炒進蛋裡。",
               ingredients:[Portion(food:.egg,count:2),Portion(food:.cucumber,count:1),Portion(food:.shrimp,count:4)],seasonings:["油","胡椒粒"],plate:2,paper:2),
        Recipe(title:"涼拌魚露粄條", story:"想把媽媽做的這一味，記進自己的食譜裡。",style:.salad,
               ingredients:[Portion(food:.noodle,count:1),Portion(food:.cucumber,count:1),Portion(food:.shrimp,count:4),Portion(food:.sprouts,count:1)],seasonings:["魚露"],toppings:["sesame"],plate:3,paper:3)
    ]

    var soupStep: KitchenAction? { Self.soupStep(in:actions ?? []) }
    static func soupStep(in steps:[KitchenAction]) -> KitchenAction? {
        let last = steps.last { $0.stew || $0.isFry || $0.bake || ["涼拌","油炸","清蒸","蒸籠","荷包蛋","氣炸"].contains($0.method) }
        return last?.stew == true ? last : nil
    }
    var fryLayers: [String] { layersForFry(mixed:false) }
    var mixedLayers: [String] { layersForFry(mixed:true) }
    private func layersForFry(mixed:Bool) -> [String] {
        let foods = ingredients.map(\.food).filter { Style.fry.allowed.contains($0) && !($0 == .egg && (sunny || boiledEgg)) }
        let ordered = foods.filter { $0 == .egg } + foods.filter { $0 != .egg }
        let action = mixed ? nil : actions?.last(where: { $0.isFry })
        let groups = Dictionary(grouping:ordered) { action?.batch($0.title) ?? 0 }
        return groups.keys.sorted().flatMap { group -> [String] in
            let ordered = groups[group] ?? []
            return (0..<4).flatMap { round in
            ordered.compactMap { food -> String? in
                if (foods.count > 1 || food == .garlic), let index = food.piece {
                    return "piece-\(index)-\(round)"
                }
                let frames = food.fried
                return frames.indices.contains(round) ? frames[round] : nil
            }
            }
        }
    }
}
struct MemoryEntry: Identifiable, Codable {
    var id = UUID()
    var title: String
    var date: Date
    var note: String
    var photo: Data?
    var paper: Int?
    var stickers: [Sticker]?
    var author: Profile?

    func stickerAuthor(in book: Book) -> Profile {
        if let author { return author }
        // Older pages only stored the recipe inside a dish sticker.
        let items = stickers ?? []
        for item in items {
            guard let dish = item.dish else { continue }
            if let person = dish.author ?? book.recipes.first(where: { $0.id == dish.id })?.author {
                return person
            }
        }
        return items.first { $0.dish == nil && $0.caption == nil && $0.decoration == nil }?.profile ?? book.profile
    }
}
struct Sticker: Identifiable, Codable {
    var id = UUID()
    var profile: Profile
    var size: Double?
    var portrait: Bool?
    var pose: Int
    var caption: String?
    var dish: Recipe?
    var decoration: String?
    var x = 0.76
    var y = 0.72
}
struct ExtraFood: Codable, Identifiable {
    var id = UUID()
    var name: String
    var amount = 1
    var unit = "份"
}

struct Profile: Codable, Equatable {
    var greetingClip: UUID?
    var chats: [ChatRound]?
    var greeting: String?
    var reply: String?
    var bangs: String?
    var name = "媽媽"
    var tone = "light", eyes = "round", brows = "straight", hair = "short"
    var outfit = "apron", glasses = "", accessory = ""
}
struct Book: Codable {
    var recipes = Recipe.examples
    var profile = Profile()
    var entries: [MemoryEntry] = []
    var others: [Profile]?
    var people: [Profile] { [profile] + (others ?? []) }

    mutating func activate(_ index:Int) {
        var list = people
        guard list.indices.contains(index) else { return }
        for i in recipes.indices where recipes[i].author == nil { recipes[i].author = profile }
        profile = list.remove(at:index)
        others = list
    }
    mutating func createPerson() {
        others = (others ?? []) + [Profile(name:"角色\(people.count + 1)")]
        activate(people.count - 1)
    }
}
final class Store: ObservableObject {
    private let file = URL.documentsDirectory.appendingPathComponent("umemorii-v1.json")
    private var writable = true
    @Published var message: String?
    @Published var book = Book() {
        didSet {
            guard writable else { message = "原資料無法讀取，已暫停寫入。"; return }
            do { try JSONEncoder().encode(book).write(to:file,options:.atomic) }
            catch { message = error.localizedDescription }
        }
    }
    init() {
        if FileManager.default.fileExists(atPath:file.path) {
            do { book = try JSONDecoder().decode(Book.self,from:Data(contentsOf:file)) }
            catch { writable = false; message = error.localizedDescription }
        }
    }
}

struct ChatRound: Codable, Equatable {
    var first, a, second, b: String
    var firstClip, aClip, secondClip, bClip: UUID?
    init(_ first:String,_ a:String,_ second:String,_ b:String) {
        self.first = first
        self.a = a
        self.second = second
        self.b = b
    }
    var hasAlternative: Bool { !second.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    var valid: Bool {
        let required = [first,a].allSatisfy { !$0.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
        let answered = !b.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty
        return required && (hasAlternative ? answered : !answered && secondClip == nil && bClip == nil)
    }
}
extension Profile {
    var clipIDs: Set<UUID> {
        let clips = (chats ?? []).flatMap { [$0.firstClip,$0.aClip,$0.secondClip,$0.bClip] }
        return Set(([greetingClip] + clips).compactMap { $0 })
    }
    var conversation: [ChatRound] {
        chats ?? [
            ChatRound("今天好嗎？",reply ?? "好呀，等你回來一起吃飯呢。今天想吃什麼？","好香喔！","剛切開一顆熟透的番茄。你想吃熱的還是涼的？"),
            ChatRound("熱騰騰的","那就煮一鍋湯，吹涼一點再喝。還記得小時候嗎？","清爽一點","冰箱裡有小黃瓜！以前你總愛站在旁邊偷吃。"),
            ChatRound("我有偷吃嗎？","每次都說只嚐一口，端上桌就少一半啦！","再說一點","那時候你還得踩著小板凳，才看得見鍋子裡有什麼。"),
            ChatRound("現在換我煮","好啊，我就在旁邊陪著你。","一起煮嘛","當然好，我們一人做一道，看看誰先上桌。"),
            ChatRound("教我拿手菜","把食譜翻開吧，我們從備料開始。","想留下今天","吃完記得拍張照，寫進我們的回憶手帳裡。")
        ]
    }
}

struct KitchenAction: Identifiable, Codable {
    var id = UUID()
    var inputs: [String] = []
    var method = ""
    var custom = ""
    var note = ""
    var doses: [String:String]?
    var cutsByName: [String:String]?
    var isCut: Bool { ["切","切片","切段"].contains(method) }
    var label: String { method == "自訂" ? custom : method }
    var batches: [String:Int]?
    var boilTimes: [String:Int]?
    var boils: Bool { ["水煮","汆燙"].contains(method) }
    var minutes: Int?
    var finishCue: String?
    static let finishes = ["翻炒至熟透","煎至兩面金黃","煎至熟透","翻炒至均勻","炒至蛋液凝固","炒至軟嫩","炒至收汁"]
    var defaultFinish: String { method == "炒蛋" ? "炒至蛋液凝固" : "翻炒至熟透" }
    var heat: String?
    var liquid: String?
    var milliliters: Int?
    var covered: Bool?
    var temperature: Int?
    var generalMethod: String {
        switch method {
        case "炒蛋","荷包蛋": return "煎炒"
        case "水煮蛋": return "水煮"
        default: return method
        }
    }
    var isFry: Bool { ["煎炒","炒蛋"].contains(method) }
    var stew: Bool { ["燉煮","燜煮","煮湯"].contains(method) }
    var bake: Bool { ["烘烤","氣炸"].contains(method) }
    var timed: Bool { boils || stew || bake || ["醃製","清蒸","蒸籠","微波","水煮","水煮蛋","荷包蛋","油炸","浸泡","發酵","冷藏","冷凍"].contains(method) }
    var usesHeat: Bool { isFry || stew || ["蒸籠","水煮","水煮蛋","荷包蛋","油炸"].contains(method) }
    func batch(_ name:String) -> Int { isFry ? batches?[name] ?? 0 : 0 }
    var lateEgg: Bool {
        isFry && inputs.contains("雞蛋") && inputs.contains { doses?[$0] == nil && batch($0) < batch("雞蛋") }
    }
    func batchesText(_ foods:[String]) -> String {
        let groups = Dictionary(grouping:foods,by:batch)
        if groups.count <= 1 { return foods.joined(separator:"、") + (foods.count > 1 ? "一起下鍋" : "下鍋") }
        return groups.keys.sorted().enumerated().map { index, key in
            let prefix = index == 0 ? "先下" : (index == 2 ? "最後下" : "再下")
            return prefix + (groups[key] ?? []).joined(separator:"、")
        }.joined(separator:"，")
    }
    var line: String {
        let foods = inputs.filter { doses?[$0] == nil }
        let spices = inputs.compactMap { name in doses?[name].map { name + " " + $0 } }
        var parts: [String] = []
        let names = foods.joined(separator:"、")
        let time = timed ? minutes.map { " " + String($0) + " 分鐘" } ?? "" : ""
        var finish = ""
        if !foods.isEmpty {
            switch method {
            case "清洗": parts.append("將" + names + "洗乾淨")
            case "切","切片","切段":
                parts.append(foods.map { name in
                    let cut = cutsByName?[name] ?? (method == "切" ? "切好" : method)
                    return "將" + name + cut
                }.joined(separator:"，"))
            case "打蛋": parts.append("把雞蛋打入碗中")
            case "攪拌" where foods == ["雞蛋"]: parts.append("將雞蛋攪拌成均勻的蛋液")
            case "倒入蛋液": parts.append("將蛋液倒入平底鍋")
            case "煎炒","炒蛋":
                parts.append(batchesText(foods).replacingOccurrences(of:"雞蛋",with:"蛋液"))
                finish = (heat ?? "") + (finishCue ?? defaultFinish)
            case "燉煮","燜煮","煮湯":
                parts.append("將" + names + "放入鍋中")
                if let liquid { parts.append("倒入" + liquid + (milliliters.map { " " + String($0) + " ml" } ?? "適量")) }
                finish = (heat ?? "") + (covered == false ? "開蓋" : "加蓋") + method + time
            case "醃製":
                parts.append("將" + names + "放入碗中")
                finish = "拌勻後醃製" + time
            case "荷包蛋": parts.append("將雞蛋打入平底鍋")
                finish = (heat ?? "") + "煎" + time + "至成形"
            case "水煮","汆燙":
                for name in foods {
                    let n = boilTimes?[name] ?? minutes ?? 0
                    let length = n > 0 ? " " + String(n) + " 分鐘" : ""
                    parts.append((heat ?? "") + method + name + length + "後撈起")
                }
            case "水煮蛋": parts.append("將雞蛋放入鍋中"); finish = (heat ?? "") + "水煮" + time
            case "清蒸","蒸籠":
                let tool = method == "清蒸" ? "電鍋" : "蒸籠"
                parts.append("將" + names + "依序放入" + tool)
                finish = "蒸" + time + "後取出"
            case "烘烤","氣炸":
                parts.append("放入" + names)
                finish = (temperature.map { String($0) + "°C " } ?? "") + method + time
            case "去皮","壓泥","過篩","盛盤": parts.append("將" + names + method)
            case "點綴": parts.append("撒上" + names)
            case "涼拌": parts.append("將" + names + "放入碗中"); finish = "輕輕拌勻"
            default: parts.append((usesHeat ? heat ?? "" : "") + label + names + time)
            }
        }
        if !spices.isEmpty { parts.append("加入" + spices.joined(separator:"、")) }
        if !finish.isEmpty { parts.append(finish) }
        if !note.isEmpty { parts.append(note) }
        return parts.joined(separator:"，")
    }
    var valid: Bool { !inputs.isEmpty && !label.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty }
    static let groups = [
        ("準備",["清洗","去皮","切","切片","切段","壓泥","打蛋","攪拌","醃製","浸泡","過篩"]),
        ("烹調",["煎炒","涼拌","燉煮","燜煮","清蒸","蒸籠","烘烤","油炸","水煮","汆燙","煮湯","氣炸","微波","攪打"]),
        ("麵點與甜點",["揉麵","發酵","包餡","打發","隔水加熱","冷藏","冷凍"]),
        ("完成",["調味","盛盤","點綴","自訂"])
    ]
    static let tools = ["平底鍋","湯鍋","燉鍋","電鍋","蒸籠","醃製盆","烤箱","炸鍋","氣炸鍋","微波爐","果汁機","菜刀","砧板","鍋鏟","攪拌鍋"]
}

// Standalone sprites use local coordinates, unlike the original full-canvas layers.
extension Ingredient {
    var standalone: Bool { [.carrot,.tofu,.onion,.rice,.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper].contains(self) }

    var cuts: [String] {
        switch self {
        case .carrot: return [rawArt,"carrot_s1","carrot_s2","carrot_s3"]
        case .tofu: return [rawArt,"tofu_s1","tofu_s2"]
        case .ginger,.shiitake,.bokChoy,.eggplant,.spinach: return [rawArt,rawValue+"_slice"]
        case .broccoli: return [rawArt,"broccoli_small"]
        case .pork: return [rawArt,"pork_slice_small"]
        case .cabbage: return [rawArt,"cabbage_s1","cabbage_s2"]
        case .onion,.chicken,.scallion,.garlic,.potato,.corn,.pumpkin,.radish,.pepper: return [rawArt,rawValue+"_slice",rawValue+"_small"]
        default: return []
        }
    }

    var fried: [String] {
        if self == .pumpkin || self == .radish { return [rawValue+"_boiled"] }
        if [.carrot,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper].contains(self) { return [rawValue+"_fried"] }
        return (1...(standalone ? 2 : 4)).map { "\(rawValue)_fried_b\($0)" }
    }

    func prepared(_ method:String) -> String? {
        if self == .sprouts && ["水煮","汆燙","煮湯","燉煮"].contains(method) { return "beansprouts_boiled" }
        guard standalone else { return nil }
        switch method {
        case "切片","切段","切": return cuts.last
        case "煎炒": return fried.last
        case "涼拌":
            if [.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.ginger,.shiitake,.eggplant,.spinach,.pumpkin,.radish,.pepper].contains(self) { return bowlArt }
            return nil
        case "壓泥": if self == .pumpkin { return "pumpkin_stew" }
            return self == .potato ? "potato_plated" : nil
        case "燉煮","燜煮","煮湯","清蒸","蒸籠","微波","水煮","汆燙":
            if self == .pepper { return "bell_pepper_fried" }
            if [.pumpkin,.radish].contains(self) && ["燉煮","燜煮","煮湯"].contains(method) { return rawValue + "_stew" }
            if self == .eggplant && ["燉煮","燜煮","煮湯"].contains(method) { return fried.last }
            if self == .scallion { return "scallion_small" }
            if self == .ginger { return bowlArt }
            if self == .garlic { return rawArt }
            if self == .rice { return ["燉煮","燜煮","煮湯"].contains(method) ? "rice_soup" : "rice_cooked" }
            return rawValue + "_boiled"
        case "油炸","烘烤","氣炸":
            if self == .shiitake || self == .ginger { return fried.last }
            if self == .spinach || self == .radish { return rawValue+"_boiled" }
            if self == .potato { return method == "油炸" ? "potato_baked_b1" : "potato_baked_b2" }
            return self == .rice || self == .cabbage || self == .bokChoy ? nil : rawValue + "_baked"
        default: return nil
        }
    }

    var plateCenter: CGPoint {
        switch self {
        case .bokChoy: return CGPoint(x:172,y:210)
        case .ginger: return CGPoint(x:191,y:217)
        case .shiitake: return CGPoint(x:265,y:232)
        case .broccoli: return CGPoint(x:297,y:211)
        case .corn: return CGPoint(x:190,y:264)
        case .spinach: return CGPoint(x:175,y:238)
        case .pumpkin: return CGPoint(x:280,y:211)
        case .radish: return CGPoint(x:235,y:260)
        case .pepper: return CGPoint(x:305,y:250)
        case .eggplant: return CGPoint(x:280,y:264)
        case .pork: return CGPoint(x:174,y:248)
        case .chicken: return CGPoint(x:292,y:247)
        case .cabbage: return CGPoint(x:235,y:201)
        case .scallion: return CGPoint(x:236,y:235)
        case .garlic: return CGPoint(x:235,y:270)
        case .potato: return CGPoint(x:189,y:207)
        case .carrot: return CGPoint(x:170,y:220)
        case .tofu: return CGPoint(x:288,y:214)
        case .onion: return CGPoint(x:230,y:266)
        default: return CGPoint(x:236,y:237)
        }
    }
}

extension Recipe {
    // The knife and subsequent steps must agree on the last visible frame.
    func cutFrameCount(_ food: Ingredient, step: KitchenAction) -> Int {
        let cut = step.cutsByName?[food.title] ?? step.method
        switch food {
        case .carrot: return cut == "切片" ? 3 : 4
        case .cabbage: return ["切塊","切片"].contains(cut) ? 2 : 3
        case .cucumber: return cut == "切片" ? 3 : (cut == "切絲" || style == .salad ? 4 : 3)
        case .tomato: return 4
        case .scallion,.corn: return ["切段","切片"].contains(cut) ? 2 : 3
        case .onion,.chicken,.garlic,.potato,.pumpkin,.radish,.pepper,.tofu:
            return ["切片","切絲","切條"].contains(cut) ? 2 : 3
        default: return food.cuts.count
        }
    }

    private func artState(_ food: Ingredient, beforeCurrent: Bool) -> String? {
        let steps = actions ?? []
        var key: String?
        var cutKey: String?
        for step in steps.dropLast(beforeCurrent ? 1 : 0) where step.inputs.contains(food.title) {
            if step.isCut {
                let n = cutFrameCount(food,step:step)
                guard n > 1 else { continue }
                cutKey = food.cuts.isEmpty ? food.rawValue + "_s" + String(n) : food.cuts[n-1]
                key = cutKey
            } else if step.boils && food == .shrimp {
                key = "shrimp_cooked"
            } else if step.boils && food == .noodle {
                key = "noodle1_cooked"
            } else if let cooked = food.prepared(step.method) {
                if let cutKey, step.method != "壓泥" {
                    // Keep the last frame unless the cooked asset matches its shape.
                    guard step.method != "涼拌" else { continue }
                    switch food {
                    case .carrot: guard cutKey == "carrot_s3" && step.isFry else { continue }
                    case .onion: guard cutKey == "onion_slice" && step.isFry else { continue }
                    case .cabbage: guard cutKey == "cabbage_s1" else { continue }
                    case .pepper: guard cutKey == "bell_pepper_slice" else { continue }
                    case .corn: guard cutKey == (step.isFry ? "corn_small" : "corn_slice") else { continue }
                    case .radish: guard cutKey == (step.stew ? "radish_small" : "radish_slice") else { continue }
                    case .garlic,.scallion: continue
                    case .tofu: guard cutKey == "tofu_s2" else { continue }
                    case .chicken,.pumpkin,.potato:
                        guard cutKey.hasSuffix("_small") else { continue }
                        if food == .chicken && cooked.hasSuffix("_boiled") {
                            key = "chicken_breast_boiled_dice"
                            continue
                        }
                        if food == .pumpkin && cooked.hasSuffix("_stew") { continue }
                    default: break
                    }
                }
                key = cooked
            }
        }
        return key
    }

    func finishedArt(_ food:Ingredient) -> String {
        if food == .sprouts && actions?.isEmpty != false && style == .salad { return "beansprouts_boiled" }
        return artState(food,beforeCurrent:false) ?? food.bowlArt
    }

    // Only replace scatter pieces if their silhouette conflicts with the cut.
    func cutOverride(_ food:Ingredient) -> String? {
        guard let key = artState(food,beforeCurrent:false) else { return nil }
        if key == "cucumber_s4" { return key }
        guard food.standalone, food.cuts.dropFirst().contains(key) else { return nil }
        return key
    }

}

extension Ingredient {
    var piece: Int? {
        let catalog: [Ingredient] = [.carrot,.tofu,.onion,.rice,.pork,.chicken,.cabbage,.scallion,.garlic,.potato,.bokChoy,.broccoli,.corn,.eggplant,.spinach,.pumpkin,.radish,.pepper]
        return catalog.firstIndex(of:self)
    }
    var group: String {
        switch self {
        case .pork,.chicken,.shrimp,.egg,.tofu: return "肉蛋豆魚"
        case .noodle,.rice: return "米麵"
        case .ginger,.garlic,.scallion,.onion: return "辛香料"
        default: return "蔬菜"
        }
    }
    var washable: Bool { group == "蔬菜" || group == "辛香料" || self == .rice || self == .sprouts }
}

extension Recipe {
    var saladPlating: Bool {
        let last = actions?.last { $0.isFry || $0.method == "荷包蛋" || $0.method == "涼拌" }
        return style == .salad || last?.method == "涼拌"
    }
    var scrambledEgg: Bool { ["煎炒","炒蛋"].contains(eggMethod ?? "") }
    private var eggMethod: String? {
        actions?.last { $0.inputs.contains("雞蛋") && ["煎炒","炒蛋","荷包蛋","水煮蛋","水煮","汆燙"].contains($0.method) }?.method
    }
    var sunny: Bool { eggMethod == "荷包蛋" }
    var boiledEgg: Bool { ["水煮蛋","水煮","汆燙"].contains(eggMethod ?? "") }

    func inputArt(_ food: Ingredient) -> String {
        artState(food,beforeCurrent:true) ?? food.rawArt
    }

    var baseSteps: [KitchenAction] {
        let foods = ingredients.map(\.food)
        let main = foods.filter { [.pork,.chicken,.shrimp,.tofu].contains($0) }
        let cook = foods == [.egg] ? "荷包蛋" : foods.contains(.noodle) ? "涼拌" : "煎炒"
        return [
            KitchenAction(inputs:foods.filter(\.washable).map(\.title),method:"清洗"),
            KitchenAction(inputs:foods.filter { !$0.cuts.isEmpty || [.tomato,.cucumber].contains($0) }.map(\.title),method:"切"),
            KitchenAction(inputs:main.map(\.title),method:"醃製"),
            KitchenAction(inputs:foods.map(\.title) + (extras ?? []).map(\.name),method:cook)
        ]
    }
    var displayedSteps: [String] {
        guard actions?.isEmpty == false else { return directions ?? [] }
        return playback.map(\.line)
    }
    var playback: [KitchenAction] {
        var result: [KitchenAction] = []
        var cracked = false
        var mixed = false
        for var action in actions ?? [] {
            var amounts = Dictionary(uniqueKeysWithValues:Set(seasonings).map { ($0,seasoningAmounts?[$0] ?? "適量") })
            amounts.merge(action.doses ?? [:]) { _, local in local }
            action.doses = amounts
            if action.inputs.contains("雞蛋") {
                switch action.method {
                case "打蛋": cracked = true; mixed = false
                case "攪拌","炒蛋","煎炒":
                    if !cracked { result.append(KitchenAction(inputs:["雞蛋"],method:"打蛋")) }
                    cracked = true
                    if action.method == "攪拌" { mixed = true }
                    else {
                        if !mixed { result.append(KitchenAction(inputs:["雞蛋"],method:"攪拌")) }
                        if !action.lateEgg { result.append(KitchenAction(inputs:["雞蛋"],method:"倒入蛋液")) }
                        cracked = false
                        mixed = false
                    }
                default: break
                }
            }

            if action.isCut || ["清洗","調味"].contains(action.method) || action.boils {
                for name in action.inputs where !action.boils || !seasonings.contains(name) {
                    var single = action
                    single.inputs = [name]
                    if action.boils {
                        single.minutes = action.boilTimes?[name] ?? action.minutes
                        single.inputs += action.inputs.filter(seasonings.contains)
                    }
                    
                    result.append(single)
                }
            } else { result.append(action) }
        }
        return result
    }
}
