<a id="english"></a>

**English** | [中文](#zh-tw)

# OneLeaf (一葉知病) — research report

The complete research report of the citrus pest and disease recognition project "**OneLeaf (一葉知病)**" (CSIE class 4A, class of 2026). The system follows an on-device, offline-first design.

## Where to start

| You are | Start here |
| --- | --- |
| Want the overall results quickly | [Results overview](SUMMARY.md) — key conclusions and numbers, each paragraph linked to the original report |
| Advisor, judge, agricultural researcher | [Research report overview](citrus-pest-recognition/README.md) — the three system modules, the purpose of each of the nine chapters and all sub-documents |
| Mobile / edge engineer | [RAG architecture](citrus-pest-recognition/rag/architecture.md), [Flutter implementation and module integration](citrus-pest-recognition/mobile_app/flutter_implementation.md) |
| Want the data directly | [System testing and evaluation](citrus-pest-recognition/README.md#%E7%B3%BB%E7%B5%B1%E6%B8%AC%E8%A9%A6%E8%88%87%E8%A9%95%E4%BC%B0) — TFLite benchmarks of each model and on-device measurements |
| Want the image recognition code | [`OneLeaf-dx/detection`](https://github.com/OneLeaf-dx/detection) — YOLO training, evaluation and on-phone latency measurement ｜ organization page [`OneLeaf-dx`](https://github.com/OneLeaf-dx) (in this snapshot: [`detection/`](../../detection/)) |
| AI agent or maintainer | [`AGENTS.md`](AGENTS.md) operating rules ｜ [`.agent/SPECIFICATION.md`](.agent/SPECIFICATION.md) report writing rules ｜ [`CHANGELOG.md`](CHANGELOG.md) change log (the agent files are not included in this snapshot) |

This repository was maintained jointly by people and AI agents: agents handled the mechanical upkeep of structure and naming and could draft reports from data supplied by people; descriptions and conclusions of research content were merged only after human approval.

<details>
<summary>Other notes</summary>

- **Migration notice**: this repository was originally under a personal account and was moved into the organization and renamed `report` on 2026-09-10. The old URL redirects automatically, but please update your local remote: `git remote set-url origin https://github.com/OneLeaf-dx/report.git`
- **About the data**: most report content was exported from Notion and then edited; Notion IDs were removed from the exported file names and relative links between files were rewritten. **Third-party paper PDFs in the references are not version-controlled**; official / arXiv links are given instead.
- **Change log**: every commit, by anyone or any agent, must add an entry in the fixed format at the top of [`CHANGELOG.md`](CHANGELOG.md). When it exceeds 50 entries or 50 KB, older entries are moved as a block to [`.agent/changelog_archive/`](.agent/changelog_archive/README.md).

</details>

---

<a id="zh-tw"></a>

[English](#english) | **中文**

# 一葉知病 OneLeaf — 研究報告

柑橘病蟲害辨識專題「**一葉知病**」（115 資工四A）的完整研究報告，系統採端側離線優先設計。

## 從哪裡開始讀

| 你是 | 從這裡進去 |
| --- | --- |
| 想快速看完整體成果 | [成果總覽](SUMMARY.md) — 核心結論、關鍵數字，每段附原報告連結 |
| 指導教授、評審、農業研究者 | [研究報告總覽](citrus-pest-recognition/README.md) — 系統三大模組、九章的章旨與全部子篇 |
| 行動端／邊緣端工程師 | [RAG 架構設計](citrus-pest-recognition/rag/architecture.md)、[Flutter 實作與模組整合](citrus-pest-recognition/mobile_app/flutter_implementation.md) |
| 想直接看數據 | [系統測試與評估](citrus-pest-recognition/README.md#%E7%B3%BB%E7%B5%B1%E6%B8%AC%E8%A9%A6%E8%88%87%E8%A9%95%E4%BC%B0) — 各模型 TFLite benchmark 與行動端實測 |
| 想看影像辨識模型的程式碼 | [`OneLeaf-dx/detection`](https://github.com/OneLeaf-dx/detection) — YOLO 訓練、評估與手機端延遲量測 ｜ 組織首頁 [`OneLeaf-dx`](https://github.com/OneLeaf-dx) |
| AI agent 或維護者 | [`AGENTS.md`](AGENTS.md) 操作規則 ｜ [`.agent/SPECIFICATION.md`](.agent/SPECIFICATION.md) 報告撰寫規範 ｜ [`CHANGELOG.md`](CHANGELOG.md) 異動紀錄 |

本庫由人類與 AI agent 共同維護：agent 負責結構與命名的機械性維護，也可依人類提供的數據起草報告；研究內容的敘述與結論須經人類核准後才合併。

<details>
<summary>其他說明</summary>

- **遷移公告**：本庫原本掛在個人帳號下，2026-09-10 轉入組織並改名為 `report`。舊網址會自動轉址，但請把本機 remote 換成新的：`git remote set-url origin https://github.com/OneLeaf-dx/report.git`
- **資料說明**：報告內容多數自 Notion 匯出後整理，原始匯出檔名中的 Notion ID 已移除，檔案間相對連結已一併改寫。參考文獻中的**第三方論文 PDF 未納入版本控制**，改以官方 / arXiv 連結呈現。
- **異動紀錄**：任何人或 agent 的每一次 commit，都必須在 [`CHANGELOG.md`](CHANGELOG.md) 最上方新增一筆固定格式的紀錄。累積超過 50 筆或 50KB 時，較舊的條目整段搬到 [`.agent/changelog_archive/`](.agent/changelog_archive/README.md)。

</details>
