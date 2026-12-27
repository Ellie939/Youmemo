import SwiftUI

enum Stage {
    case wash(Ingredient?), marinate(KitchenAction), sunny
    case appliance(String,[String])
    case guide(String), greeting, collect, cut(Ingredient,Int), crack, mix, pourEgg
    case boil(Ingredient), season(String), fry, plate(Ingredient), garnish, serve

    var stove: Bool {
        switch self {
        case .boil,.fry,.pourEgg,.sunny: return true
        case .appliance(let tool, _): return ["湯鍋","燉鍋","炸鍋"].contains(tool)
        default: return false
        }
    }
}
struct CookingArt: View {
    let recipe: Recipe
    let stage: Stage
    let beat: Int
    let complete: Bool
    var plated: [Ingredient] = []
    var revealed = 0

    var showScene = true

    var usesStove: Bool {
        if case .season = stage { return recipe.style == .fry }
        return stage.stove
    }
    var body: some View {
        GeometryReader { g in
            let side = min(g.size.width,g.size.height)
            ZStack {
                let scene = usesStove ? (UIImage(named:"single_stove") == nil ? "gasstove_scene" : "single_stove") : "table_scene"
                if showScene { Image(UIImage(named:scene) != nil
                      ? scene
                      : (usesStove ? "cooking_stove" : "cooking_table")).resizable() }
                artwork
            }.frame(width:500,height:500).scaleEffect(side/500)
            .position(x:g.size.width/2,y:g.size.height/2)
        }.aspectRatio(1,contentMode:.fit).clipped()
    }
    @ViewBuilder var artwork: some View {
        switch stage {
        case .wash(let food):
            WashScene(food:food,frame:complete ? 0 : beat)
        case .sunny:
            sprite("pot2")
            if beat > 0 || complete {
                SheetIcon(sheet:"pan_pieces",index:beat > 6 || complete ? 15 : 14)
                    .frame(width:152,height:138).position(x:232,y:235)
            }
            if beat < 4 && !complete {
                sprite(beat == 0 ? "egg_break_1" : "egg_break_2")
            }
        case .marinate(let step):
            Art("marinade_bowl").frame(width:400,height:400).position(x:244,y:285)
            Marinating(recipe:recipe,step:step,frame:complete ? 0 : beat)
                .position(x:250,y:272)
            let spices = step.inputs.filter(recipe.seasonings.contains)
            if !spices.isEmpty && !complete && beat < 10 {
                let key = spices[min(spices.count-1,beat*spices.count/11)]
                SeasoningIcon(name:key,bottle:recipe.bottles?[key]).frame(width:110,height:130)
                    .rotationEffect(.degrees(beat == 0 ? 0 : -110)).position(x:325,y:135)
                if beat > 0 {
                    ForEach(0..<5) { i in
                        Circle().fill(.brown).frame(width:7,height:7)
                            .position(x:268-CGFloat(i*4),y:166+CGFloat((i*16+beat*11)%84))
                    }
                }
            }
        case .appliance(let tool,let inputs):
            ApplianceScene(recipe:recipe,tool:tool,names:inputs.filter { !recipe.seasonings.contains($0) },frame:beat)
        case .cut(let food, let target):
            sprite("board")
            let state = min(target,1 + beat/2)
            if food.cuts.indices.contains(state-1) {
                Art(food.cuts[state-1]).frame(width:225,height:225).offset(y:18)
            } else { sprite("\(food.rawValue)_s\(state)") }
            if beat > 0 && !complete {
                overlay("knife_\((beat-1)%2+1)","🔪",x:310,y:298,beat:beat)
            }
        case .crack:
            eggBowl(complete ? 1 : 0)
            if !complete {
                sprite(beat < 2 ? "egg_break_1" : "egg_break_2",offsetY:beat < 2 ? 0 : 48)
                    .offset(x:-6)
            }
        case .mix:
            eggBowl(complete ? 2 : 1)
            if beat > 0 && !complete { overlay("stick1_stir_\((beat-1)%3+1)","🥢",x:265,y:260,beat:beat) }
        case .pourEgg:
            sprite("pot2")
            if complete { panEgg }
            else { pour(max(1,min(beat,3))) }
        case .boil(let food):
            sprite("pot1")
            Group {
                if complete && food == .egg { BoiledEgg() }
                else {
                    let incoming = recipe.inputArt(food)
                    let cooked = recipe.actions?.isEmpty != false
                        ? (food.prepared("水煮") ?? (food == .shrimp ? "shrimp_cooked" : food.bowlArt))
                        : recipe.finishedArt(food)
                    FoodThumbnail(key:complete && UIImage(named:cooked) != nil ? cooked : incoming)
                }
            }
            .frame(width:145,height:135)
            .position(x:240,y:complete ? 98 : (beat == 0 ? 128 : 231))
            .opacity(beat > 0 && !complete ? 0.4 : 1)
            .animation(.easeInOut(duration:0.5),value:beat == 0 || complete)
            if beat > 0 && !complete {
                ForEach(0..<7) { n in
                    Circle().strokeBorder(.white,lineWidth:2).frame(width:10,height:10)
                        .position(x:190+CGFloat(n*15),y:210+CGFloat((n*17+beat*9)%42))
                }
            }
        case .season(let spice):
            if recipe.style == .fry {
                sprite("pot2")
                if spice != "油" && recipe.ingredients.contains(where: { $0.food == .egg }) {
                    panEgg
                }
            }
            else { plateArt(plated) }
            SeasoningIcon(name:spice,bottle:recipe.bottles?[spice]).frame(width:80,height:100)
                .rotationEffect(.degrees(beat > 0 ? -42 : 0)).position(x:330,y:125)
            if beat > 0 && !complete {
                ForEach(0..<6) { n in
                    Circle().fill(.brown.opacity(0.76)).frame(width:5,height:5)
                        .position(x:310-CGFloat(n*10),y:145+CGFloat(n*10))
                }
            }
        case .fry:
            sprite("pot2")
            if revealed == 0 && !complete && recipe.actions?.last?.lateEgg != true && recipe.ingredients.contains(where:{$0.food == .egg}) {
                panEgg
            }
            let mixed = complete || revealed >= recipe.fryLayers.count
            // The serving layers use a wider plate. Fit the entire stack to the pan floor.
            ZStack {
                layers(mixed ? recipe.mixedLayers : Array(recipe.fryLayers.prefix(revealed)))
            }
                .frame(width:500,height:500)
                .scaleEffect(0.76,anchor:UnitPoint(x:235/500,y:227/500))
                .offset(x:-3,y:8)
                .mask { Ellipse().frame(width:243,height:130).position(x:232,y:235) }
                .animation(.easeInOut(duration:0.28),value:mixed)
            if beat < 0 && !complete { pour(-beat) }
            if beat > 0 && !complete { overlay("spatula_\((beat-1)%2+1)","🥄",x:236,y:278,beat:beat) }
        case .plate(let food):
            plateArt(plated + (complete ? [food] : []))
            if !complete {
                if food == .sprouts {
                    FoodThumbnail(key:recipe.finishedArt(food)).frame(width:108,height:108)
                        .position(food.servingOrigin).offset(y:-100)
                } else { sprite(food.bowlArt,offsetY:-100) }
            }
        case .garnish,.serve:
            if let soup = recipe.soupStep, recipe.serveInBowl != false {
                SoupServing(recipe:recipe,step:soup)
            } else {
                plateArt(recipe.saladPlating ? recipe.ingredients.map(\.food) : plated)
                if !recipe.saladPlating {
                    layers(recipe.mixedLayers)
                    if recipe.boiledEgg || recipe.sunny { platedEgg }
                }
            }
            if complete || isServing {
                ForEach(recipe.toppings,id:\.self) { key in
                    sprite(key)
                }
            }
        default:
            EmptyView()
        }
    }
    private var panEgg: some View {
        sprite("egg_fried1",offsetY:11).offset(x:-12)
    }

