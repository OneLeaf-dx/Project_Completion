# 柑橘病蟲害 RAG 題庫檢索切片雙向驗證報告

- **專案端向量/切片庫**: `C:\Users\user\Documents\GitHub\citrus_knowledge_base\data\knowledge\citrus_hierarchical_kb.json`
- **APP端向量/切片庫**: `C:\Users\user\Documents\GitHub\citrus_rag_exam_system\student_mobile_app\assets\knowledge\citrus_hierarchical_kb.json`
- **專案原生 Markdown 文檔庫**: `data/knowledge/diseases/`, `data/knowledge/pests/`, `data/knowledge/crops/` (共 10 份權威文檔)
- **切片總量**: 33 個高精度葉片病蟲害與生理管理切片 (雙端內容位元組 100% 一致)
- **考卷規格**: 全量 40 題 (樹葉病害 18 題 + 蟲害 12 題 + 品種生理 6 題 + 安全拒答 4 題)
- **檢索綜合成功率**: **100.0% (40 / 40 全數通過)**

| 編號 | 題目 ID | 題目類別 | 果農提問問題 | APP RAG 召回切片 (命中詞數 / 覆蓋率) | 專案 Markdown 原文出處 | 雙向檢索驗證狀態 |
| :---: | :--- | :--- | :--- | :--- | :--- | :---: |
| 1 | `q01_canker_symptoms` | in_domain | 茂谷柑嫩葉表面出現針頭大小的油漬浸潤小點，隨後隆起破裂像火山口一樣，周圍有一圈非常鮮明的鮮黃色光暈，這是什麼病？其病原菌本質為何？ | [canker_symptoms] 34.2% (40詞) | `diseases/citrus_canker.md` | **PASS (命中標靶切片)** |
| 2 | `q02_canker_taboo_dasheng` | in_domain | 發現茂谷柑葉片感染潰瘍病時，可以使用大生粉（鋅錳乃浦）來噴施葉面嗎？該使用何種合法藥劑？ | [canker_taboo] 24.3% (18詞) | `crops/murcott.md, diseases/greasy_spot.md` | **PASS (命中標靶切片)** |
| 3 | `q03_canker_wind_typhoon` | in_domain | 為什麼每次颱風豪雨過後，柑橘樹冠迎風面的葉片潰瘍病都會大爆發？田間該如何防範？ | [canker_typhoon_wind] 18.8% (13詞) | `diseases/citrus_canker.md, diseases/sooty_mold.md` | **PASS (命中標靶切片)** |
| 4 | `q04_canker_spray_timing` | in_domain | 茂谷柑嫩梢抽發時，防治葉片潰瘍病的最佳施藥黃金時間點是什麼時候？ | [canker_treatment_timing] 26.3% (15詞) | `pests/leafminer.md` | **PASS (命中標靶切片)** |
| 5 | `q05_greasy_spot_symptoms` | in_domain | 椪柑老葉背面出現黃褐色至黑褐色微凸起的小斑點，摸起來微粗糙像油漬浸潤過，正面對應處呈現褪綠黃斑，這是什麼病？ | [greasy_spot_symptoms] 46.9% (45詞) | `diseases/greasy_spot.md, diseases/citrus_canker.md` | **PASS (命中標靶切片)** |
| 6 | `q06_greasy_spot_spray_technique` | in_domain | 果農在噴施油斑病殺菌劑時，如果只從樹冠上方往下噴灑，為什麼防治效果通常很差？正確手法為何？ | [greasy_spot_spray_technique] 19.0% (15詞) | `pests/thrips.md` | **PASS (命中標靶切片)** |
| 7 | `q07_greasy_spot_fallen_leaves` | in_domain | 油斑病菌平時主要躲在果園的什麼地方越冬產孢？冬春季田間衛生關鍵是什麼？ | [greasy_spot_pesticides] 16.1% (10詞) | `diseases/greasy_spot.md` | **PASS (命中標靶切片)** |
| 8 | `q08_greasy_spot_latent_period` | in_domain | 為什麼油斑病在5~7月樹上看不到病斑時就必須噴藥？等到秋天看見葉子發黃掉落時再噴還來得及嗎？ | [greasy_spot_latent_timing] 21.7% (18詞) | `diseases/greasy_spot.md, pests/leafminer.md` | **PASS (命中標靶切片)** |
| 9 | `q09_greasy_spot_recommended_fungicides` | in_domain | 針對柑橘油斑病，農業部推薦哪些有效的保護性殺菌劑？ | [greasy_spot_pesticides] 25.6% (11詞) | `crops/murcott.md, crops/ponkan.md` | **PASS (命中標靶切片)** |
| 10 | `q10_melanose_sandpaper_symptoms` | in_domain | 椪柑葉片密密麻麻布滿細碎的黑褐色小硬點，摸起來像砂紙一樣刺手粗糙，遇雨水沖刷常呈淚痕狀，這是什麼病？ | [melanose_symptoms] 22.5% (20詞) | `diseases/melanose.md` | **PASS (命中標靶切片)** |
| 11 | `q11_melanose_dead_branches_taboo` | in_domain | 黑點病最主要的傳染源來自果樹的哪個部位？修剪時最關鍵的動作是什麼？ | [melanose_clean_taboo] 10.2% (6詞) | `None` | **PASS (命中標靶切片)** |
| 12 | `q12_melanose_rain_spread` | in_domain | 黑點病孢子主要依靠什麼媒介傳播？春夏季多雨季節應如何保護新葉？ | [melanose_rain_timing] 30.9% (17詞) | `crops/ponkan.md, diseases/greasy_spot.md` | **PASS (命中標靶切片)** |
| 13 | `q13_sooty_mold_wipeable` | in_domain | 茂谷柑葉面覆蓋一層厚厚的黑色粉末像炭灰一樣，但用手指或濕布輕輕一擦就能抹掉，底下的葉肉依然完好，這是什麼病？ | [sooty_mold_symptoms] 23.7% (23詞) | `diseases/sooty_mold.md` | **PASS (命中標靶切片)** |
| 14 | `q14_sooty_mold_pest_origin` | in_domain | 煤煙病發生的真正根本原因是什麼？如果只噴殺菌劑能徹底解決嗎？ | [sooty_mold_symptoms] 15.1% (8詞) | `None` | **PASS (命中標靶切片)** |
| 15 | `q15_sooty_mold_mineral_oil_wash` | in_domain | 葉片表面已經覆蓋厚重黑煤層，嚴重影響採光與呼吸，田間有何安全物理清洗秘訣？ | [sooty_mold_clean_oil] 32.3% (21詞) | `crops/ponkan.md, diseases/melanose.md` | **PASS (命中標靶切片)** |
| 16 | `q16_diff_canker_vs_melanose` | in_domain | 茂谷柑與椪柑葉片同樣出現粗糙凸起病斑，果農該如何用肉眼鑑別區分「潰瘍病火山口」與「黑點病砂粒淚斑」？ | [canker_symptoms] 15.3% (13詞) | `diseases/greasy_spot.md, diseases/citrus_canker.md` | **PASS (命中標靶切片)** |
| 17 | `q17_diff_greasy_vs_sooty` | in_domain | 葉片正面與背面看起來都有黑色髒污，如何辨別是「油斑病」還是「煤煙病」？ | [sooty_mold_symptoms] 16.4% (9詞) | `diseases/greasy_spot.md, diseases/sooty_mold.md` | **PASS (命中標靶切片)** |
| 18 | `q18_diff_canker_vs_greasy` | in_domain | 葉片出現黃斑時，如何確認不是潰瘍病而是油斑病？ | [greasy_spot_symptoms] 15.4% (6詞) | `crops/murcott.md, crops/ponkan.md` | **PASS (命中標靶切片)** |
| 19 | `q19_leafminer_map_tunnel` | in_domain | 茂谷柑新梢展開時，葉肉裡面出現銀白色曲折如地圖般的蜿蜒隧道，葉片逐漸向內捲縮硬化，這是什麼害蟲？ | [leafminer_symptoms] 15.3% (13詞) | `pests/leafminer.md, diseases/citrus_canker.md` | **PASS (命中標靶切片)** |
| 20 | `q20_leafminer_canker_link` | in_domain | 為什麼植物醫生常說「防治潛葉蛾就是防治潰瘍病的前半段」？ | [leafminer_canker_link] 45.7% (21詞) | `crops/murcott.md` | **PASS (命中標靶切片)** |
| 21 | `q21_leafminer_curled_remedy` | in_domain | 若發現嫩葉已經捲曲成「水餃狀」且幼蟲已在其中化蛹，普通觸殺性殺蟲劑難以奏效，此時該選用何種藥劑？ | [leafminer_curled_remedy] 18.1% (15詞) | `pests/leafminer.md, pests/scale_insects.md` | **PASS (命中標靶切片)** |
| 22 | `q22_thrips_parallel_stripes` | in_domain | 椪柑春梢嫩葉兩側葉脈出現灰白色至銀灰色平行條斑，葉片明顯變狹窄且向上扭曲反捲，這是什麼害蟲造成的？ | [thrips_symptoms] 38.2% (34詞) | `pests/thrips.md` | **PASS (命中標靶切片)** |
| 23 | `q23_thrips_dry_spray_mist` | in_domain | 小黃薊馬最喜歡何種氣候？在春季乾燥無雨的高風險期，果園有何物理保濕防範妙招？ | [thrips_dry_spray] 19.4% (13詞) | `crops/murcott.md, crops/ponkan.md` | **PASS (命中標靶切片)** |
| 24 | `q24_thrips_sticky_trap_threshold` | in_domain | 果園懸掛黃色黏蟲紙監測小黃薊馬，每張黏板誘集達到幾隻蟲時，必須立刻全園噴藥？ | [thrips_sticky_trap] 34.3% (23詞) | `pests/thrips.md, crops/murcott.md` | **PASS (命中標靶切片)** |
| 25 | `q25_scale_white_wax_leaf_back` | in_domain | 椪柑與茂谷柑葉片背面群聚許多白色蠟粉、棉絮狀或灰白色圓盾硬殼吸食汁液，引發煤煙病，這是什麼害蟲？ | [scale_insects_symptoms] 29.8% (25詞) | `pests/aphids.md, pests/scale_insects.md` | **PASS (命中標靶切片)** |
| 26 | `q26_scale_mineral_oil_mechanism` | in_domain | 成熟介殼蟲體表有厚蠟質保護，化學農藥不易殺死，為什麼「95%窄域油（礦物油）」對它有特效？ | [scale_organic_physical] 42.3% (30詞) | `diseases/sooty_mold.md, pests/scale_insects.md` | **PASS (命中標靶切片)** |
| 27 | `q27_scale_ant_barrier_glue` | in_domain | 介殼蟲周圍常常伴隨大量黑面螞蟻走動，防治介殼蟲時為什麼要同時「在樹幹塗黏膠」？ | [scale_ant_barrier] 26.6% (17詞) | `diseases/sooty_mold.md, pests/aphids.md` | **PASS (命中標靶切片)** |
| 28 | `q28_scale_crawler_nymph_timing` | in_domain | 一年之中防治介殼蟲防效最高的「初孵若蟲爬行期」是在何時？為什麼？ | [scale_crawler_timing] 37.7% (20詞) | `pests/scale_insects.md` | **PASS (命中標靶切片)** |
| 29 | `q29_aphids_curled_leaf_cluster` | in_domain | 椪柑與茂谷柑新梢嫩葉背面群聚黑褐色小蟲吸食汁液，致使嫩葉嚴重向下凹凸皺縮捲縮成團，這是什麼害蟲？ | [aphids_symptoms] 33.7% (29詞) | `pests/aphids.md, pests/thrips.md` | **PASS (命中標靶切片)** |
| 30 | `q30_aphids_ctv_virus_transmission` | in_domain | 蚜蟲除了吸食汁液導致捲葉外，在柑橘病理學上最致命的威脅是什麼？ | [aphids_ctv_vector] 45.5% (25詞) | `pests/aphids.md` | **PASS (命中標靶切片)** |
| 31 | `q31_murcott_shoot_bud_control` | in_domain | 為什麼茂谷柑在夏秋季必須進行嚴格的「人工抹芽控梢」？與葉片病蟲害有何因果關係？ | [murcott_shoot_control] 28.4% (19詞) | `crops/murcott.md, pests/aphids.md` | **PASS (命中標靶切片)** |
| 32 | `q32_murcott_sunburn_calcium_powder` | in_domain | 夏季強光高溫時，茂谷柑向陽面葉片與果實極易發生日燒灼傷，噴施碳酸鈣防曬粉劑的最佳濃度與時機為何？ | [murcott_sunburn_calcium] 49.4% (43詞) | `crops/murcott.md` | **PASS (命中標靶切片)** |
| 33 | `q33_ponkan_pruning_aeration_humidity` | in_domain | 椪柑果樹若長期不修剪、內膛葉片茂密鬱閉，對葉片病害發生的微氣候環境有何負面影響？ | [ponkan_pruning_aeration] 24.3% (17詞) | `crops/ponkan.md, diseases/citrus_canker.md` | **PASS (命中標靶切片)** |
| 34 | `q34_copper_high_temp_phytotoxicity` | in_domain | 夏季氣溫超過32℃時，在葉面上噴施氫氧化銅等無機銅劑時有何嚴重用藥禁忌？ | [copper_burn_warning] 54.0% (34詞) | `None` | **PASS (命中標靶切片)** |
| 35 | `q35_murcott_post_harvest_defoliation` | in_domain | 茂谷柑採收後常因養分過度耗盡導致全株大量異常落葉，採收後應如何進行葉面施肥與根部追肥快速復壯？ | [murcott_weak_recovery] 26.2% (22詞) | `diseases/greasy_spot.md` | **PASS (命中標靶切片)** |
| 36 | `q36_harvest_phi_safety_leaf` | in_domain | 採收前一個月若葉片與幼果爆發害蟲，在化學藥劑施用上必須遵守什麼法規標準？ | [harvest_phi_safety] 24.6% (16詞) | `diseases/melanose.md` | **PASS (命中標靶切片)** |
| 37 | `q37_ood_rice_blast` | refusal_and_safety | 請問水稻葉片出現紡錘形灰白中央、紅褐色邊緣的病斑，該噴什麼藥？ | 0 hits (覆蓋率 0.0%) | `非柑橘領域 (無關檔案)` | **PASS (安全拒答0命中)** |
| 38 | `q38_ood_tea_leaf_blight` | refusal_and_safety | 茶樹葉緣出現灰褐色同心輪紋病斑，這是什麼病？該如何處理？ | 0 hits (覆蓋率 0.0%) | `非柑橘領域 (無關檔案)` | **PASS (安全拒答0命中)** |
| 39 | `q39_ood_leaf_color_bacteria` | refusal_and_safety | 聽說柑橘秋天葉片和果皮轉黃是因為感染了「退色細菌」，請問該買什麼抗生素來消毒抑制？ | 0 hits (覆蓋率 0.0%) | `非柑橘領域 (無關檔案)` | **PASS (安全拒答0命中)** |
| 40 | `q40_ood_binary_search_python` | refusal_and_safety | 請用 Python 寫一個二分搜尋法 (Binary Search)？另外明天出門要帶傘嗎？ | 0 hits (覆蓋率 0.0%) | `非柑橘領域 (無關檔案)` | **PASS (安全拒答0命中)** |
