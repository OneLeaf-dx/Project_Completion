<a id="english"></a>

**English** | [中文](#zh-tw)

# Nocturne design system

Nocturne is a quiet, compact dark interface: a near-neutral blue-grey ground, Inter at medium weight, soft 8px radii and an accent used as a line and a glow rather than a flood. Rules fade to transparent at their ends — over 48px a side — rather than stopping cleanly; short accent marks stay solid. Contrast comes from the tonal ramps, not from saturation, and photographs blend into the page with their dark values falling away.

## Import scope (this repo)

Only the token sheet and this guide were imported into `Citrus_Pest_and_Disease_Tools`:
`styles.css` and `readme.md` (plus `_ds_manifest.json` and an empty `_ds_bundle.js`).
The foundation pages, component pages, `theme.json`, `theme.html`, `thumbnail.html`,
`templates/` and `assets/` are **not** in this repository — the sections below describe
the full Nocturne system, so treat any reference to those files as "not available here,
re-export the design system if you need it".

## How to use this

- Link the one stylesheet from every page — `<link rel="stylesheet" href="styles.css">` (adjust the relative path) — and take every color, font, spacing, radius and shadow from its variables (`var(--color-*)`, `var(--font-*)`, `var(--space-*)`, `var(--radius-*)`, `var(--shadow-*)`). Never hard-code a hex, a font name or a px value the tokens already carry.
- Build with the classes below rather than inventing parallel ones. (The component pages that would let you view source and copy the markup were not imported — `styles.css` is the authority here.)
- To change the look, edit the tokens at the top of `styles.css` — this guide reads from them — and keep the written guidance in step so it doesn't drift from what the CSS actually does. (`theme.json`, the machine-readable record these files were derived from, was not imported.)

## Direction

Left-aligned, asymmetric layouts. Flush-left headings; content hugs the left edge with whitespace on the right. Buttons are outlined (1px accent border on transparent), not solid-filled. In decks, section dividers lift to a saturated deep-indigo ground (the `--color-section` tokens — saturation as presence, at slide scale), and the landing template's one full-bleed stat band makes the same presence move at page scale; everywhere else grounds stay desaturated, with soft gradient depth rather than flat fills. Wrap hero and inline images in the `.lighten` class — `mix-blend-mode: lighten` blends them into whatever the page paints behind them: anything darker than the backdrop falls away, so on a dark page a black photo background disappears entirely. Prefer photographs shot on dark or black backgrounds.

## Color

A dark ground (`--color-bg` #161826) with `--color-text` #e9e9ed and a single accent #9184d9 — a blurple in the product's own Pro-accent hue, at the chroma that hue carries in the app, so the accent reads as an accent against the desaturated ramps (this is a mono scheme: no second accent was chosen — the `--color-accent-2-*` variables carry a machine-derived stand-in kept only so both sets resolve; treat them as one role). Each role carries a 100–900 tonal ramp (`--color-neutral-100` … `--color-accent-2-900`) generated in OKLCH on a shared perceptual lightness scale, so the same step of any ramp has the same visual weight. On this dark ground use the dark steps (700–900) for tinted fills, hovers and subtle borders, 500 as the role's base, and the light steps (100–300) for text on those tints and for pressed states; prefer ramp steps over ad-hoc `color-mix()`. For elevation use `--shadow-sm/md/lg` (already tuned to the ground) rather than ad-hoc box-shadows.

## Type

Inter for headings over Inter for body text, loaded as `--font-heading` / `--font-body`. Density 0.70× and radius 8px are already baked into the `--space-*` / `--radius-*` scales — use the variables, not raw numbers.

## Icons

Use Phosphor icons (https://phosphoricons.com) throughout.

## Interaction states

Interactive states are themed, never browser defaults: give every interactive element a `:hover` tint and a pressed state from the accent ramp (one step past the base — `--color-accent-600` on a light ground, `--color-accent-400` on a dark one, or a `color-mix()` tint for outlined/ghost variants), and style keyboard focus with `:focus-visible { outline: 2px solid var(--color-accent); outline-offset: 2px; }` — never leave the default blue focus ring.

## Components

| Class | What it is |
| --- | --- |
| `.btn` with `.btn-primary`, `.btn-secondary`, `.btn-ghost`, `.btn-icon`, `.btn-block` | Actions — the primary is an accent outline, never a fill |
| `.tag` with `.tag-accent`, `.tag-accent-2`, `.tag-neutral`, `.tag-outline` | Small labels tinted from the ramps (mono palette: accent-2 reads the same as accent) |
| `.field` + `label`, `.input`, `.radio` + `.dot`, `.seg` + `.seg-opt` | Form fields and choices on native elements — no script |
| `.card` with `.card-kicker`, `.card-title`, `.card-body`, `.card-meta`; `.elev-sm/md/lg` | Surface-filled content cards; elevation utilities |
| `.nav` + `.nav-brand` | The header bar |
| `.table` | Data tables with themed header and row rules |
| `.dialog-backdrop` + `.dialog` (+ `.dialog-title/-body/-actions`) | A modal at the top elevation |
| `.hr` | A horizontal rule — present, but this system prefers whitespace; avoid it |
| `.lighten` | The image wrapper — every content photograph goes through it |

States are built in: hovers and pressed states come from the accent ramp, keyboard focus is the 2px accent `:focus-visible` ring, `::selection` is an accent tint, and disabled controls drop to 45% opacity. Don't restyle them per page. The accent-to-ground pair is tuned to at least 3:1 — enough for icons, large text and interface chrome, not for body copy — so for paragraph-size text in the accent use a deep ramp step (`--color-accent-300` on this ground) rather than the accent itself.

## Do

- Keep chroma low outside the accent; lean on the `--color-neutral-*` steps for surfaces, borders and muted text.
- Use the compact spacing scale (density 0.7×) — this system is dense on purpose.
- Outline primary actions and let `:focus-visible` carry the accent.
- Put photographs through the `.lighten` wrapper and prefer subjects shot on dark backgrounds.

## Don't

- Do not flood large areas with the accent or any saturated fill — the exceptions are the deck section-divider ground and the landing template's stat band (both `--color-section`), saturated fields carried as presence (the accent carries its chroma in lines and marks, never as a flood).
- Do not use pure black or pure white — every value comes from the ramps. (Shade is the exception, as in the shadow tokens: ambient darkness mixed from black is a shadow, not a color.)
- Do not stack heavy shadows; on a dark ground elevation is an edge plus ambient darkness.
- Do not bolden headings past their 500 weight — hierarchy here is size and space.

## Files

Present in this repository:

- `styles.css` — the only stylesheet: the token sheet (`:root` variables, ramps, base type) plus the component layer. Link it from every page.
- `readme.md` — this guide.
- `_ds_manifest.json` — the token list and card index the design canvas reads.
- `_ds_bundle.js` — the component bundle; empty here, since no components were exported.
- `_adherence.oxlintrc.json` — an oxlint ruleset that flags raw hex/px/font-family literals. This project has no lint toolchain (see CLAUDE.md), so nothing runs it; it is kept as a written statement of the system's constraints.

Not imported (part of the full Nocturne export, re-export the design system if you need them):
`theme.json`, `theme.html`, `thumbnail.html`, `foundations/*.html`, `components/*.html`, `templates/deck/`, `templates/landing/`, `assets/photo.jpg`.

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# Nocturne 設計系統

Nocturne 是安靜、緊湊的深色介面：接近中性的藍灰底色、中等字重的 Inter、8px 的柔和圓角，強調色只用在線條與光暈，不大面積鋪色。分隔線在兩端淡出成透明（每邊超過 48px），不是乾脆地截斷；短的強調記號維持實色。對比來自色階的明暗，而不是飽和度；照片會融進頁面，暗部自然消失。

## 匯入範圍（本儲存庫）

匯入 `Citrus_Pest_and_Disease_Tools` 的只有 token 表與這份說明：
`styles.css` 與 `readme.md`（另有 `_ds_manifest.json` 與空的 `_ds_bundle.js`）。
基礎頁面、元件頁面、`theme.json`、`theme.html`、`thumbnail.html`、
`templates/` 與 `assets/` **不在**本儲存庫——以下各節描述的是完整的 Nocturne 系統，
提到這些檔案時請當作「這裡沒有，需要時重新匯出設計系統」。

## 使用方式

- 每一頁都連結同一個樣式表：`<link rel="stylesheet" href="styles.css">`（相對路徑自行調整），所有顏色、字型、間距、圓角與陰影都取自它的變數（`var(--color-*)`、`var(--font-*)`、`var(--space-*)`、`var(--radius-*)`、`var(--shadow-*)`）。token 已有的色碼、字型名稱或 px 值，一律不要寫死。
- 用下面列的 class 組畫面，不要另外發明平行的 class。（可以檢視原始碼、複製標記的元件頁面沒有匯入，這裡以 `styles.css` 為準。）
- 要改外觀時，修改 `styles.css` 開頭的 token（這份說明照它們寫），並同步更新文字說明，免得和 CSS 實際的行為脫節。（這些檔案的機器可讀來源 `theme.json` 沒有匯入。）

## 設計方向

靠左、不對稱的版面。標題齊左；內容貼著左邊，右側留白。按鈕用外框（透明底加 1px 強調色邊框），不用實心填色。簡報的章節分隔頁提升為飽和的深靛藍底（`--color-section` token：在投影片的尺度以飽和度營造存在感），landing 樣板唯一一條滿版數據帶在頁面尺度做同樣的事；其他地方的底色都維持低飽和，用柔和的漸層製造層次，不用平塗。主視覺與內文圖片包在 `.lighten` class 裡——`mix-blend-mode: lighten` 讓圖片融進頁面背後畫的東西：比背景暗的部分會消失，所以在深色頁面上，照片的黑色背景會完全不見。照片盡量選在深色或黑色背景上拍攝的。

## 顏色

深色底（`--color-bg` #161826）配 `--color-text` #e9e9ed，只有一個強調色 #9184d9——產品本身 Pro 強調色色相的藍紫色，彩度與 App 中該色相相同，讓它在低飽和的色階上讀得出是強調色（這是單色配色：沒有選第二個強調色，`--color-accent-2-*` 變數放的是機器推導的替代值，只為了讓兩組變數都能解析，請當成同一個角色）。每個角色都有 100–900 的色階（`--color-neutral-100` … `--color-accent-2-900`），在 OKLCH 中以共用的感知亮度刻度產生，所以任何色階的同一級視覺重量相同。在這個深色底上，深的級數（700–900）用於染色填色、hover 與淡邊框，500 是該角色的基準色，淺的級數（100–300）用於染色底上的文字與按下狀態；優先用色階而不是臨時的 `color-mix()`。高度層次用 `--shadow-sm/md/lg`（已針對底色調好），不要臨時寫 box-shadow。

## 字型

標題與內文都用 Inter，分別載入為 `--font-heading`／`--font-body`。密度 0.70× 與 8px 圓角已經寫進 `--space-*`／`--radius-*` 刻度——請用變數，不要寫數字。

## 圖示

一律使用 Phosphor icons（https://phosphoricons.com）。

## 互動狀態

互動狀態都有主題樣式，不用瀏覽器預設：每個可互動元素都要有 `:hover` 染色，以及取自強調色色階的按下狀態（比基準色多一級——淺色底用 `--color-accent-600`、深色底用 `--color-accent-400`，外框／ghost 變體用 `color-mix()` 染色）；鍵盤焦點的樣式是 `:focus-visible { outline: 2px solid var(--color-accent); outline-offset: 2px; }`——絕不留下預設的藍色焦點框。

## 元件一覽

| Class | 是什麼 |
| --- | --- |
| `.btn` 搭配 `.btn-primary`、`.btn-secondary`、`.btn-ghost`、`.btn-icon`、`.btn-block` | 動作按鈕——primary 是強調色外框，絕不實心填色 |
| `.tag` 搭配 `.tag-accent`、`.tag-accent-2`、`.tag-neutral`、`.tag-outline` | 以色階染色的小標籤（單色配色：accent-2 看起來和 accent 相同） |
| `.field` + `label`、`.input`、`.radio` + `.dot`、`.seg` + `.seg-opt` | 建在原生元素上的表單欄位與選項——不需要 script |
| `.card` 搭配 `.card-kicker`、`.card-title`、`.card-body`、`.card-meta`；`.elev-sm/md/lg` | 以表面色填底的內容卡片；高度層次的工具 class |
| `.nav` + `.nav-brand` | 頁首列 |
| `.table` | 表頭與列分隔線都套用主題的資料表 |
| `.dialog-backdrop` + `.dialog`（+ `.dialog-title/-body/-actions`） | 最高層次的對話框 |
| `.hr` | 水平分隔線——有提供，但這個系統偏好留白，請避免使用 |
| `.lighten` | 圖片外框——每張內容照片都要經過它 |

狀態都已內建：hover 與按下狀態取自強調色色階，鍵盤焦點是 2px 強調色的 `:focus-visible` 框，`::selection` 是強調色染色，停用的控制項降到 45% 不透明度。不要逐頁重設這些樣式。強調色與底色的對比調到至少 3:1——足夠用於圖示、大字與介面框架，但不夠用於內文——所以段落大小的文字要用強調色時，請用深一點的色階（在這個底色上用 `--color-accent-300`），不要直接用強調色本身。

## 應該做

- 強調色以外維持低彩度；表面、邊框與次要文字多用 `--color-neutral-*` 的級數。
- 使用緊湊的間距刻度（密度 0.7×）——這個系統刻意做得緊湊。
- 主要動作用外框，讓 `:focus-visible` 帶出強調色。
- 照片經過 `.lighten` 外框，並優先選用在深色背景上拍攝的主體。

## 不要做

- 不要用強調色或任何飽和色大面積鋪色——例外是簡報章節分隔頁的底色與 landing 樣板的數據帶（都是 `--color-section`），這兩處以飽和的色面營造存在感（強調色的彩度只放在線條與記號，絕不鋪滿）。
- 不要用純黑或純白——每個值都取自色階。（陰影是例外，如同陰影 token：由黑色調出的環境暗部是陰影，不是顏色。）
- 不要疊加厚重的陰影；在深色底上，高度層次是邊緣加上環境暗部。
- 標題的字重不要超過 500——這裡的層級靠大小與間距。

## 檔案清單

本儲存庫中有的：

- `styles.css`——唯一的樣式表：token 表（`:root` 變數、色階、基本字型）加上元件層。每一頁都要連結它。
- `readme.md`——這份說明。
- `_ds_manifest.json`——設計畫布讀取的 token 清單與卡片索引。
- `_ds_bundle.js`——元件套件；這裡是空的，因為沒有匯出元件。
- `_adherence.oxlintrc.json`——標出寫死的 hex／px／font-family 字面值的 oxlint 規則集。本專案沒有 lint 工具鏈（見 CLAUDE.md），所以沒有東西執行它；保留它作為系統限制的書面說明。

沒有匯入的（屬於完整的 Nocturne 匯出，需要時重新匯出設計系統）：
`theme.json`、`theme.html`、`thumbnail.html`、`foundations/*.html`、`components/*.html`、`templates/deck/`、`templates/landing/`、`assets/photo.jpg`。