    @ViewBuilder private func eggBowl(_ state:Int) -> some View {
        sprite("pot_no")
        if state > 0 {
            // Extract just the liquid from the registered bowl frame. Keep the rim fixed.
            sprite("pot_egg_\(state)")
                .frame(width:500,height:500)
                .mask { Ellipse().frame(width:206,height:96).position(x:214,y:272) }
                .scaleEffect(x:1.1,y:1.18,anchor:UnitPoint(x:214/500,y:272/500))
                .offset(y:14)
                .mask { Ellipse().frame(width:279,height:151).position(x:214,y:263) }
        }
    }

    private func pour(_ frame:Int) -> some View {
        Art("pot_egg_pour_\(frame)").frame(width:410,height:410)
            .position(x:250,y:167)
    }

    var isServing: Bool { if case .serve = stage { return true }; return false }
    // Each transparent export already carries its placement on the square canvas.
    @ViewBuilder func sprite(_ key: String, offsetY: CGFloat = 0) -> some View {
        if UIImage(named: key) != nil || (key == "egg_fried1" && UIImage(named: "egg_break_3") != nil) {
            let size: CGFloat = Ingredient.allCases.contains { $0.standalone && key.hasPrefix($0.rawValue + "_") } ? 140 : 500
            Art(key).frame(width:size,height:size).offset(y:offsetY)
        } else {
            Art(key).frame(width: 110, height: 110).offset(y: offsetY)
        }
    }
    func layers(_ names: [String]) -> some View {
        let compact = recipe.ingredients.map(\.food).filter(\.standalone)
        return ForEach(Array(names.enumerated()), id: \.offset) { i, key in
            if key.hasPrefix("piece-") {
                let fields = key.split(separator:"-")
                let piece = Int(fields[1]) ?? 0
                let round = Int(fields[2]) ?? 0
                let slot = compact.firstIndex(where:{$0.piece == piece}) ?? 0
                let cut = compact.first(where:{$0.piece == piece}).flatMap { recipe.cutOverride($0) }
                PanScatter(piece:piece,round:round,slot:slot,count:max(1,compact.count),cut:cut)
            } else if let food = compact.first(where:{ $0.fried.contains(key) }) {
                if names.last(where:food.fried.contains) == key {
                    let size: CGFloat = recipe.ingredients.count == 1 ? 158 : 95
                    let center = recipe.ingredients.count == 1 ? CGPoint(x:236,y:230) : food.plateCenter
                    Art(recipe.cutOverride(food) ?? key).frame(width:size,height:size).position(center)
                }
            } else if Ingredient.cucumber.fried.contains(key), let cut = recipe.cutOverride(.cucumber) {
                if key == Ingredient.cucumber.fried.first {
                    FoodThumbnail(key:cut).frame(width:162,height:142).position(x:226,y:228)
                }
            } else if UIImage(named: key) != nil {
                sprite(key)
            } else {
                Art(key).frame(width: 52, height: 52)
                    .offset(x: CGFloat((i*43)%151 - 75), y: CGFloat((i*31)%91 - 55))
            }
        }
    }
    @ViewBuilder private var platedEgg: some View {
        if recipe.sunny {
            SheetIcon(sheet:"pan_pieces",index:15).frame(width:175,height:175).position(Ingredient.egg.servingOrigin)
        } else if recipe.scrambledEgg {
            ZStack {
                ForEach(Ingredient.egg.fried,id:\.self) { sprite($0) }
            }.frame(width:500,height:500).scaleEffect(0.65)
        } else if recipe.boiledEgg {
            BoiledEgg().frame(width:128,height:128).position(Ingredient.egg.servingOrigin)
        } else {
            sprite(Ingredient.egg.rawArt).offset(x:16,y:137)
        }
    }
    private func rank(_ food:Ingredient) -> Int {
        recipe.plateOrder?.firstIndex(of:food.rawValue) ?? (food == .noodle ? -1 : 100)
    }
    func plateArt(_ foods: [Ingredient]) -> some View {
        ZStack {
            if recipe.serveInBowl == true {
                Art("soup_bowl\(recipe.bowl ?? 1)").frame(width:400,height:400).position(x:250,y:255)
            } else if recipe.plate > 3 {
                Art("plate\(recipe.plate)").frame(width:410,height:410).position(x:238,y:208)
            } else { sprite("plate\(recipe.plate)") }
            ForEach(foods.enumerated().compactMap { i, food in foods.firstIndex(of:food) == i ? food : nil }.sorted { rank($0) < rank($1) }) { food in
                let delta = recipe.plating?[food.rawValue] ?? .zero
                if food.standalone {
                    let size: CGFloat = food == .rice || foods.count == 1 ? 155 : 108
                    Art(recipe.finishedArt(food)).frame(width:size,height:size)
                        .position(foods.count == 1 && recipe.style != .salad ? CGPoint(x:236,y:235) : food.plateCenter).offset(x:delta.x,y:delta.y)
                } else if food == .sprouts {
                    FoodThumbnail(key:recipe.finishedArt(food)).frame(width:108,height:108)
                        .position(food.servingOrigin).offset(x:delta.x,y:delta.y)
                } else if food == .egg {
                    platedEgg.offset(x:delta.x,y:delta.y)
                } else if food == .cucumber && recipe.finishedArt(food) == "cucumber_s3" {
                    FoodThumbnail(key:"cucumber_s3").frame(width:154,height:124)
                        .position(food.servingOrigin).offset(x:delta.x,y:delta.y)
                } else { sprite(food.bowlArt).offset(x:delta.x,y:delta.y) }
            }
        }
    }
    @ViewBuilder func overlay(_ key:String,_ emoji:String,x:CGFloat,y:CGFloat,beat:Int) -> some View {
        if let ui = UIImage(named:key) {
            Image(uiImage:ui).resizable().scaledToFit().frame(width:500,height:500)
        } else {
            Text(emoji).font(.system(size:78)).rotationEffect(.degrees(beat%2 == 0 ? 9 : -19))
                .position(x:x,y:y+CGFloat(beat%2*17))
        }
    }
}
struct SeasoningIcon: View {
    let name: String
    var bottle:Int?
    private var bottleIndex: Int {
        switch name {
        case "醬油膏": return 0
        case "胡椒鹽": return 1
        case "味精": return 2
        case "糖","白胡椒粉","黑胡椒粉","五香粉","辣椒粉": return 5
        case "蠔油","米酒","烏醋","香油","麻油","辣椒醬","蜂蜜": return 4
        default: return 3
        }
    }
    var body: some View {
        if let i = ["油","鹽","胡椒粒","魚露","醬油","番茄醬","醋","白醬"].firstIndex(of:name == "胡椒" ? "胡椒粒" : name) {
            SheetIcon(sheet:"seasoning_sheet",index:i)
        } else {
            SheetIcon(sheet:"spices2",index:bottle ?? bottleIndex)
        }
    }
}

