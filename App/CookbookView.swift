import SwiftUI
import PhotosUI
struct PhotoControl: View {
    @Binding var data: Data?
    @Binding var loading: Bool
    @State private var item: PhotosPickerItem?
    @State private var failed = false
    @State private var selected: Int?
    var body: some View {
        VStack(alignment:.leading) {
            HStack {
                Text("加入圖片").font(.headline)
                Spacer()
                if data != nil { Button("移除照片") { data = nil; selected = nil } }
                if loading { ProgressView() }
            }
            ScrollView(.horizontal,showsIndicators:false) {
                LazyHStack {
                    PhotosPicker(selection:$item,matching:.images) {
                        VStack {
                            Image(systemName:"photo.badge.plus").font(.title2)
                            Text("手機相簿").font(.caption)
                        }.frame(width:80,height:80).choiceTile(false)
                    }
                    ForEach(1...10,id:\.self) { i in
                        if let photo = UIImage(named:"photo_ex\(i)") {
                            Button {
                                loading = true
                                Task {
                                    await prepare(photo)
                                    selected = i
                                }
                            } label: {
                                Image(uiImage:photo).resizable().scaledToFill().frame(width:80,height:80)
                                    .clipShape(RoundedRectangle(cornerRadius:15)).padding(3).choiceTile(selected == i)
                            }.accessibilityLabel("料理照片 \(i)")
                        }
                    }
                }.padding(3)
            }.frame(height:94)
        }.disabled(loading)
        .task(id: item) {
            guard let item else { return }
            loading = true
            let bytes = try? await item.loadTransferable(type: Data.self)
            selected = nil
            await prepare(bytes.flatMap { UIImage(data:$0) })
            self.item = nil
        }
        .alert("照片讀取失敗，請再試一次", isPresented: $failed) { Button("好") {} }
    }

    @MainActor private func prepare(_ image:UIImage?) async {
            let thumb = await image?.byPreparingThumbnail(ofSize: CGSize(width: 1400, height: 1400))
            guard !Task.isCancelled else { return }
            if let jpeg = thumb?.jpegData(compressionQuality: 0.8) { data = jpeg }
            else { failed = true }
            loading = false
    }
}

private struct Cover: View {
    let recipe: Recipe
    let author: Profile
    var body: some View {
        Color.clay.opacity(0.07).aspectRatio(1.35, contentMode: .fit)
            .overlay {
                if let data = recipe.cover, let photo = UIImage(data: data) {
                    Image(uiImage: photo).resizable().scaledToFill()
                } else {
                    CookingArt(recipe: recipe, stage: .serve, beat: 0, complete: true,
                               plated: recipe.style == .salad ? recipe.ingredients.map(\.food) : [],
                               showScene: false)
                        .scaleEffect(1.58).shadow(color:.brown.opacity(0.15),radius:4,y:6)
                }
            }.clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(alignment: .bottomTrailing) {
                Portrait(profile: author).frame(width: 48, height: 48).shadow(radius: 2).padding(10)
            }
    }
}

private let tiles = Array(repeating: GridItem(.flexible(),spacing: 10),count: 3)

struct CookbookView: View {
    @EnvironmentObject var store: Store
    @State private var query = ""
    @State private var favorites = false
    @State private var editor: Recipe?
    @State private var pending: Recipe?
    private var results: [Recipe] {
        store.book.recipes.filter { recipe in
            (!favorites || recipe.favorite) && (query.isEmpty ||
                (recipe.title + recipe.ingredients.map { $0.food.title }.joined()).localizedCaseInsensitiveContains(query))
        }
    }

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 155), spacing: 14)],spacing: 22) {
                ForEach(results) { r in
                    VStack(alignment: .leading,spacing: 6) {
                        NavigationLink { RecipePage(id:r.id) } label: {
                            VStack(alignment:.leading,spacing: 10) {
                                Cover(recipe:r,author:r.author ?? store.book.profile)
                                Text(r.title).font(.headline).lineLimit(2)
                            }
                        }.buttonStyle(.plain)
                        HStack {
                            Text("\(r.methodTitle) · \(r.ingredients.count + (r.extras?.count ?? 0)) 種食材").font(.caption)
                            Spacer()
                            Menu {
                                Button("編輯",systemImage:"pencil") { editor = r }
                                Button("刪除",systemImage:"trash",role:.destructive) { pending = r }
                            } label: { Image(systemName:"ellipsis").frame(width:32,height:32) }
                                .accessibilityLabel("管理食譜")
                        }.foregroundStyle(.secondary)
                    }
                }
            }
            if results.isEmpty { ContentUnavailableView("沒有符合的食譜",systemImage:"fork.knife") }
        }.contentMargins(.horizontal,16).background(Color.paper).foregroundStyle(Color.ink)
        .navigationTitle("我的食譜").searchable(text:$query,prompt:"搜尋菜名或食材")
        .toolbar {
            Button("只看收藏",systemImage:favorites ? "heart.fill" : "heart") { favorites.toggle() }
            Menu {
                Button("空白食譜",systemImage:"square.and.pencil") { editor = Recipe() }
                Section("家常菜範本") {
                    ForEach(Recipe.cookingTemplates, id: \.title) { template in
                        Button(template.title) { editor = template }
                    }
                }
            } label: { Label("新增",systemImage:"plus") }
        }
        .sheet(item:$editor) { RecipeEditor(recipe:$0) }
        .confirmationDialog("刪除食譜？",isPresented:Binding(get:{pending != nil},set:{if !$0 { pending = nil }}),titleVisibility:.visible) {
            if let id = pending?.id { Button("刪除",role:.destructive) { store.book.recipes.removeAll { $0.id == id } } }
        }
    }
}

