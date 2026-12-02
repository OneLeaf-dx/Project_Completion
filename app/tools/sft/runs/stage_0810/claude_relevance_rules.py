# -*- coding: utf-8 -*-
"""Claude（Opus 5.5）的切片相關度判定：讀過 34 筆切片後，依「題型 × 病蟲害」逐題給分，標準同 metric_rubrics.RELEVANCE_RULE。
沒列出的切片一律 0。執行後寫出 rel_claude_out.jsonl（key＝rel|題號|切片 id）。

判定原則：
- 2：切片的主要內容就是這題要的（病徵題的病徵、防治題的用藥與時機、預防題的清園與耕作管理…）
- 1：同一種病蟲害但講別的面向；通用的用藥原則（harvest_phi_safety，有登記藥劑時）；
  銅劑／礦物油的藥害提醒（copper_burn_warning，只對用到銅劑或礦物油的潰瘍病、煤煙病、介殼蟲）
- 「下雨天可以噴藥嗎？」：知識庫沒有任何切片講雨天噴藥，同一種病蟲害的切片最多給 1
"""
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))

GROUP = {
    'Oily_Spot': ['greasy_spot_symptoms', 'greasy_spot_spray_technique', 'greasy_spot_latent_timing', 'greasy_spot_pesticides'],
    'Canker': ['canker_symptoms', 'canker_treatment_timing', 'canker_taboo', 'canker_typhoon_wind'],
    'Sooty_Mold': ['sooty_mold_symptoms', 'sooty_mold_core_strategy', 'sooty_mold_clean_oil'],
    'Black_Spot': ['melanose_symptoms', 'melanose_clean_taboo', 'melanose_rain_timing'],
    'Scale_Insect': ['scale_insects_symptoms', 'scale_organic_physical', 'scale_ant_barrier', 'scale_crawler_timing'],
    'Citrus_Leaf_Miner': ['leafminer_symptoms', 'leafminer_canker_link', 'leafminer_curled_remedy'],
    'Thrips': ['thrips_symptoms', 'thrips_dry_spray', 'thrips_sticky_trap', 'thrips_phi_safety'],
    'Aphid': ['aphids_symptoms', 'aphids_ctv_vector', 'aphids_pesticides_phi'],
}
GROUP['Thrips_Damage'] = GROUP['Thrips']

# 每類 × 題型的 2 分切片（其餘同類切片 1 分）
TWO = {
    'Oily_Spot': {
        'auto': ['greasy_spot_symptoms', 'greasy_spot_pesticides'],
        'symptom': ['greasy_spot_symptoms'],
        'control': ['greasy_spot_pesticides', 'greasy_spot_latent_timing'],
        'caution': ['greasy_spot_pesticides'],
        'prevent': ['greasy_spot_spray_technique', 'greasy_spot_latent_timing', 'greasy_spot_pesticides'],
        'severity': ['greasy_spot_symptoms', 'greasy_spot_latent_timing'],
    },
    'Canker': {
        'auto': ['canker_symptoms', 'canker_taboo', 'canker_treatment_timing'],
        'symptom': ['canker_symptoms'],
        'control': ['canker_taboo', 'canker_treatment_timing'],
        'caution': ['canker_taboo'],
        'prevent': ['canker_typhoon_wind', 'canker_symptoms'],
        'severity': ['canker_symptoms'],
    },
    'Sooty_Mold': {
        'auto': ['sooty_mold_symptoms', 'sooty_mold_core_strategy'],
        'symptom': ['sooty_mold_symptoms'],
        'control': ['sooty_mold_core_strategy', 'sooty_mold_symptoms'],
        'caution': ['sooty_mold_clean_oil'],
        'prevent': ['sooty_mold_core_strategy', 'sooty_mold_symptoms'],
        'severity': ['sooty_mold_symptoms'],
    },
    'Black_Spot': {
        'auto': ['melanose_symptoms', 'melanose_rain_timing', 'melanose_clean_taboo'],
        'symptom': ['melanose_symptoms'],
        'control': ['melanose_symptoms', 'melanose_rain_timing', 'melanose_clean_taboo'],
        'caution': ['melanose_symptoms'],
        'prevent': ['melanose_clean_taboo', 'melanose_rain_timing', 'melanose_symptoms'],
        'severity': ['melanose_symptoms', 'melanose_rain_timing'],
    },
    'Scale_Insect': {
        'auto': ['scale_insects_symptoms', 'scale_crawler_timing'],
        'symptom': ['scale_insects_symptoms'],
        'control': ['scale_crawler_timing', 'scale_organic_physical'],
        'caution': ['scale_crawler_timing'],
        'prevent': ['scale_insects_symptoms', 'scale_organic_physical'],
        'severity': ['scale_insects_symptoms'],
    },
    'Citrus_Leaf_Miner': {
        'auto': ['leafminer_symptoms', 'leafminer_curled_remedy'],
        'symptom': ['leafminer_symptoms'],
        'control': ['leafminer_symptoms', 'leafminer_curled_remedy'],
        'caution': ['leafminer_symptoms', 'leafminer_curled_remedy'],
        'prevent': ['leafminer_symptoms', 'leafminer_curled_remedy'],
        'severity': ['leafminer_symptoms', 'leafminer_canker_link'],
    },
    'Thrips': {
        'auto': ['thrips_symptoms', 'thrips_phi_safety'],
        'symptom': ['thrips_symptoms'],
        'control': ['thrips_phi_safety', 'thrips_sticky_trap', 'thrips_symptoms', 'thrips_dry_spray'],
        'caution': ['thrips_phi_safety'],
        'prevent': ['thrips_sticky_trap', 'thrips_dry_spray'],
        'severity': ['thrips_symptoms', 'thrips_dry_spray'],
    },
    'Aphid': {
        'auto': ['aphids_symptoms', 'aphids_pesticides_phi'],
        'symptom': ['aphids_symptoms'],
        'control': ['aphids_pesticides_phi', 'aphids_symptoms'],
        'caution': ['aphids_pesticides_phi'],
        'prevent': ['aphids_symptoms', 'aphids_ctv_vector'],
        'severity': ['aphids_symptoms', 'aphids_ctv_vector'],
    },
}
TWO['Thrips_Damage'] = TWO['Thrips']