// Centers of the visible artwork on the shared 500-point canvas, including transparent margins.
extension Ingredient {
    var servingOrigin: CGPoint {
        switch self {
        case .tomato: return CGPoint(x:203,y:252)
        case .cucumber: return CGPoint(x:161,y:227)
        case .shrimp: return CGPoint(x:306,y:250)
        case .noodle: return CGPoint(x:243,y:221)
        case .sprouts: return CGPoint(x:333,y:206)
        default: return plateCenter
        }
    }
    func plateOffset(at target: CGPoint) -> CGPoint {
        let origin = servingOrigin
        let x = target.x - 236, y = target.y - 237
        let rx: CGFloat = self == .noodle ? 85 : 142
        let ry: CGFloat = self == .noodle ? 46 : 82
        let divisor = max(1,hypot(x / rx,y / ry))
        return CGPoint(x:236 + x/divisor - origin.x,y:237 + y/divisor - origin.y)
    }
}

private struct FoodPiece: View {
    let index:Int
    var stew = false
    var body: some View {
        if index < 14 { SheetIcon(sheet:"pan_pieces",index:index) }
        else if let food = Ingredient.allCases.first(where:{$0.piece == index}) {
            Art(stew && food == .radish ? "radish_stew_piece" : food.rawValue + "_piece")
        }
    }
}