struct RecipePage: View {
    let id: UUID
    @EnvironmentObject var store: Store
    @State private var servings = 1
    @State private var editor: Recipe?
    var body: some View {
        if let index = store.book.recipes.firstIndex(where:{$0.id == id}) {
            let r = store.book.recipes[index]
            let author = r.author ?? store.book.profile
            ScrollView {
                VStack(alignment:.leading,spacing:16) {
                    Cover(recipe:r,author:author)
                    Text(r.title).font(.largeTitle.bold())
                    Text("\(r.methodTitle)  ·  \(author.name)").foregroundStyle(Color.clay)
                    if let tools = r.equipment, !tools.isEmpty { Text("用具  ·  " + tools.joined(separator:"、")) }
                    Stepper("食材  ·  \(servings) 人份",value:$servings,in:1...12).font(.headline)
                    LazyVGrid(columns:tiles,spacing:10) {
                        ForEach(r.ingredients) { portion in
                            VStack {
                                FoodThumbnail(key:portion.food.rawArt).frame(height:68)
                                Text(portion.text(servings)).font(.caption.bold())
                            }.padding(.vertical,12).choiceTile(false)
                        }
                    }
                    ForEach(r.extras ?? []) { food in
                        Text("\(food.name)  \(food.amount * servings) \(food.unit)")
                    }
                    ForEach(Array(r.displayedSteps.enumerated()),id:\.offset) { i,line in
                        VStack(alignment:.leading,spacing:6) {
                            Text("STEP \(i+1)").font(.caption.bold()).foregroundStyle(Color.clay)
                            Text(line).lineSpacing(4)
                        }.padding(12).frame(maxWidth:.infinity,alignment:.leading)
                            .background(.white.opacity(0.65),in:RoundedRectangle(cornerRadius:14))
                    }
                    Text((r.seasonings.map { $0 + (r.seasoningAmounts?[$0] ?? "") } + r.toppings.map(Recipe.garnish)).joined(separator:"  ·  "))
                    NavigationLink { CookingView(recipe:r,servings:servings) } label: {
                        Text("開始料理").frame(maxWidth:.infinity).recipeButton()
                    }
                }.padding().frame(maxWidth:560)
            }.frame(maxWidth:.infinity).background(Color.paper).foregroundStyle(Color.ink)
            .navigationBarTitleDisplayMode(.inline).toolbar {
                Button("收藏",systemImage:r.favorite ? "heart.fill" : "heart") { store.book.recipes[index].favorite.toggle() }
                Button("編輯",systemImage:"pencil") { editor = r }
            }.sheet(item:$editor) { RecipeEditor(recipe:$0) }
        }
    }
}

private struct ServingPicker: View {
    @Binding var recipe: Recipe
    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                Text("盛裝碗盤").font(.headline)
                Spacer()
                Button("自動搭配") { recipe.serveInBowl = nil }
                    .font(.caption.bold()).padding(8).choiceTile(recipe.serveInBowl == nil)
            }
            ScrollView(.horizontal,showsIndicators:false) {
                HStack(spacing:10) {
                    ForEach([false,true],id:\.self) { bowl in
                        ForEach(1...5,id:\.self) { i in
                            let selected = recipe.serveInBowl == bowl && (bowl ? recipe.bowl ?? 1 : recipe.plate) == i
                            Button {
                                recipe.serveInBowl = bowl
                                if bowl { recipe.bowl = i } else { recipe.plate = i }
                            } label: {
                                VStack(spacing:0) {
                                    Art((bowl ? "soup_bowl" : "plate") + String(i)).frame(width:78,height:68)
                                    Text((bowl ? "碗 " : "盤 ") + String(i)).font(.caption.bold())
                                }.padding(5).choiceTile(selected)
                            }.accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }.padding(3)
            }
        }
    }
}

