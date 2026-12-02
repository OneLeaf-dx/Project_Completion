---
title: "一葉知病：柑橘病蟲害離線辨識與防治諮詢"
subtitle: "專題成果報告書（初版）"
author:
  - "國立臺中科技大學 資訊工程系 資工四A　專題編號 E34（智慧運算創新應用）"
  - "指導老師：Huan-Yu Chen"
  - "組員：Cheng-Yan Cai、You-Jia Huang、Chen-En Chien、Yuan-Chin Tu"
date: "2026 年 12 月 2 日"
lang: zh-TW
---

# 摘要

「一葉知病」是在 Android 手機與平板上離線執行的柑橘病蟲害辨識與防治諮詢 App，設計原則為「端側離線・依據作答・不知即拒」。系統由影像辨識、知識庫與檢索、LLM、安全機制與 App 五個模組組成，全部在裝置內執行，照片與提問不上傳。影像辨識以農業部提供之標註資料訓練 YOLO26-nano-P2，以 TFLite 執行，測試集 mAP50 0.861、mAP50–95 0.641。知識庫為 34 筆原子知識切片，引用 61 個官方來源，用藥逐筆對照農藥登記資料。辨識後先鎖定偵測到的病蟲害，再以 N-gram 檢索每題送 2 筆切片給 LLM；檢索 Hit Rate@2 為 88.2%。LLM 為 Qwen2.5-0.5B-Instruct 經 LoRA 微調、量化為 Q8_0（531 MB），以 llama.cpp 在裝置 CPU 上生成建議，回答下方列出資料來源。打字追問先經安全護欄，越界提問不呼叫 LLM。88 題問答評測（三位 LLM 裁判平均）Faithfulness 80.7%、Answer Relevance 0.812；兩位組員手機實測辨識 22 張全對，52 則回答平均正確率 84.0%。主要限制為 LLM 偶有用藥錯誤、打字追問的檢索召回偏低，以及評測未經農業專家逐題複核。

# 1　研究背景與目的

**問題**　果園網路常不穩定，雲端 LLM 受連線、延遲、隱私與費用限制；現有影像辨識工具多僅提供病名，不說明如何處置；通用 LLM 可能建議未登記於該病蟲害的藥劑，或把其他作物的做法套用到柑橘。

**目的**　在手機端完成「辨識 → 查找官方資料 → 產生建議」，並讓每則建議都有可追溯的出處。三項設計原則：

| 原則 | 做法 |
|----|----|
| 端側離線 | 偵測、檢索、生成都在裝置內執行，沒有網路也能使用，照片與提問不上傳 |
| 依據作答 | 回答只根據檢索到的知識切片，並在回答下方列出官方出處 |
| 不知即拒 | 其他作物、非農業或知識庫無對應資料的提問直接拒答，不交給 LLM 生成 |

**使用對象與定位**　柑橘果農、農業推廣與植物保護人員、農業相關科系學生。作品定位為初步篩檢與知識查詢，不取代專家診斷；實際用藥以農業部公告與藥劑標示為準。

# 2　系統架構

![系統架構與三種提問路徑](media/fig_architecture.png){width=5.0in}

辨識出病蟲害後，App 自動提問；之後可點快捷卡片或自己打字追問。快捷卡片的問句固定，直接進入檢索；打字追問先經護欄 G1。沒有任何切片通過檢索門檻時，由護欄 G2 拒答；有病徵時則改用該病蟲害的切片。

資料在元件間的流向：

1. 照片由 Flutter 引擎原生解碼並依 EXIF 轉正，長邊超過 1280 像素時縮到 1280。
2. YOLO 前處理在背景 isolate 執行：letterbox 等比縮放為 640×640、RGB/255、NCHW。tflite_flutter 經 dart:ffi 呼叫 TFLite，輸出 300 個候選框（x1、y1、x2、y2、分數、類別），只保留信心度高於 0.25 的框。
3. 檢索與護欄是純 Dart 的文字比對，不需要另一個模型。選出的 2 筆切片與問句組成 ChatML 格式的 prompt，格式與微調時相同。
4. App 經 MethodChannel 呼叫 llama.cpp，生成的 token 經 EventChannel 串流回畫面；JNI 由本組撰寫。切片出處不送進模型，由 App 列在回答下方。
5. 每次辨識存成一筆紀錄（record.json、轉正後的照片、縮圖、摘要），只留在這支裝置。