private struct PanScatter: View {
    let piece: Int
    let round: Int
    let slot: Int
    let count: Int
    let cut: String?

    var body: some View {
        let minced = piece == Ingredient.garlic.piece && cut != "garlic_slice"
        let perRound = minced ? 1 : max(1, 10 / count)
        ForEach(0..<perRound,id:\.self) { j in
            let seed = (round * perRound + j) * count + slot
            let angle = Double(seed) * 2.399963
            let radius = sqrt(Double((seed * 31 + 11) % 97) / 97)
            let side: CGFloat = [7,8,12].contains(piece) ? 29 : (piece == 3 ? 74 : 48)
            Group {
                if minced {
                    RoundedRectangle(cornerRadius:3)
                        .fill(.linearGradient(colors:[Color(red:1,green:0.95,blue:0.72),Color(red:0.97,green:0.72,blue:0.29)],startPoint:.topLeading,endPoint:.bottomTrailing))
                        .overlay(RoundedRectangle(cornerRadius:3).stroke(.brown.opacity(0.75),lineWidth:1))
                        .frame(width:12,height:9)
                } else if piece == Ingredient.garlic.piece { FoodPiece(index:piece) }
                else if let cut { Art(cut) }
                else { FoodPiece(index:piece) }
            }
                .frame(width:side,height:side)
                .rotationEffect(.radians(angle))
                .position(x:235 + cos(angle)*radius*99,y:227 + sin(angle)*radius*53)
        }
    }
}