struct RecipeEditor: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) var dismiss
    @State var recipe: Recipe
    var onSave: () -> Void = {}
    @State private var loading = false
    @State private var steps: [KitchenAction] = []
    @State private var nextPage = false
    @State private var spice = ""
    @State private var editingSpice: String?
    @State private var bottle = 3
    @State private var category = "蔬菜"
    @State private var equipment: [String] = []
    @State private var initialized = false
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment:.leading,spacing:18) {
                    Cover(recipe:recipe,author:recipe.author ?? store.book.profile)
                    PhotoControl(data:$recipe.cover,loading:$loading).frame(maxWidth:.infinity)
                    authorChoices
                    TextField("這道菜叫什麼？",text:$recipe.title).font(.title.bold())
                    ServingPicker(recipe:$recipe)
                    Text("食材與調味").font(.headline)
                    ScrollView(.horizontal,showsIndicators:false) {
                        HStack {
                            ForEach(["蔬菜","肉蛋豆魚","米麵","辛香料","調味","自訂"],id:\.self) { name in
                                Button { category = name } label: {
                                    Text(name).font(.subheadline.bold()).padding(12).choiceTile(category == name)
                                }
                            }
                        }.padding(3)
                    }
                    if category == "調味" {
                    Text("調味料").font(.headline)
                    LazyVGrid(columns:tiles,spacing:10) {
                        ForEach(Recipe.spices,id:\.self) { key in
                            chip(key,selection:$recipe.seasonings)
                        }
                    }
                    customSpices
                    ForEach(recipe.seasonings,id:\.self) { key in
                        SpiceAmount(name:key,values:$recipe.seasoningAmounts)
                    }
                    Text("點綴").font(.headline)
                    LazyVGrid(columns:tiles) {
                        ForEach(Recipe.garnishes,id:\.self) { key in
                            chip(key,selection:$recipe.toppings)
                        }
                    }
                    } else if category == "自訂" {
                        ExtraEditor(recipe:$recipe)
                    } else {
                        ingredients
                    }
                    if !recipe.materials.isEmpty {
                        Text("已選  ·  " + recipe.materials.joined(separator:"、")).font(.footnote).foregroundStyle(Color.ink)
                    }
                    Button(action:advance) { Text("確認材料，安排步驟").frame(maxWidth:.infinity).recipeButton() }.disabled(incomplete)
                }.padding(20).frame(maxWidth:560)
            }.scrollDismissesKeyboard(.interactively)
            .frame(maxWidth:.infinity).background(Color.paper).foregroundStyle(Color.ink)
            .navigationTitle("1 / 2　準備材料").navigationBarTitleDisplayMode(.inline)
            .onAppear {
                guard !initialized else { return }
                initialized = true
                equipment = recipe.equipment ?? []
                steps = recipe.actions ?? []
                recipe.seasonings = recipe.seasonings.map { $0 == "胡椒" ? "胡椒粒" : $0 }
            }
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("取消") { dismiss() } }
                ToolbarItem(placement:.confirmationAction) { Button("下一步",action:advance).disabled(incomplete) }
            }
            .navigationDestination(isPresented:$nextPage) {
                StepBuilder(recipe:$recipe,steps:$steps,equipment:$equipment,save:save)
            }
        }
    }

    private var incomplete: Bool {
        loading || recipe.title.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty ||
        (recipe.ingredients.isEmpty && (recipe.extras ?? []).isEmpty)
    }
    private func advance() {
        if steps.isEmpty && !store.book.recipes.contains(where:{$0.id == recipe.id}) {
            steps = recipe.baseSteps
        }
        for i in steps.indices {
            steps[i].inputs.removeAll { !recipe.materials.contains($0) }
            if !steps[i].inputs.contains("雞蛋") {
                steps[i].method = steps[i].generalMethod
            }
        }

        nextPage = true
    }
    private func save() {
        recipe.equipment = equipment
        var amounts = recipe.seasoningAmounts ?? [:]
        for key in recipe.seasonings where amounts[key] == nil { amounts[key] = "適量" }
        recipe.seasoningAmounts = amounts.filter { recipe.seasonings.contains($0.key) }
        steps.removeAll { $0.inputs.isEmpty && ["清洗","切","醃製"].contains($0.method) }
        recipe.author = recipe.author ?? store.book.profile
        if !steps.isEmpty {
            for i in steps.indices {
                steps[i].applyDefaults()
            }
            recipe.actions = steps
            recipe.directions = recipe.displayedSteps
            recipe.style = steps.contains { ["煎炒","炒蛋","荷包蛋"].contains($0.method) } ? .fry : .salad
        }
        if let i = store.book.recipes.firstIndex(where:{$0.id == recipe.id}) { store.book.recipes[i] = recipe }
        else { store.book.recipes.insert(recipe,at:0) }
        onSave()
        dismiss()
    }
    private var customSpices: some View {
        VStack(alignment:.leading) {
            ForEach(recipe.seasonings.filter { !Recipe.spices.contains($0) },id:\.self) { name in
                HStack {
                    SeasoningIcon(name:name,bottle:recipe.bottles?[name]).frame(width:40,height:44)
                    Text(name)
                    Spacer()
                    Button("編輯") {
                        editingSpice = name
                        bottle = recipe.bottles?[name] ?? 3
                        spice = name
                    }
                    Button("移除") {
                        recipe.seasonings.removeAll { $0 == name }
                        recipe.bottles?[name] = nil
                        if editingSpice == name { editingSpice = nil; spice = "" }
                    }
                }
            }
            HStack {
                ForEach(3...5,id:\.self) { n in
                    Button { bottle = n } label: {
                        SheetIcon(sheet:"spices2",index:n).frame(height:58).choiceTile(bottle == n)
                    }.accessibilityLabel(["醬料罐","擠壓瓶","粉罐"][n-3])
                }
            }
            HStack {
                TextField("自訂調味料名稱",text:$spice)
                let name = spice.trimmingCharacters(in:.whitespacesAndNewlines)
                Button(editingSpice == nil ? "加入" : "更新") {
                    if let old = editingSpice, let i = recipe.seasonings.firstIndex(of:old) {
                        recipe.seasonings[i] = name
                        recipe.bottles?[old] = nil
                        if let dose = recipe.seasoningAmounts?.removeValue(forKey:old) { recipe.seasoningAmounts?[name] = dose }
                        for j in steps.indices {
                            if let dose = steps[j].doses?.removeValue(forKey:old) { steps[j].doses?[name] = dose }
                            steps[j].inputs = steps[j].inputs.map { $0 == old ? name : $0 }
                        }
                    } else { recipe.seasonings.append(name) }
                    editingSpice = nil
                    var icons = recipe.bottles ?? [:]
                    icons[name] = bottle
                    recipe.bottles = icons
                    spice = ""
                }.disabled(name.isEmpty || (recipe.materials.contains(name) && editingSpice != name) || Recipe.spices.contains(name))
            }.padding().choiceTile(false)
        }
    }

    private var authorChoices: some View {
        ScrollView(.horizontal,showsIndicators:false) {
            HStack {
                Text("作者").bold()
                ForEach(Array(store.book.people.enumerated()),id:\.offset) { _, person in
                    Button { recipe.author = person } label: {
                        HStack {
                            Portrait(profile:person).frame(width:38,height:38)
                            Text(person.name).font(.caption.bold())
                        }.padding(6).choiceTile((recipe.author ?? store.book.profile) == person)
                    }
                }
            }.padding(3)
        }
    }

    private var ingredients: some View {
        VStack(alignment:.leading,spacing:12) {
            Text("食材  ·  一人份").font(.headline)
            LazyVGrid(columns:tiles,spacing:10) {
                ForEach(Ingredient.allCases.filter { $0.group == category }) { food in
                    let count = amount(food)
                    Button { count.wrappedValue = count.wrappedValue == 0 ? 1 : 0 } label: {
                        VStack {
                            FoodThumbnail(key:food.rawArt).frame(height:58)
                            Text(food.title).font(.subheadline.bold())
                        }.padding(.vertical,10).choiceTile(count.wrappedValue > 0)
                    }.buttonStyle(.plain)
                }
            }
            ForEach(recipe.ingredients.filter { $0.food.group == category }) { portion in
                HStack {
                    Button("移除",systemImage:"xmark.circle.fill") { amount(portion.food).wrappedValue = 0 }
                        .labelStyle(.iconOnly)
                    Stepper(portion.text(1),value:amount(portion.food),in:1...30)
                }.padding(10).background(.white.opacity(0.8),in:Capsule())
            }
        }
    }

    private func chip(_ key:String,selection:Binding<[String]>) -> some View {
        let binding = selected(key,in:selection)
        return Button { binding.wrappedValue.toggle() } label: {
            VStack(spacing:4) {
                if Recipe.spices.contains(key) { SeasoningIcon(name:key).frame(width:30,height:40) }
                else { FoodThumbnail(key:key).frame(height:40) }
                Text(Recipe.garnishes.contains(key) ? Recipe.garnish(key) : key)
            }.font(.subheadline.bold()).frame(height:78).choiceTile(binding.wrappedValue)
        }
    }
    func amount(_ food:Ingredient) -> Binding<Int> {
        Binding(get:{recipe.ingredients.first(where:{$0.food == food})?.count ?? 0},set:{ count in
            if let i = recipe.ingredients.firstIndex(where:{$0.food == food}) {
                if count == 0 { recipe.ingredients.remove(at:i) } else { recipe.ingredients[i].count = count }
            } else if count > 0 { recipe.ingredients.append(Portion(food:food,count:count)) }
        })
    }
    func selected(_ key:String,in list:Binding<[String]>) -> Binding<Bool> {
        Binding(get:{list.wrappedValue.contains(key)},set:{ enabled in
            if enabled && !list.wrappedValue.contains(key) { list.wrappedValue.append(key) }
            if !enabled { list.wrappedValue.removeAll { $0 == key } }
        })
    }
}

