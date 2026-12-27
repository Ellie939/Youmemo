import SwiftUI

enum Food {
    static func name(_ key: String) -> String {
        Ingredient.allCases.first(where:{$0.rawArt == key})?.title ?? [
            "pot1":"湯鍋","pot2":"平底鍋","pot_no":"攪拌鍋","board":"砧板",
            "knife_1":"菜刀","spatula_1":"鍋鏟","plate1":"盤子","greenonion":"蔥花","sesame":"白芝麻"
        ][key] ?? key
    }
    static func icon(_ key: String) -> String {
        switch key {
        case "tomato_half": return "🍅½"
        case "tomato_diced","tomato_cooked": return "🍅⁖"
        case "egg_mixed","egg_raw": return "🍳"
        case "egg_scrambled": return "🟡"
        case "dish_tomato_egg": return "🍅🍳"
        case "dish_noodle_salad": return "🍜🍤"
        case "shrimp_raw": return "🦐"
        case "shrimp_peeled": return "🍤"
        case "seasoning_salt","seasoning_pepper","seasoning_sesame": return "🧂"
        default:
            let map = ["tomato":"🍅","egg":"🥚","shrimp":"🦐","lettuce":"🥬","cucumber":"🥒","rice":"🍜","noodle":"🍜","beansprouts":"🌱","greenonion":"🌿","sesame":"⚪","knife":"🔪","spatula":"🥄","board":"🪵","pot":"🥣","carrot":"🥕","seasoning":"🍶","tool_knife":"🔪","tool_spatula":"🥄","tool_bowl":"🥣","tool_pan":"🍳","tool_board":"🪵","tool_plate":"🍽️","tool_pot":"🍲"]
            return map.first(where: { key.hasPrefix($0.key) })?.value ?? "🍽️"
        }
    }
}
struct Art: View {
    let key: String
    init(_ key: String) { self.key = key }
    var body: some View {
        GeometryReader { g in
            Group {
                if !key.isEmpty, let image = UIImage(named: key) ?? (key == "egg_fried1" ? UIImage(named:"egg_break_3") : nil) {
                    Image(uiImage: image).resizable().scaledToFit()
                } else {
                    Text(Food.icon(key)).font(.system(size: min(g.size.width,g.size.height)*0.68))
                        .lineLimit(1).minimumScaleFactor(0.28)
                }
            }.frame(width: g.size.width, height: g.size.height)
        }.accessibilityLabel(Food.name(key))
    }
}
extension Color {
    static let paper = Color(red: 1, green: 0.972, blue: 0.91)
    static let clay = Color(red: 0.67, green: 0.24, blue: 0.14)
    static let ink = Color(red: 0.29, green: 0.17, blue: 0.11)
}
extension View {
    func recipeButton() -> some View {
        self.font(.headline).foregroundStyle(.white).padding(.horizontal,22).padding(.vertical,13)
            .background(Color.clay, in: Capsule())
    }
}

extension View {
    func choiceTile(_ selected: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 18)
        return frame(maxWidth: .infinity)
            .background(selected ? Color.clay.opacity(0.12) : .white.opacity(0.82), in: shape)
            .overlay(shape.stroke(selected ? Color.clay : .clear, lineWidth: 2))
            .contentShape(shape)
    }
}

// Focus the small inventory icons only. The cooking canvas uses the whole export.
struct FoodThumbnail: View {
    let key: String
    private var focus: (CGFloat, CGFloat, CGFloat) {
        switch key {
        case "board": return (245,266,410)
        case "knife_1": return (397,278,354)
        case "spatula_1": return (332,149,310)
        case "pot1": return (242,258,380)
        case "pot2": return (232,310,390)
        case "pot_no": return (214,293,315)
        case "plate1": return (238,238,392)
        case "egg_break_1": return (220,95,150)
        case "beansprouts_small": return (333,206,108)
        case "shrimp_cooked": return (252,219,170)
        case "shrimp_small": return (306,250,145)
        case "tomato_small": return (203,252,160)
        case "cucumber_small": return (161,227,150)
        case "noodle1_cooked": return (243,221,268)
        case "shrimp_uncook": return (257,220,180)
        case "cucumber_s3": return (250,255,355)
        case "cucumber_s4": return (250,255,238)
        case "tomato_s4": return (250,255,240)
        case "cucumber_s1": return (246,271,255)
        case "greenonion","sesame": return (232,225,205)
        case "tomato_s1": return (260,249,196)
        case "noodle1_uncook": return (243,221,232)
        default: return (250,250,500)
        }
    }
    var body: some View {
        GeometryReader { g in
            let (x,y,w) = UIImage(named:key) == nil ? (250.0,250.0,500.0) : focus
            let scale = min(g.size.width,g.size.height)/w
            Art(key).frame(width:500*scale,height:500*scale)
                .position(x:g.size.width/2+(250-x)*scale,y:g.size.height/2+(250-y)*scale)
        }.clipped()
    }
}

struct SheetIcon: View {
    let sheet:String
    let index:Int
    private static let images: [String:[UIImage]] = {
        var result = [String:[UIImage]]()
        for (name,columns) in [("pan_pieces",4),("spices2",3),("appliances",4),("seasoning_sheet",4)] {
            guard let art = UIImage(named:name)?.cgImage else { continue }
            let rows = name == "pan_pieces" ? 4 : 2
            let w = art.width/columns, h = art.height/rows
            result[name] = (0..<(columns*rows)).compactMap { i in
                art.cropping(to:CGRect(x:i%columns*w,y:i/columns*h,width:w,height:h)).map { UIImage(cgImage:$0) }
            }
        }
        return result
    }()
    var body: some View {
        if let cells = Self.images[sheet], cells.indices.contains(index) {
            Image(uiImage:cells[index]).resizable().scaledToFit()
        } else { Image(systemName:"fork.knife") }
    }
}

struct ToolIcon: View {
    let name:String
    var body: some View {
        if name == "電鍋" { Art("rice_cooker") }
        else if name == "醃製盆" { Art("marinade_bowl") }
        else if let i = ["燉鍋","加蓋燉鍋","烤箱","炸鍋","氣炸鍋","微波爐","果汁機","蒸籠"].firstIndex(of:name) {
            SheetIcon(sheet:"appliances",index:i)
        } else {
            let keys = ["平底鍋":"pot2","湯鍋":"pot1","菜刀":"knife_1","砧板":"board","鍋鏟":"spatula_1","攪拌鍋":"pot_no"]
            FoodThumbnail(key:keys[name] ?? name)
        }
    }
}