# 3　影像辨識

## 3.1　資料集與類別

| 項目 | 內容 |
|----|----|
| 類別（九類） | 病害：煤煙病、黑點病、油斑病、潰瘍病；害蟲：蚜蟲、薊馬、潛葉蛾、介殼蟲；蟲害痕跡：薊馬葉害。沒有健康葉類別 |
| 資料來源 | 農業部提供之標註資料[2] |
| 資料集 v5.7 | train 7,264／valid 401／test 401 張；標註框 18,046／863／812 個 |
| 取得方式 | 未取得公開再散布授權，存放於限制存取的雲端資料夾（第 12 節） |

## 3.2　模型與訓練

模型為 YOLO26-nano-P2[3]：nano 尺寸，另加 P2 高解析度偵測頭以偵測小目標。交付模型 v13 的訓練設定：預訓練權重 yolo26n.pt、MuSGD、輸入 640、batch 20、固定 70 輪（patience 0）、seed 0，採用最後一輪權重（last.pt）。App 內的模型檔為 TFLite[4] fp32@640（10.3 MB），另附 fp32@320 與 w8a32@640 兩個版本供開發者模式切換。

評估指標：

$$IoU(A,B)=\frac{|A\cap B|}{|A\cup B|}$$

$$mAP_{50}=\frac{1}{9}\sum_{c=1}^{9}AP_c(0.5),\qquad mAP_{50\text{-}95}=\frac{1}{10}\sum_{t\in\{0.50,0.55,\ldots,0.95\}}\frac{1}{9}\sum_{c=1}^{9}AP_c(t)$$

A、B 為兩個框；AP~c~(t) 是第 c 類在 IoU 門檻 t 下的平均精度（precision–recall 曲線下面積）。

## 3.3　標註一致性

薊馬葉害的驗證與測試分數一直對不起來，推測是框本身畫得不一致。因此由兩位標註者依同一份規則各標同一組 20 張，以 IoU 衡量兩人框選的一致程度。判準在量測前寫定：中位 IoU ≥ 0.85 保留類別並全類重標，< 0.85 則刪除類別。

第一輪允許一片葉子畫多個框，兩人框數對不上，先依 IoU 由高到低一對一配對，落單的框以 0 計入，中位 IoU 為 0.746，未通過。第二輪改為「一片葉子一個框」，每張剛好一對框，20 個 IoU 的中位數為第 10、11 名的平均 (0.898＋0.900)／2＝0.899，通過判準，薊馬葉害保留並全類重標。以中位數而不用平均數（0.838），是因為有兩張的偏低來自框很小或整片葉子變色時的框選範圍差異，平均數會被這兩張拉低。

![第二輪 01 號照片兩位標註者的框與交集（IoU 0.898）](media/fig_iou_example.png){width=5.88in}

## 3.4　App 端處理

![App 端的偵測流程](media/fig_detection_flow.png){width=5.88in}

TFLite 推論啟用 XNNPACK、4 個執行緒；信心度門檻 0.25 為 Ultralytics 推論預設值。沒有任何框超過門檻時顯示「無明顯病徵」，並給日常栽培建議，不呼叫 LLM。部署前比較過三款晶片（Snapdragon 662、天璣 8300、Snapdragon 8 Gen 2）的 CPU、GPU delegate 與 NNAPI：高階晶片以 320 像素可維持 29.8～38.4 FPS（同架構前一版權重實測），低階晶片未達即時辨識門檻，因此 App 一律採拍照後辨識。

## 3.5　結果

測試集（401 張）mAP50 0.861、mAP50–95 0.641；App 使用的 TFLite fp32@640 在同一測試集 mAP50 0.857。各類 AP50 最低為潛葉蛾 0.688 與介殼蟲 0.719，均為小目標類別；最高為煤煙病 0.995。

# 4　知識庫