private struct ExtraEditor: View {
    @Binding var recipe: Recipe
    @State private var name = ""
    @State private var unit = ""
    var body: some View {
        VStack(alignment:.leading) {
            Text("自訂食材").font(.headline)
            HStack {
                TextField("例如豆腐",text:$name)
                TextField("單位",text:$unit).frame(width:56)
                Button("加入") {
                    var items = recipe.extras ?? []
                    items.append(ExtraFood(name:name,unit:unit.isEmpty ? "份" : unit))
                    recipe.extras = items
                    name = ""
                    unit = ""
                }.disabled(name.trimmingCharacters(in:.whitespaces).isEmpty)
            }.padding(12).choiceTile(false)
            ForEach(recipe.extras ?? []) { item in
                HStack {
                    Button("移除",systemImage:"xmark.circle") { recipe.extras?.removeAll { $0.id == item.id } }.labelStyle(.iconOnly)
                    Stepper("\(item.name) \(item.amount) \(item.unit)",value:Binding(get:{item.amount},set:{ amount in
                        if let i = recipe.extras?.firstIndex(where:{$0.id == item.id}) { recipe.extras?[i].amount = amount }
                    }),in:1...30)
                }
            }
            if !(recipe.extras ?? []).isEmpty { Text("請在自訂步驟寫下做法，沒有動畫的部分由作者說明。").font(.caption) }
        }
    }
}

