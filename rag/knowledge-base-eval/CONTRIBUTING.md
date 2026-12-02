# 知識庫修改規則

知識庫只在這個 repo 修改。APP 與 citrus-rag-mobile 的 `assets/knowledge/citrus_hierarchical_kb.json` 只做逐位元同步，不在下游改內容。

## 範圍

只收以下 10 類的內容，不新增範圍以外的主題（例如黃龍病、銹蟎）：
- 四病：油斑病、潰瘍病、煤煙病、黑點病
- 四蟲：介殼蟲、潛葉蛾、薊馬、蚜蟲
- 二健康：茂谷柑、椪柑

## 來源準則

| 等級 | 用途 | 網站 |
|---|---|---|
| A 法規登記 | 藥名、含量、劑型、倍數、安全採收期的**唯一依據** | 農業部動植物防疫檢疫署 農藥資訊服務網 `pesticide.aphia.gov.tw` |
| B 政府研究推廣 | 病徵、生態、發生時期、非藥劑防治、栽培管理 | 見下方清單 |
| C 學術 | 只用於病原學名、生物學與藥害機制；不作為台灣的用藥依據 | 有 DOI 的同儕審查期刊、CABI、EPPO、大學推廣出版品（UF/IFAS） |

B 級網站：
- 農業知識入口網 `kmweb.moa.gov.tw`（只採機關發布的文章與主題館）
- 農業藥物試驗所（植物保護手冊、植物保護資訊系統）
- 防檢署植物保護圖鑑
- 農業試驗所
- 各區農業改良場

白名單寫在 `scripts/validate_kb.py` 的 `DOMAINS`。

**不採用**
- 農業知識家問答（`knowledge_view.php`，使用者回答）
- 部落格、論壇、中國大陸網站（用語與法規不同）
- 農藥廠商與經銷商頁面、新聞轉載、維基百科
- AI 產生的內容

**來源衝突時**
- 用藥：以 A 級為準。
- 其他內容：以發布日期**最新**的來源為準，同樣新的優先採用地區相符的 B 級來源；較舊的說法在查核報告註明。
- 仍無法判斷：不寫進切片，列入查核報告的「待專家確認」。

## 每筆來源要能被查證

**`sources.json` 的每個來源**必須有：
- `tier`、`publisher`、`title`、`url`
- `accessed`（查詢日期，YYYY-MM-DD）
- 查得到時也要填 `published` 或 `updated`
- A 級另有 `registration`（登記快照路徑）與 `bug_codes`（查詢用的病蟲害代碼）

**切片的 `sources` 引用方式有兩種**：

| 引用種類 | 格式 |
|---|---|
| 一般來源 | `{"id": 來源 id, "locator": 段落或頁碼, "quote": 原文摘錄}`，摘錄要逐字照抄、50 字以內 |
| 登記資料 | `{"id": "aphia-…", "rows": ["普通名稱\|含量開頭\|劑型代碼\|稀釋倍數\|安全採收期"]}` |

登記資料的例子：`"氫氧化銅|77|WP|700|"`，最後一欄空白表示不比對安全採收期。

## 切片寫法

**病徵欄**
- 只放病徵，或這筆切片的適用情境。
- 不要寫成模型容易讀反的句子。例如「採收前施藥極易造成農藥殘留」曾被模型改寫成「應立即施用化學農藥」。

**用藥**
- 只寫登記在柑桔類、而且對應這個病蟲害的藥劑，每筆最多 2 種。
- 格式：「含量＋藥名＋劑型全名＋倍數（安全採收期 N 天）」，倍數照登記寫單一數值，不寫範圍。
- 句末加上「實際用藥以農藥資訊服務網最新登記為準」。
- 登記快照超過 365 天就要重查：
  ```bash
  python scripts/update_registrations.py
  ```

**id**
- 既有 id 不改名，APP 測試有引用。
- 新增切片用新的 id，前綴要對應病蟲害（例如 `aphids_`），APP 用前綴分組。

## 原典 md（`data/knowledge/{diseases,pests,crops}/*.md`）

- frontmatter 要有 `sources`（來源 id 的 JSON 陣列）與 `registrations`（登記快照名稱的 JSON 陣列，例如 `["canker"]`；沒有用藥就寫 `[]`）。
- 每段句尾標上〔來源 id〕；用到的 id 都要列在 frontmatter 的 `sources`。
- 用藥句的寫法和切片相同，會比對 `registrations` 列出的整份登記快照。
- `scripts/rag_pipeline_demo.py` 會讀取 `data/knowledge/` 底下所有 md，所以說明文件不要放在這個資料夾。

## Commit 訊息

修改 `data/knowledge/` 的每個 commit，都要至少有一行「來源」。知識庫內容有變動時，也要一併更新 `docs/kb_changelog.md`。

```
知識庫：修正薊馬的登記用藥

- thrips_phi_safety：2.5% 賜諾殺（未登記於柑桔類）改為 11.7% 賜諾特水懸劑 4000 倍（6 天）
來源：https://pesticide.aphia.gov.tw/information/Query/BugFarmUserange/?farm=D17&bug=A06（農業部動植物防疫檢疫署，查詢 2026-09-30）
```

## 檢查

```bash
python scripts/validate_kb.py
```

**檢查項目**
- 欄位齊全、id 不重複
- 出處都在 `sources.json`，網域在白名單內
- 原文摘錄在 50 字以內
- 登記列存在於快照中
- 用藥句（藥名＋倍數）都對得上引用的登記列，藥名在全國農藥名稱清單內

另外檢查 commit 訊息：

```bash
python scripts/validate_kb.py --commits origin/main..HEAD
```

PR 與 push 到 main 時，GitHub Actions（`.github/workflows/kb-check.yml`）會自動執行這兩項檢查。

## 同步到 APP 與 citrus-rag-mobile

1. 合併到 main 後，把 `data/knowledge/citrus_hierarchical_kb.json` 原封不動複製到下游的 `assets/knowledge/`。
2. 下游 commit 訊息寫：`同步知識庫 <上游 commit 前 7 碼>（SHA-256 <前 8 碼>）`。
3. SHA-256 以 LF 換行計算。`.gitattributes` 已固定這些檔案用 LF。