知識庫 `citrus_hierarchical_kb.json`（v2.2）共 34 筆原子知識切片，每筆一個主題，分病徵與防治兩段，涵蓋偵測模型的九類（薊馬葉害沿用薊馬的切片）。

| 項目 | 內容 |
|----|----|
| 切片欄位 | id、作物、主題（病名與子題）、類別、病徵、防治、出處 |
| 出處 | 155 筆引用：139 筆附定位與原文引句，16 筆以列表列出農藥登記資料 |
| 來源分級（61 個） | A 農藥登記 8 個（用藥的唯一依據）[8]；B 政府研究與推廣機關 50 個[9]；C 美國佛羅里達大學 IFAS Extension 的柑橘生產指南 3 篇 |
| 用藥規則 | 只列登記於對應病蟲害的藥劑，倍數照登記值，並註明安全採收期；油斑病、煤煙病目前沒有登記藥劑，切片照實寫出 |
| 維護與核對 | 以驗證腳本與 GitHub Actions 檢查格式與出處；App 端知識庫原封不動複製，以 SHA-256 核對 |

![知識庫 34 筆切片的組成](media/fig_kb_composition.png){width=5.88in}

# 5　檢索

每題送 2 筆切片給 LLM。辨識後的提問先鎖定偵測到的病蟲害再排序，打字追問才用 N-gram 檢索；檢索只做文字比對，不使用向量模型，設計參考 Pocket RAG[11]。

| 情況 | 挑選方式 |
|----|----|
| 辨識後自動提問 | 鎖定偵測到的病蟲害，病徵與防治各取一筆 |
| 快捷卡片 | 鎖定該病蟲害，依卡片主題的關鍵字排序取前 2 筆；「用藥要注意什麼」另補用藥禁忌的通用切片 |
| 打字追問 | 問題前加病名做 N-gram 檢索；查不到時退回該病蟲害的切片 |

鎖定病蟲害的原因：固定問句會稀釋 N-gram 涵蓋率，直接以問句檢索時，薊馬、蚜蟲、薊馬葉害撈不到切片。

N-gram 檢索把正規化後的問句拆成中文 2-gram 與 3-gram，記為 Q。每筆切片 j 依下式計分與篩選，依分數取前 2 筆：

$$r_j=\frac{h_j}{|Q|},\qquad s_j=r_j\,(1+0.35\,k_j)$$

$$\mathcal{C}=\{\,j: h_j\ge m(|Q|)\ \wedge\ r_j\ge 0.10\,\},\qquad m(|Q|)=\begin{cases}2,&|Q|\le 12\\3,&12<|Q|\le 20\\4,&|Q|>20\end{cases}$$

h~j~ 是 Q 中出現在切片 j 文字裡的片段數，r~j~ 是涵蓋率，k~j~ 是命中切片病名的片段數，m 為最少命中數（短問句放寬、長問句抗噪）。

# 6　語言模型

使用 Qwen2.5-0.5B-Instruct[5]，經 LoRA[6] 微調後量化為 Q8_0（531 MB），以 llama.cpp[7] 在裝置 CPU 上以 4 個執行緒執行，權重以 mmap 載入。基礎模型由 Qwen 團隊發表，本組進行的是微調、量化與部署。

| 項目 | 內容 |
|----|----|
| 訓練資料 | 386 題，由 App 的檢索與 prompt 程式產生，與 App 實際送出的內容一致 |
| 標準回答規則 | 只用切片內容；保留否定句；藥名與稀釋倍數照抄；切片沒有的就說找不到 |
| LoRA 設定 | r 16、alpha 32、dropout 0.05；套用 q、k、v、o、gate、up、down 七個投影層；學習率 2e-4、batch 8、3 輪、seed 42；只對回答計算 loss |
| 生成參數 | context 2048、回答上限 400 token、溫度 0.3、重複懲罰 1.05（最近 64 個 token）、top-k 40、top-p 0.95、min-p 0.05 |
| 引擎 | llama.cpp（libllama.so＋本組撰寫的 JNI；重用 KV cache，把位元組湊成完整中文字才送出），回答串流顯示 |