private struct StepBuilder: View {
    @Binding var recipe: Recipe
    @Binding var steps: [KitchenAction]
    @Binding var equipment:[String]
    let save: () -> Void
    private var issue: String? {
        guard !steps.isEmpty else { return nil }
        var active = false
        for (i,step) in steps.enumerated() {
            if step.inputs.isEmpty && ["清洗","切","醃製"].contains(step.method) { continue }
            active = true
            let prefix = "第 \(i+1) 步"
            if step.method.isEmpty { return prefix + "還沒選做法" }
            if ["荷包蛋","炒蛋","水煮蛋","打蛋"].contains(step.method) && !step.inputs.contains("雞蛋") { return prefix + "需要選取雞蛋" }
            if step.inputs.isEmpty { return prefix + "還沒選材料" }
            if step.method != "調味" && step.method != "自訂" && step.inputs.allSatisfy(recipe.seasonings.contains) { return prefix + "還需要選食材" }
            if !step.valid { return prefix + "請填寫自訂做法" }
        }
        return active ? nil : "請至少安排一個有材料的步驟"
    }
    private var blocked: Bool { issue != nil }

    private func splitEgg(at index:Int, method:String) {
        steps[index].inputs.removeAll { $0 == "雞蛋" }
        steps[index].batches?["雞蛋"] = nil
        steps[index].boilTimes?["雞蛋"] = nil
        if steps[index].method == "炒蛋" {
            steps[index].method = "煎炒"
            steps[index].finishCue = nil
        }
        steps.insert(KitchenAction(inputs:["雞蛋"],method:method),at:index+1)
    }

    var body: some View {
        ScrollView {
            VStack(alignment:.leading,spacing:18) {
                Text(recipe.title).font(.title.bold())
                DisclosureGroup("準備用具（已選 \(equipment.count) 件）") {
                    Text("準備用具").font(.headline)
                    LazyVGrid(columns:tiles,spacing:10) {
                        ForEach(KitchenAction.tools,id:\.self) { key in
                            let active = Binding(get:{equipment.contains(key)},set:{ enabled in
                                if enabled { equipment.append(key) } else { equipment.removeAll { $0 == key } }
                            })
                            Button { active.wrappedValue.toggle() } label: {
                                VStack {
                                    ToolIcon(name:key).frame(height:60)
                                    Text(key).font(.caption.bold())
                                }.padding(8).choiceTile(active.wrappedValue)
                            }
                        }
                    }
                }
                Text("未選材料的清洗、切菜和醃製會略過。分鐘數只會寫進食譜，播放時使用短動畫。").font(.caption)
                if steps.isEmpty {
                    Text("保留原本的料理流程，或重新安排步驟。")
                    ForEach(Array((recipe.directions ?? []).enumerated()),id:\.offset) { i,line in Text("\(i+1)  \(line)") }
                    Button("重新安排四個步驟") { steps = recipe.baseSteps }
                }
                ForEach($steps) { $step in
                    let index = steps.firstIndex { $0.id == step.id } ?? 0
                    VStack(alignment:.leading,spacing:12) {
                        ActionFields(step:$step,materials:recipe.materials,spices:recipe.seasonings,
                                     defaults:recipe.seasoningAmounts ?? [:],number:index+1,splitEgg:{ splitEgg(at:index,method:$0) }) {
                            if index > 0 {
                                Button("上移",systemImage:"arrow.up") { steps.swapAt(index,index-1) }.labelStyle(.iconOnly)
                            }
                            if steps.count > 1 {
                                Button("刪除",systemImage:"trash") { steps.remove(at:index) }.labelStyle(.iconOnly)
                            }
                        }
                    }.padding().background(index.isMultiple(of:2)
                        ? Color(red:1,green:0.90,blue:0.82)
                        : Color(red:0.86,green:0.94,blue:0.89),in:RoundedRectangle(cornerRadius:22))
                }
                Button("新增步驟",systemImage:"plus.circle.fill") { steps.append(KitchenAction()) }
                if steps.isEmpty && recipe.style == .fry {
                    TextField("完成提示",text:$recipe.cue)
                }
                if let issue { Label(issue,systemImage:"exclamationmark.circle").foregroundStyle(Color.clay) }
                Button(action:save) { Text("儲存食譜").frame(maxWidth:.infinity).recipeButton() }
                    .disabled(blocked).opacity(blocked ? 0.45 : 1)
            }.padding().frame(maxWidth:560)
        }.frame(maxWidth:.infinity).background(Color.paper)
        .navigationTitle("2 / 2　安排步驟").navigationBarTitleDisplayMode(.inline)
        .toolbar { Button("儲存",action:save).disabled(blocked) }
    }
}

