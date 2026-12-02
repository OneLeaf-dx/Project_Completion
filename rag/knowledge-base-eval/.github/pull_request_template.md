## 改了什麼

<!-- 切片 id 與改動重點；知識庫內容有變動時請同步更新 docs/kb_changelog.md -->

## 知識庫檢查清單（有改到 data/knowledge/ 才需要）

- [ ] 內容在四病四蟲二健康範圍內
- [ ] 新內容都附了 A／B／C 級來源，引用了 `sources.json` 的 id、定位與 50 字內的原文摘錄
- [ ] 用藥只寫柑桔類有登記的藥劑，倍數與安全採收期照登記快照；每筆最多 2 種
- [ ] 登記快照在 365 天內（超過就先執行 `python scripts/update_registrations.py`）
- [ ] 每個修改內容檔的 commit 都有「來源：<網址>（發布單位，查詢 YYYY-MM-DD）」
- [ ] `python scripts/validate_kb.py` 通過
- [ ] 合併後要同步到 APP、citrus-rag-mobile（見 `CONTRIBUTING.md`）

規則見 [CONTRIBUTING.md](../CONTRIBUTING.md)。