private struct WashScene: View {
    let food: Ingredient?
    let frame: Int
    var body: some View {
        ZStack {
            Image("sink_scene").resizable()
            Group {
                if let food, UIImage(named:food.rawArt) != nil {
                    FoodThumbnail(key:food.rawArt)
                } else {
                    Image(systemName:"questionmark.circle.fill").resizable().scaledToFit()
                        .foregroundStyle(Color.paper,Color.clay).padding(25)
                }
            }.frame(width:195,height:175)
                .rotationEffect(.degrees(sin(Double(frame)*0.45)*25))
                .position(x:242+sin(Double(frame)*0.55)*38,y:332)
                .animation(.linear(duration:0.1),value:frame)
            if frame > 0 {
                Capsule().fill(.cyan.opacity(0.45)).frame(width:20,height:145).position(x:241,y:235)
                ForEach(0..<12) { i in
                    let dy = CGFloat((frame*17+i*29)%137)
                    Capsule().fill(.white.opacity(0.85)).frame(width:3,height:11)
                        .position(x:235+CGFloat(i%4)*4,y:170+dy)
                    Circle().fill(.cyan.opacity(0.75)).frame(width:7,height:7)
                        .position(x:241+cos(Double(i)*2.4)*Double(dy)*0.55,y:305+sin(Double(i)*2.4)*Double(dy)*0.26)
                }
            }
        }
    }
}

private struct BoiledEgg: View {
    var body: some View {
        HStack(spacing:2) {
            ForEach([-1,1],id:\.self) { side in
                Ellipse().fill(Color(red:1,green:0.98,blue:0.91))
                    .overlay(Ellipse().stroke(Color.brown.opacity(0.5),lineWidth:1.5))
                    .aspectRatio(0.75,contentMode:.fit)
                    .overlay {
                        Circle().fill(.yellow.gradient).padding(8).offset(y:4)
                    }
                    .rotationEffect(.degrees(Double(side)*22))
            }
        }.shadow(color:.brown.opacity(0.2),radius:2,y:3)
    }
}

private struct Marinating: View {
    let recipe: Recipe
    let step: KitchenAction
    let frame: Int
    var body: some View {
        let names = step.inputs.filter { !recipe.seasonings.contains($0) }
        let phase = Double(max(0,frame-8)) * 0.72
        let squeeze = (1-cos(phase))/2
        ZStack {
            Ellipse().fill(.brown.opacity(frame > 3 ? 0.26 : 0.12)).frame(width:181,height:65)
            ForEach(Array(names.enumerated()),id:\.offset) { i,name in
                let angle = Double(i)*2.4 + phase*0.48
                let radius = (names.count == 1 ? 14.0 : 68.0) * (1-squeeze*0.52)
                Group {
                    if let food = Ingredient.allCases.first(where:{$0.title == name}) {
                        FoodThumbnail(key:recipe.inputArt(food))
                    } else { Text(name).font(.caption) }
                }.frame(width:100,height:88)
                    .rotationEffect(.degrees(sin(phase + Double(i))*34))
                    .scaleEffect(1-squeeze*0.16)
                    .offset(x:cos(angle)*radius,y:sin(angle)*radius*0.45-squeeze*18)
            }
            if frame > 8 {
                Image(systemName:squeeze > 0.55 ? "hand.raised.fingers.spread.fill" : "hand.raised.fill")
                    .font(.system(size:68)).foregroundStyle(Color(red:1,green:0.79,blue:0.61))
                    .shadow(color:.brown.opacity(0.65),radius:2,y:2)
                    .rotationEffect(.degrees(150+sin(phase)*20))
                    .offset(x:24+cos(phase)*34,y:-63+squeeze*43)
            }
        }.frame(width:200,height:125)
            .animation(.easeInOut(duration:0.13),value:frame)
    }
}