private struct ActionFields<Controls:View>: View {
    @Binding var step: KitchenAction
    let materials: [String]
    let spices:[String]
    let defaults:[String:String]
    let number:Int
    let splitEgg: (String) -> Void
    @ViewBuilder let controls: () -> Controls
    @State private var picking = false
    @State private var expanded = true
    private var foods:[String] { step.inputs.filter { !spices.contains($0) } }
    private var choices:[String] {
        if ["荷包蛋","水煮蛋","打蛋"].contains(step.method) { return materials.filter { $0 == "雞蛋" } }
        return materials.filter { !spices.contains($0) }
    }
    private var question:String {
        if step.isCut { return "要切哪些食材？" }
        if step.isFry || step.stew { return "哪些食材要入鍋？" }
        if ["荷包蛋","水煮蛋","打蛋"].contains(step.method) { return "選擇要使用的雞蛋" }
        if step.boils { return "依序選擇要煮的食材" }
        if step.method == "點綴" { return "想撒上哪些配料？" }
        if step.method.isEmpty { return "選擇材料" }
        return "要" + step.method + "哪些食材？"
    }
    private var preview:String {
        var copy = step
        copy.applyDefaults()
        for key in spices where copy.inputs.contains(key) {
            if copy.doses == nil { copy.doses = [:] }
            if copy.doses?[key] == nil { copy.doses?[key] = defaults[key] ?? "適量" }
        }
        return copy.line
    }
    var body: some View {
        HStack(spacing:12) {
            Text("STEP \(number)").font(.caption.bold()).foregroundStyle(Color.clay)
            methodButton
            Spacer(minLength:0)
            controls()
            Button { expanded.toggle() } label:{
                Image(systemName:expanded ? "chevron.up" : "chevron.down")
            }.accessibilityLabel(expanded ? "收合" : "展開")
        }
        if expanded && !step.method.isEmpty {
            Divider()
            if step.method != "調味" {
                HStack {
                    Text(question).font(.subheadline.bold())
                    Spacer()
                    if choices.count > 1 {
                        let all = choices.allSatisfy(step.inputs.contains)
                        Button(all ? "清除食材" : "全選食材") {
                            if all { step.inputs.removeAll(where:choices.contains); step.method = step.generalMethod }
                            else { let missing = choices.filter { !step.inputs.contains($0) }; step.inputs += missing }
                        }.font(.caption.bold())
                    }
                }
                LazyVGrid(columns:tiles,spacing:8) {
                    ForEach(choices,id:\.self) { name in
                        Button { toggle(name) } label: {
                            Text(name).font(.subheadline).frame(minHeight:42).choiceTile(step.inputs.contains(name))
                        }
                    }
                }
            }
            if foods.contains("雞蛋") && ["煎炒","水煮"].contains(step.generalMethod) {
                eggOptions
            }
            details
        }
        if step.valid {
            Text(preview).font(.subheadline).lineSpacing(4).frame(maxWidth:.infinity,alignment:.leading)
                .padding(12).background(Color.paper,in:RoundedRectangle(cornerRadius:12))
        }
    }
    private var eggOptions: some View {
        let selected = step.method == "荷包蛋" ? "荷包蛋" : step.generalMethod == "水煮" ? "水煮蛋" : "炒蛋"
        return VStack(alignment:.leading,spacing:6) {
            Text("雞蛋怎麼做？").font(.subheadline.bold())
            if foods.count == 1 {
                Picker("雞蛋做法",selection:Binding(get:{ selected },set:{ method in
                    step.method = method
                    step.minutes = nil
                    step.finishCue = nil
                    step.heat = nil
                })) {
                    ForEach(["炒蛋","荷包蛋","水煮蛋"],id:\.self) { Text($0).tag($0) }
                }.pickerStyle(.segmented)
            } else {
                Text("一起下鍋做成" + selected + "，也可以把雞蛋移到下一步。").font(.caption)
                Menu("分開做雞蛋",systemImage:"plus.rectangle.on.rectangle") {
                    ForEach(["炒蛋","荷包蛋","水煮蛋"],id:\.self) { method in
                        Button(method) { splitEgg(method) }
                    }
                }
            }
        }
    }
    private func toggle(_ name:String) {
        if step.inputs.contains(name) {
            step.inputs.removeAll { $0 == name }
            if name == "雞蛋" { step.method = step.generalMethod }
        }
        else { step.inputs.append(name) }
    }
    private var methodButton: some View {
        Button { picking = true } label: {
            HStack(spacing:5) {
                Text(step.method.isEmpty ? "選做法" : step.generalMethod).font(.headline)
                Image(systemName:"chevron.down").font(.caption)
            }.padding(.horizontal,10).frame(minHeight:40)
                .overlay(RoundedRectangle(cornerRadius:10).stroke(Color.clay))
        }.sheet(isPresented:$picking) {
            NavigationStack {
                ScrollView {
                    VStack(alignment:.leading,spacing:14) {
                        ForEach(KitchenAction.groups.indices,id:\.self) { i in
                            let group = KitchenAction.groups[i]
                            Text(group.0).font(.headline)
                            LazyVGrid(columns:tiles) {
                                ForEach(group.1.filter { $0 != "打蛋" || materials.contains("雞蛋") },id:\.self) { method in
                                    Button {
                                        if method != step.generalMethod {
                                            step.method = method
                                            step.minutes = nil
                                            step.heat = nil
                                            step.finishCue = nil
                                            if ["荷包蛋","水煮蛋","打蛋"].contains(method) { step.inputs = materials.filter { $0 == "雞蛋" } }
                                            if method == "調味" { step.inputs.removeAll { !spices.contains($0) } }
                                            if !step.acceptsSpice { step.inputs.removeAll { spices.contains($0) } }
                                        }
                                        expanded = true
                                        picking = false
                                    } label: {
                                        Text(method).frame(height:48).choiceTile(method == step.generalMethod)
                                    }
                                }
                            }
                        }
                    }.padding()
                }.background(Color.paper).navigationTitle("處理方式")
            }
        }
    }
    @ViewBuilder private var details: some View {
        if step.isCut {
            Text("切法會顯示在料理指引，動畫沿用現有素材。").font(.caption)
            ForEach(step.inputs,id:\.self) { name in
                HStack {
                    Text(name)
                    Spacer()
                    Menu {
                        ForEach(["依動畫","切片","切絲","切丁","切段","切塊","切末","切條","滾刀切"],id:\.self) { cut in
                            Button(cut) {
                                var cuts = step.cutsByName ?? [:]
                                cuts[name] = cut == "依動畫" ? nil : cut
                                step.cutsByName = cuts
                            }
                        }
                    } label: {
                        Label(step.cutsByName?[name] ?? (step.method == "切" ? "選擇切法" : step.method),systemImage:"scissors")
                    }
                }
            }
        }
        StepOptions(step:$step,foods:foods)
        if step.acceptsSpice {
            Divider()
            Text(step.method == "醃製" ? "醃料與用量" : "調味料與用量").font(.subheadline.bold())
            if spices.isEmpty { Text("可回上頁的「調味」加入調味料。").font(.caption) }
            LazyVGrid(columns:tiles,spacing:8) {
                ForEach(spices,id:\.self) { key in
                    Button { toggle(key) } label: {
                        Text(key).font(.subheadline).frame(minHeight:40).choiceTile(step.inputs.contains(key))
                    }
                }
            }
            ForEach(spices.filter(step.inputs.contains),id:\.self) { key in
                SpiceAmount(name:key,values:$step.doses,fallback:defaults[key] ?? "適量")
            }
        }
        if ["炒蛋","荷包蛋","水煮蛋"].contains(step.method) && !step.inputs.contains("雞蛋") {
            Text("請選取雞蛋，若沒有雞蛋請回上頁加入。").font(.caption)
        }
        if step.method == "自訂" { TextField("輸入處理方式",text:$step.custom).textFieldStyle(.roundedBorder) }
        DisclosureGroup("補充說明（選填）") { TextField("補充做法",text:$step.note,axis:.vertical).textFieldStyle(.roundedBorder) }.font(.subheadline)
    }
}