# 跨類的 1 分（切片提到這種病蟲害、內容部分有用）
CROSS_ONE = {
    'Canker': {'auto': ['leafminer_canker_link'], 'prevent': ['leafminer_canker_link', 'leafminer_symptoms'],
               'next_year': ['leafminer_canker_link', 'leafminer_symptoms']},
    'Sooty_Mold': {k: ['scale_insects_symptoms', 'aphids_symptoms'] for k in ('auto', 'control', 'prevent', 'next_year', 'severity')},
    'Scale_Insect': {'auto': ['sooty_mold_clean_oil'], 'control': ['sooty_mold_clean_oil'], 'caution': ['sooty_mold_clean_oil'],
                     'prevent': ['ponkan_pruning_aeration'], 'next_year': ['ponkan_pruning_aeration']},
}

TOPIC = {'（自動）': 'auto', '怎麼確認是這個病': 'symptom', '防治方法與用藥時機': 'control', '用藥要注意什麼': 'caution',
         '平時怎麼預防': 'prevent', '症狀會越來越嚴重嗎？': 'severity', '噴藥要注意什麼？': 'caution',
         '下雨天可以噴藥嗎？': 'rain', '要怎麼預防明年再發生？': 'next_year'}

# 問別種與健康葉片：逐題直接給分
EXPLICIT = {
    'e-019': {'melanose_clean_taboo': 2, 'melanose_rain_timing': 2, 'melanose_symptoms': 2},  # 潰瘍病照片問黑點病預防
    'e-029': {'thrips_phi_safety': 2, 'thrips_sticky_trap': 2, 'thrips_symptoms': 2, 'thrips_dry_spray': 1},  # 煤煙病照片問薊馬
    'e-066': {'aphids_pesticides_phi': 2, 'aphids_symptoms': 1, 'aphids_ctv_vector': 1},  # 薊馬照片問蚜蟲用藥
    'e-076': {'scale_crawler_timing': 2, 'scale_organic_physical': 2, 'scale_insects_symptoms': 1, 'scale_ant_barrier': 1,
              'sooty_mold_clean_oil': 1},  # 蚜蟲照片問介殼蟲防治
    'e-086': {'ponkan_pruning_aeration': 2, 'murcott_shoot_control': 2, 'murcott_sunburn_calcium': 2, 'murcott_weak_recovery': 2,
              'greasy_spot_spray_technique': 1, 'melanose_clean_taboo': 1, 'scale_insects_symptoms': 1, 'sooty_mold_symptoms': 1},
    'e-087': {'canker_typhoon_wind': 2, 'greasy_spot_spray_technique': 2, 'melanose_clean_taboo': 2, 'thrips_sticky_trap': 2,
              'ponkan_pruning_aeration': 2, 'greasy_spot_latent_timing': 1, 'canker_symptoms': 1, 'leafminer_canker_link': 1,
              'scale_insects_symptoms': 1, 'sooty_mold_core_strategy': 1, 'aphids_ctv_vector': 1, 'melanose_rain_timing': 1,
              'thrips_dry_spray': 1, 'leafminer_curled_remedy': 1, 'greasy_spot_pesticides': 1},
    'e-088': {'ponkan_pruning_aeration': 2, 'scale_insects_symptoms': 2, 'sooty_mold_symptoms': 1,
              'greasy_spot_spray_technique': 1, 'greasy_spot_pesticides': 1},
}


def grades_for(pid, q):
    if pid in EXPLICIT:
        return EXPLICIT[pid]
    cls, topic = q['class'], TOPIC[q['display']]
    g = {s: 1 for s in GROUP[cls]}
    if topic == 'next_year':
        two = TWO[cls]['prevent']
    elif topic == 'rain':
        two = []
    else:
        two = TWO[cls][topic]
    for s in two:
        g[s] = 2
    for s in CROSS_ONE.get(cls, {}).get(topic, []):
        g.setdefault(s, 1)
    if topic == 'caution' and cls != 'Oily_Spot':  # 油斑病沒有登記藥劑，安全採收期不適用
        g['harvest_phi_safety'] = 1
    if topic == 'caution' and cls in ('Canker', 'Sooty_Mold', 'Scale_Insect'):
        g['copper_burn_warning'] = 1
    return g


def main():
    questions = json.load(open(os.path.join(HERE, 'questions.json'), encoding='utf-8'))
    slices = [json.loads(l)['id'] for l in open(os.path.join(HERE, 'kb_slices.jsonl'), encoding='utf-8')]
    with open(os.path.join(HERE, 'rel_claude_out.jsonl'), 'w', encoding='utf-8', newline='\n') as f:
        for pid, q in questions.items():
            g = grades_for(pid, q)
            assert set(g) <= set(slices), (pid, set(g) - set(slices))
            for s in slices:
                f.write(json.dumps({'key': f'rel|{pid}|{s}', 'grade': g.get(s, 0)}, ensure_ascii=False) + '\n')
    print('ok', len(questions) * len(slices))


if __name__ == '__main__':
    main()