private struct SoupServing: View {
    let recipe: Recipe
    let step: KitchenAction
    private var broth: Color {
        if recipe.ingredients.contains(where:{$0.food == .pumpkin}) { return Color.orange.opacity(0.85) }
        switch step.liquid {
        case "高湯": return Color(red:0.91,green:0.60,blue:0.20)
        case "牛奶": return Color(red:1,green:0.97,blue:0.85)
        case "椰奶": return Color.white
        default: return Color(red:0.79,green:0.89,blue:0.92).opacity(0.78)
        }
    }
    var body: some View {
        let style = recipe.bowl ?? 1
        let foods = recipe.ingredients.map(\.food).sorted { $0 == .noodle && $1 != .noodle }
        let diameter:CGFloat = style == 1 ? 286 : (style > 3 ? 304 : 320)
        ZStack {
            Image("soup_bowl\(style)").resizable().scaledToFit().frame(width:400,height:400)
                .position(x:250,y:255)
            ZStack {
                Ellipse().fill(broth.gradient)
                ForEach(0..<9,id:\.self) { i in
                    Ellipse().stroke(.white.opacity(0.6),lineWidth:2)
                        .frame(width:13,height:6)
                        .offset(x:110*cos(Double(i)*2.4),y:46*sin(Double(i)*2.4))
                }
                ForEach(0..<max(1,18/max(1,foods.count)),id:\.self) { round in
                    ForEach(Array(foods.enumerated()),id:\.offset) { index,food in
                        if food.piece != nil || round == 0 {
                            bite(food,index:round*foods.count+index)
                        }
                    }
                }
            }.frame(width:diameter,height:style > 3 ? 98 : (style == 1 ? 120 : 132))
                .clipShape(Ellipse()).overlay(Ellipse().stroke(.white.opacity(0.65),lineWidth:2))
                .position(x:style > 3 ? 250 : 244,y:style > 3 ? 212 : (style == 1 ? 238 : 232))
        }.frame(width:500,height:500)
    }
    private func bite(_ food:Ingredient,index:Int) -> some View {
        let angle = Double(index)*2.4
        let radius = sqrt(Double((index*13+5)%23)/23)
        let size:CGFloat = food == .noodle ? 174 : (food.piece == nil ? 85 : 49)
        return Group {
            if let piece = food.piece {
                if let cut = recipe.cutOverride(food) { FoodThumbnail(key:cut) }
                else { FoodPiece(index:piece,stew:true) }
            } else if food == .egg {
                BoiledEgg()
            } else {
                FoodThumbnail(key:food == .sprouts ? recipe.finishedArt(food) : food.bowlArt)
            }
        }.frame(width:size,height:size)
            .rotationEffect(.radians(food.piece == nil ? 0 : angle))
            .offset(x:food == .noodle ? 0 : cos(angle)*radius*111,
                    y:food == .noodle ? 0 : sin(angle)*radius*45)
    }
}

// Each item gets its own descent and lift. The closed interval is timed only once.
struct ApplianceCycle {
    let count:Int
    var closed:Int { 2 + 2*count }
    var reopened:Int { closed+1 }
    var last:Int { reopened+2*count }
    func entrance(_ i:Int) -> Int { 2 + i*2 }
    func exit(_ i:Int) -> Int { reopened + 1 + i*2 }
}