private struct SpiceAmount: View {
    let name: String
    @Binding var values: [String:String]?
    var fallback = "適量"
    private let units = ["茶匙","大匙","小撮","滴","克","毫升"]
    private var display: String { values?[name] ?? fallback }
    private var unit: String { units.first(where:display.hasSuffix) ?? "茶匙" }
    private var amount: Double {
        Double(display.prefix { $0.isNumber || $0 == "." }) ?? 0
    }
    private func set(_ value: String) {
        var copy = values ?? [:]
        copy[name] = value
        values = copy
    }
    private func change(_ direction: Double) {
        let delta = ["茶匙","大匙"].contains(unit) ? 0.5 : 1
        let number = amount + direction * delta
        set(number <= 0 ? "適量" : number.formatted(.number.grouping(.never).locale(Locale(identifier:"en_US"))) + " " + unit)
    }
    var body: some View {
        VStack(alignment:.leading,spacing:6) {
            HStack {
                Text(name).bold()
                Spacer()
                Button("適量") { set("適量") }.buttonStyle(.bordered)
            }
            HStack {
                Button { change(-1) } label: { Image(systemName:"minus").frame(width:38,height:40) }
                    .disabled(amount <= 0).accessibilityLabel("減少" + name)
                Text(display).monospacedDigit().frame(maxWidth:.infinity)
                Button { change(1) } label: { Image(systemName:"plus").frame(width:38,height:40) }
                    .accessibilityLabel("增加" + name)
                Menu("單位") {
                    ForEach(units,id:\.self) { item in
                        Button(item) { set((amount > 0 ? String(display.prefix { $0.isNumber || $0 == "." }) : "1") + " " + item) }
                    }
                }
            }
        }.padding(10).background(.white.opacity(0.6),in:RoundedRectangle(cornerRadius:14))
    }
}

private extension KitchenAction {
    var acceptsSpice:Bool {
        !boils && !isCut && !["清洗","去皮","切段","打蛋","過篩","盛盤","點綴","冷藏","冷凍"].contains(method)
    }
    mutating func applyDefaults() {
        if heat == "中小火" { heat = "小火" }
        if heat == "中大火" { heat = "大火" }
        if usesHeat && heat == nil { heat = stew ? "小火" : "中火" }
        if stew {
            liquid = liquid ?? "清水"
            covered = covered ?? true
        }
    }
}