$$W=W_0+\frac{\alpha}{r}BA,\qquad B\in\mathbb{R}^{d\times r},\ A\in\mathbb{R}^{r\times k},\qquad r=16,\ \alpha=32\ \Rightarrow\ \frac{\alpha}{r}=2$$

W~0~ 是凍結的原權重，只訓練 A、B。

![context 的 token 分配](media/fig_context_tokens.png){width=5.88in}

# 7　安全機制

| 關卡 | 攔截條件 | App 顯示 |
|----|----|----|
| G1 關鍵字 | 打字追問含黑名單關鍵字（不分大小寫）。其他作物：芒果、水稻、稻熱病、茶樹、蘋果、香蕉、番茄、草莓；非農業：python、sql、代碼、天氣預報、股票、密碼、jailbreak | 抱歉，本助手只回答柑橘（茂谷柑、椪柑、桶柑等）的病蟲害與田間管理問題。您的問題提到了其他作物或不相關的內容，請換個方式詢問。 |
| G1 語言 | 問題完全沒有中文 | 請用中文描述和柑橘栽培有關的問題，例如病徵、防治方法或用藥注意事項。 |
| G2 查無資料 | 沒有病徵，且沒有任何切片通過檢索門檻 | 知識庫中查不到與這個問題相符的柑橘資料。為了避免 AI 憑空猜測，建議拍攝葉片讓 App 辨識，或描述更具體的病徵；也可以諮詢在地的農業改良場。 |

![打字追問的關卡順序](media/fig_guardrail.png){width=5.25in}

- 在呼叫模型前攔截，是因為微調後的模型在沒有護欄時，會拿柑橘知識回答其他作物的問題。
- 每則回答下方列出所用切片的出處，並提醒實際用藥以農藥資訊服務網的最新登記為準。
- 模型檔與知識庫檔以 SHA-256 核對，避免載入遭替換或損毀的檔案。

# 8　App 實作

App 以 Flutter[1] 開發，目前發布 Android 版（Android 8.0 以上、arm64 的手機與平板），iOS 尚未建置。交付版本為 App 1.0.0。

| 功能 | 內容 |
|----|----|
| 辨識 | 拍照或從相簿選圖；顯示偵測框、中文病名與信心度 |
| 分析與建議 | 辨識後自動提問並串流顯示；四張快捷卡片（怎麼確認是這個病、防治方法與用藥時機、用藥要注意什麼、平時怎麼預防）；打字追問；資料來源預設收合 |
| 歷史紀錄 | 自動存下照片、偵測結果與問答；依日期列出、依病害篩選、刪除；可從紀錄繼續追問，沿用當時的照片與偵測框，新問答寫回同一筆 |
| 平板 | 寬度 840 dp 以上分兩欄：結果頁左照片右問答，歷史紀錄左列表右詳細 |
| 開發者模式 | 設定頁「版本」連點 7 下開啟；顯示各階段耗時、可匯出本次結果（result.json）、切換偵測模型與 LLM 參數；關閉時參數恢復預設 |
| 安裝檔 | 內含模型版約 600 MB；不含模型版約 69 MB，模型另行匯入並以 SHA-256 確認 |

# 9　評測

## 9.1　評測設定

| 評測 | 設定 |
|----|----|
| 偵測 | 資料集 v5.7 測試集 401 張 |
| 問答 88 題 | 在電腦上以 llama.cpp 執行與 App 相同的模型與 prompt；題目為 App 固定送出的自動提問與卡片 47 題、訓練沒看過的打字問法 37 題、問別種病蟲害 4 題 |
| 裁判 | Qwen2.5-7B-Instruct、Gemini、Claude 三位 LLM 裁判，指標參考 RAGAS[10]；切片相關度取三位中位數 |
| 手機實測 | 兩位組員各一支手機（Samsung Galaxy A33 5G、Xiaomi 2201116SG），每人 11 張固定測試圖、共 52 則回答；所有評測每題一次，沒有重複取樣 |

手機實測使用的 App 版本與交付版的偵測模型、知識庫、檢索、prompt 與生成參數相同。

## 9.2　結果