private struct ApplianceScene: View {
    let recipe:Recipe
    let tool:String
    let names:[String]
    let frame:Int
    private var cycle:ApplianceCycle { ApplianceCycle(count:names.count) }
    private var closed:Bool { frame == 0 || frame == cycle.closed || (door && frame == cycle.last) }
    private var door:Bool { tool == "微波爐" || tool == "烤箱" }
    private var center:CGPoint {
        if door { return CGPoint(x:220,y:302) }
        if tool == "電鍋" { return CGPoint(x:250,y:238) }
        return CGPoint(x:250,y:256)
    }
    var body:some View {
        ZStack {
            if door {
                FrontAppliance(microwave:tool == "微波爐",closed:closed,heating:frame == cycle.closed)
                    .position(x:250,y:303)
            } else {
                base
            }
            ForEach(Array(names.enumerated()),id:\.offset) { index,name in
                if frame == cycle.entrance(index) || frame == cycle.entrance(index)+1 {
                    item(name,cooked:false,raised:frame == cycle.entrance(index))
                }
                if frame == cycle.exit(index) || frame == cycle.exit(index)+1 {
                    item(name,cooked:true,raised:frame > cycle.exit(index))
                }
            }
        }.frame(width:500,height:500)
    }
    @ViewBuilder private var base:some View {
        if tool == "電鍋" {
            Art("rice_cooker").frame(width:360,height:360).position(x:257,y:296)
            Art("rice_cooker_lid").frame(width:336,height:336)
                .position(x:closed ? 245 : 370,y:closed ? 210 : 53)
                .rotationEffect(.degrees(closed ? 0 : 12))
                .opacity(closed ? 1 : 0).animation(.easeInOut(duration:0.3),value:closed)
        } else if tool == "蒸籠" && !closed {
            Art("bamboo_open").frame(width:360,height:360).position(x:258,y:290)
        } else {
            let lid = tool == "燉鍋" && closed && recipe.actions?.last?.covered != false
            ToolIcon(name:lid ? "加蓋燉鍋" : tool).frame(width:360,height:360).position(x:250,y:295)
        }
    }
    private func item(_ name:String,cooked:Bool,raised:Bool) -> some View {
        Group {
            if let food = Ingredient.allCases.first(where:{$0.title == name}) {
                let key = cooked ? recipe.finishedArt(food) : recipe.inputArt(food)
                FoodThumbnail(key:UIImage(named:key) == nil ? recipe.inputArt(food) : key)
            } else {
                Text(name).font(.headline).padding(10).background(Color.paper,in:Capsule())
            }
        }.frame(width:148,height:148)
            .scaleEffect(raised ? 1 : 0.68)
            .position(x:center.x,y:raised ? 87 : center.y)
            .animation(.easeInOut(duration:0.37),value:raised)
    }
}

private struct FrontAppliance: View {
    let microwave:Bool
    let closed:Bool
    let heating:Bool
    private let edge = Color(red:0.38,green:0.22,blue:0.14)
    private let cream = Color(red:1,green:0.88,blue:0.69)
    var body:some View {
        ZStack {
            RoundedRectangle(cornerRadius:25).fill(cream.gradient)
                .overlay(RoundedRectangle(cornerRadius:25).stroke(edge,lineWidth:4))
                .shadow(color:.brown.opacity(0.22),radius:4,y:8)
            RoundedRectangle(cornerRadius:13).fill(heating ? Color.orange.gradient : edge.gradient)
                .frame(width:252,height:146).offset(x:-30)
            Ellipse().fill(.white.opacity(0.36)).frame(width:201,height:24).offset(x:-30,y:48)
            VStack(spacing:18) {
                Circle().fill(heating ? .orange : edge).frame(width:12,height:12)
                ForEach(0..<2,id:\.self) { _ in
                    Circle().fill(cream).overlay(Circle().stroke(edge,lineWidth:3))
                        .overlay(Capsule().fill(edge).frame(width:4,height:14).offset(y:-9))
                        .frame(width:40,height:40)
                }
            }.offset(x:137)
            ZStack {
                RoundedRectangle(cornerRadius:13).fill(cream)
                    .overlay(RoundedRectangle(cornerRadius:13).stroke(edge,lineWidth:4))
                RoundedRectangle(cornerRadius:9).fill(heating ? Color.orange.gradient : edge.gradient)
                    .frame(width:207,height:104)
                    .overlay(Image(systemName:microwave ? "wave.3.right" : "flame.fill").font(.largeTitle).foregroundStyle(.white.opacity(0.6)))
                Capsule().fill(edge).frame(width:microwave ? 9 : 130,height:microwave ? 94 : 9)
                    .offset(x:microwave ? 115 : 0,y:microwave ? 0 : -63)
            }.frame(width:252,height:146)
                .rotation3DEffect(.degrees(closed ? 0 : (microwave ? -102 : 113)),
                                  axis:(x:microwave ? 0 : 1,y:microwave ? 1 : 0,z:0),
                                  anchor:microwave ? .leading : .bottom,perspective:0.2)
                .offset(x:-30).animation(.easeInOut(duration:0.35),value:closed)
        }.frame(width:350,height:184)
    }
}