private struct StepOptions: View {
    @Binding var step:KitchenAction
    let foods:[String]

    var body: some View {
        if step.isFry && foods.count > 1 {
            Divider()
            HStack {
                Text("下鍋順序").bold()
                Spacer()
                Button("全部一起下") { step.batches = nil }
            }.font(.subheadline)
            Text("選同一批的食材會一起下鍋。").font(.caption)
            ForEach(foods,id:\.self) { name in
                HStack {
                    Text(name).font(.subheadline).frame(minWidth:58,alignment:.leading)
                    Picker(name,selection:Binding(get:{step.batch(name)},set:{ batch in
                        var map = step.batches ?? [:]
                        map[name] = batch
                        step.batches = map
                    })) {
                        Text("先下").tag(0)
                        Text("再下").tag(1)
                        Text("最後下").tag(2)
                    }.pickerStyle(.segmented)
                }
            }
        }
        if step.method == "清蒸" { Text("使用電鍋，食材會依序放入，再一起蒸。").font(.caption) }
        if step.method == "蒸籠" { Text("使用竹蒸籠，適合包子、饅頭等點心。").font(.caption) }
        if step.stew { broth
            Text("完成後盛入湯碗，可在頁首「準備用具」選款式。").font(.caption)
        }
        if step.usesHeat {
            Text("火力").font(.subheadline.bold())
            Picker("火力",selection:Binding(get:{normalizedHeat},set:{step.heat = $0})) {
                ForEach(["小火","中火","大火"],id:\.self) { Text($0) }
            }.pickerStyle(.segmented)
        }
        if step.bake {
            Picker("溫度",selection:$step.temperature) {
                Text("未指定").tag(nil as Int?)
                ForEach(Array(stride(from:80,through:250,by:5)),id:\.self) { Text("\($0)°C").tag(Optional($0)) }
            }.pickerStyle(.menu)
        }
        if step.isFry {
            HStack {
                Text("煎炒到什麼程度？").font(.subheadline.bold())
                Spacer()
                Picker("完成狀態",selection:Binding(get:{step.finishCue ?? step.defaultFinish},set:{step.finishCue = $0})) {
                    ForEach(KitchenAction.finishes,id:\.self) { Text($0) }
                }.labelsHidden()
            }
        }
        if step.boils {
            Text("依點選順序分開煮。每樣撈起後，再放下一樣。").font(.caption)
            ForEach(Array(foods.enumerated()),id:\.element) { index,name in
                let n = step.boilTimes?[name] ?? step.minutes ?? 0
                Stepper(value:Binding(get:{n},set:{ value in
                    var times = step.boilTimes ?? [:]
                    times[name] = value
                    step.boilTimes = times
                }),in:0...240) {
                    Text("\(index+1). \(name)　" + (n == 0 ? "未指定時間" : "\(n) 分鐘")).font(.subheadline)
                }
            }
        } else if step.timed { time }
    }
    private var normalizedHeat:String {
        switch step.heat {
        case "中小火": return "小火"
        case "中大火": return "大火"
        default: return step.heat ?? (step.stew ? "小火" : "中火")
        }
    }
    private var broth: some View {
        VStack(alignment:.leading,spacing:10) {
            Text("湯底與用量").font(.subheadline.bold())
            Picker("湯底",selection:Binding(get:{step.liquid ?? "清水"},set:{step.liquid = $0})) {
                ForEach(["清水","高湯","牛奶","椰奶"],id:\.self) { Text($0) }
            }.pickerStyle(.segmented)
            Stepper(step.milliliters.map { "\($0) ml" } ?? "適量",value:Binding(get:{step.milliliters ?? 0},set:{step.milliliters = $0 == 0 ? nil : $0}),in:0...5000,step:50)
            Toggle("加蓋燉煮",isOn:Binding(get:{step.covered ?? true},set:{step.covered = $0}))
        }
    }
    private var presets:[Int] {
        if step.stew { return [15,30,45,60,90] }
        if step.bake || ["醃製","清蒸","蒸籠"].contains(step.method) { return [5,10,15,20,30] }
        if ["冷藏","冷凍","發酵"].contains(step.method) { return [30,60,120,240,480] }
        return [1,3,5,10,15]
    }
    private var time: some View {
        let current = step.minutes ?? 0
        return VStack(alignment:.leading,spacing:8) {
            Stepper(value:Binding(get:{current},set:{step.minutes = $0 == 0 ? nil : $0}),in:0...1440) {
                Text(current == 0 ? step.method + "多久？" : "\(step.method) \(current) 分鐘").font(.subheadline.bold())
            }
            if current > 0 { Button("不指定時間") { step.minutes = nil }.font(.caption) }
            HStack {
                ForEach(presets,id:\.self) { n in
                    Button { step.minutes = n } label: {
                        Text("\(n) 分").font(.caption).frame(height:32).choiceTile(n == current)
                    }
                }
            }
        }
    }
}