| 指標 | 數值 | 量的是什麼 |
|----|----|----|
| mAP50／mAP50–95 | 0.861／0.641 | 偵測框與類別的綜合表現，同時反映誤報與漏檢，不是準確率 |
| 標註一致性（中位 IoU） | 0.746 → 0.899 | 薊馬葉害改一葉一框後，兩位標註者框選的一致程度（20 張） |
| Faithfulness | 80.7% | 所有陳述都找得到切片依據的回答比例；不等於正確率 |
| Answer Relevance | 0.812 | 回答是否正面回應問題（0～1） |
| Hit Rate@2 | 88.2%（67/76） | 有相關切片的題目中，送出的 2 筆含相關切片的比例；只量檢索 |
| MRR／NDCG@2 | 0.845／0.864 | 相關切片的排序位置 |
| Hit Rate@2（依題型） | 固定題 95.7%；打字新問法 84.6%；問別種病蟲害 25.0% | 弱點在自己打的問題 |
| 手機實測辨識 | 22 張全對 | 兩位組員各 11 張，結果與預期相同 |
| 平均正確率（手機） | 84.0%（52 則） | 自動評分、Claude、Gemini 三者判定「可直接使用」比例的平均 |
| 回答時間（中位數） | Galaxy A33：總時間 29.9 秒、首字 9.8 秒；Xiaomi 2201116SG：36.8 秒、13.2 秒 | 辨識後自動提問 |

$$\text{Faithfulness}=\frac{1}{3}\sum_{j=1}^{3}\frac{1}{88}\sum_{i=1}^{88}\mathbf{1}\big[S^{supp}_{ij}=S_{ij}\big]$$

$$\text{Hit Rate@2}=\frac{1}{|I|}\sum_{i\in I}\mathbf{1}\big[\mathcal{R}_i\cap G_i\neq\varnothing\big],\qquad I=\{\,i: G_i\neq\varnothing\,\},\ |I|=76$$

S~ij~ 是裁判 j 判讀第 i 題回答時拆出的陳述，S^supp^ 是其中找得到切片依據的；ℛ~i~ 是送出的 2 筆切片，G~i~ 是該題的相關切片。88 題中有 12 題知識庫沒有答案，不計入 Hit Rate。

![Galaxy A33 的回答時間（中位數）](media/fig_a33_latency.png){width=5.88in}

# 10　限制與未來工作

| 類別 | 限制 |
|----|----|
| LLM | 煤煙病點選「用藥要注意什麼」時，回答會寫成要用農藥（煤煙病目前沒有登記藥劑）；偶有簡體字、錯字，偶爾寫出切片沒有的藥名與數字 |
| 檢索 | N-gram 需字面相同，對不到同義詞；打字追問別種病蟲害多半答不出來 |
| 護欄 | 關鍵字比對擋不到清單外的作物與不存在的病名 |
| 影像辨識 | 小目標類別（介殼蟲、潛葉蛾）較弱；只做拍照後辨識；單一訓練種子，沒有跨果園資料 |
| 評測 | 裁判全為 LLM，未經農業專家逐題複核；手機實測只有兩支手機、每題一次；偵測與問答尚未做整合評估 |
| 平台 | 目前只發布 Android 版；只處理柑橘 |

未來工作：請農業專家逐題複核回答與知識庫；補強打字追問的檢索（同義詞、別種病蟲害）；以語意比對補強護欄；建立偵測與問答的整合評估；收集跨果園影像。

# 11　專題成果與發表

| 場合 | 內容 | 結果 |
|----|----|----|
| 2026 資訊與流通學院專題成果展 | 專題編號 E34（智慧運算創新應用）；繳交專題簡介、簡報、A1 海報、成果展示影片；2026-11-26 成果簡報 | 完成初賽成果簡報 |
| TAAI 2026 國內論文（Domestic Track） | An Offline On-Device Method for Citrus Pest and Disease Recognition with Grounded Diagnosis | 錄取為海報論文，2026-11-20 海報發表 |
| 第八屆技職校院大手攜小手智慧創新應用競賽 | 作品「一葉知病」，與本校五專部同學組隊；2026-11-27 決賽 | 【待補】 |

# 12　系統與資料取得

