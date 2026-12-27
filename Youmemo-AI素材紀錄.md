# Youmemo 好煮憶｜料理素材更新紀錄

本次由 Codex 協助規劃、修改 SwiftUI 程式及測試，並以 OpenAI 圖像生成工具製作下列透明 PNG。這是本批工作紀錄，未涵蓋專案先前的 AI 使用情況。

| 批次 | 用來參考風格的原圖 | 新增 Image Set | 在 App 中的用途 |
| --- | --- | --- | --- |
| 1 | 舊 beansprouts_small | 舊 beansprouts_boiled | 已在第 4 批撤換 |
| 1 | chicken_breast_small | chicken_breast_boiled_dice | 雞肉切丁後的水煮熟態 |
| 2 | broccoli_fried | shiitake_raw、shiitake_slice、shiitake_fried、shiitake_boiled | 香菇原料、切片、煎炒與湯料理 |
| 3 | broccoli_fried | ginger_raw、ginger_slice、ginger_fried | 薑原料、切片與煸炒 |

## 第 4 批｜替換來源不明的料理素材

以 OpenAI 圖像生成工具從文字製作全新圖板，未將原網路圖片提供給模型。熟豆芽以本批新生豆芽圖為參考。用 Swift 與 Core Graphics 切分圖板、定位、旋轉、組合炒料與打蛋動畫，依舊版畫布位置輸出。沿用以下 36 個名稱。

- 番茄及小黃瓜各 9 張：tomato、cucumber 的 s1 至 s4、small 與 fried_b1 至 fried_b4。
- 雞蛋 7 張：egg_break_1、egg_break_2、egg_fried1、egg_fried_b1 至 egg_fried_b4。
- 打蛋碗 6 張：pot_no、pot_egg_1、pot_egg_2、pot_egg_pour_1 至 pot_egg_pour_3。
- 餐盤 3 張：plate1、plate2、plate3。豆芽 2 張：beansprouts_small、beansprouts_boiled。

原檔備份在「本機備份-勿發布」。舊素材清冊、簡報及截圖可能含舊圖，公開前需另行檢查。此批不涵蓋攪拌筷、蝦仁、粄條、鍋具及其他既有插圖的來源確認。

## 功能與驗收

- Recipes.swift 新增香菇與薑的狀態、份量、分組及三份料理範本。乾熱烹調暫借煎炒圖，薑的濕熱烹調沿用切片圖。
- CookbookView.swift 在「我的食譜」右上角的「＋」提供家常菜範本。選取後可先編輯，儲存才寫入個人食譜。
- CookingStage.swift 讓新豆芽圖沿用原本的擺盤中心。既有圖集檔案與存檔格式維持原樣。
- Swift 模型測試涵蓋三份範本的 JSON 往返、煎炒與水煮圖對應、豆芽生熟狀態。
- 待真機確認：涼拌粄條的豆芽位置、香菇與青江菜的遮擋、雞丁入湯後的顯示和薑片的大小。生成圖可依手繪風格再調整。