系統原始碼整合為單一儲存庫，大型檔案放在雲端硬碟與 GitHub Release，各檔附 SHA-256。

| 內容 | 位置 |
|----|----|
| App（Flutter、JNI、知識庫副本） | 儲存庫 `app/` |
| LLM 微調、量化與評測流程 | 儲存庫 `app/tools/sft/`（索引見 `llm/`） |
| 影像辨識訓練、評估與匯出；v13 權重（.pt、ONNX、TFLite） | 儲存庫 `detection/` |
| 知識庫、出處表與 RAG 評測 | 儲存庫 `rag/knowledge-base-eval/`；整合進 App 前的端側 RAG 獨立版本在 `rag/mobile-prototype/` |
| 偵測模型管理、資料集分析與驗證評估工具（網頁介面） | 儲存庫 `tools/result-viewer/` |
| 研究紀錄（需求、架構、測試報告） | 儲存庫 `docs/research/` |
| LLM 模型檔 citrus-slm-v6.1 Q8_0（531 MB） | 雲端硬碟「02_models」與 GitHub Release；SHA-256 ef8e0a52…c633869 |
| App 安裝檔（內含模型約 600 MB、不含模型約 69 MB） | 雲端硬碟「04_app_apk」與 GitHub Release |
| 資料集 Datasets_YOLO26_v5.7（4.5 GB）與 11 張 App 測試圖 | 雲端硬碟「03_dataset_restricted」，需申請權限 |

# 13　團隊分工

| 成員 | 分工 |
|----|----|
| Cheng-Yan Cai | 統籌進度與分工；制定標註規範並訓練 YOLO26-nano-P2，量測三款晶片之推論效能；App 功能更新、依農藥登記資料查核知識庫，並以 App 實際提問格式微調 LLM |
| Yuan-Chin Tu | 建立原子知識切片、N-gram 檢索與安全護欄，完成手機端串流生成與 LoRA 微調流程；建立 RAGAS 評測與消融實驗 |
| You-Jia Huang | App 初版之拍照與相簿選圖流程、結果頁介面；協作後續版本之介面與功能更新 |
| Chen-En Chien | 整合 App 初版之 TFLite 偵測、偵測框繪製與 LLM 串流顯示；協作後續版本之模型整合與功能更新 |

指導老師：Huan-Yu Chen。

# 參考文獻

[1] Google. (2026). “Flutter” Retrieved October 8, 2026, from https://flutter.dev/

[2] Ministry of Agriculture, Taiwan. (2026). “Ministry of Agriculture official website” Retrieved July 2, 2026, from https://www.moa.gov.tw/

[3] Ultralytics. (2026). “Ultralytics YOLO” Retrieved October 8, 2026, from https://github.com/ultralytics/ultralytics

[4] Google. (2026). “LiteRT: High-performance on-device machine learning framework” Retrieved October 8, 2026, from https://developers.google.com/edge/litert

[5] Qwen Team. (2025). “Qwen2.5 technical report” arXiv preprint arXiv:2412.15115.

[6] Hu, E. J., Shen, Y., Wallis, P., Allen-Zhu, Z., Li, Y., Wang, S., Wang, L., & Chen, W. (2021). “LoRA: Low-rank adaptation of large language models” arXiv preprint arXiv:2106.09685.

[7] ggml-org. (2026). “llama.cpp: LLM inference in C/C++” Retrieved October 8, 2026, from https://github.com/ggml-org/llama.cpp

[8] 農業部動植物防疫檢疫署. (2026). “農藥資訊服務網” Retrieved September 30, 2026, from https://pesticide.aphia.gov.tw/

[9] 農業部. (2026). “農業知識入口網” Retrieved September 30, 2026, from https://kmweb.moa.gov.tw/

[10] Es, S., James, J., Espinosa-Anke, L., & Schockaert, S. (2023). “RAGAS: Automated evaluation of retrieval augmented generation” arXiv preprint arXiv:2309.15217.

[11] Kang, D. H., Lee, H., Cha, H., Choi, M., & Lim, S. (2026). “Pocket RAG: On-device RAG for first aid guidance in offline mobile environment” arXiv preprint arXiv:2602.13229.
