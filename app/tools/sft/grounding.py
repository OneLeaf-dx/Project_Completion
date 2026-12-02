# -*- coding: utf-8 -*-
"""回答的每一句能不能在參考切片找到根據（字面比對），以及用藥否定句有沒有被寫反。

審查分級與評測共用：
  ungrounded(answer, ctx) → [(句子, 覆蓋率, 沒找到的字數)]，只回傳找不到根據的句子
  negation_flips(answer, ctx) → [說明]，切片說「沒有登記／不要」的藥，回答卻沒有否定
  blocked_drugs(answer, ctx, names) → [說明]，反方向：切片要用的藥（或「登記銅劑」），回答卻寫成「不要用」
"""
import re
import unicodedata

MIN_RUN = 4          # 連續 4 個字以上和切片相同才算有根據
MAX_UNCOVERED = 9    # 一句裡找不到根據的字超過這個數就標出來
MIN_COVERAGE = 0.7
NEGATION = re.compile(r'沒有登記|不要|不是|不能|避免|勿|不宜|禁止|沒有核准')
# 直接否定某個藥的說法（「開花期避免使用」是使用條件，不算）
DRUG_NEGATION = re.compile(r'沒有登記|不要|不是用於|不能|勿|禁止|沒有核准')
# 叫人不要用某個藥的說法；後面直接接動詞與藥名才算（「不要在高溫時施用銅劑」「不要使用未登記藥劑」不算）
# 「能不能噴」「要不要用」這類問句不算
PROHIBIT = r'(?:(?<!要)不要|勿|(?<!能)不能|(?<!可)不可|不得|不宜|禁止|避免|別)(?:再|自行)?(?:使用|施用|選用|噴灑|噴|用|拿)?(?:的)?'
# 切片裡沒有寫藥名、只用統稱的登記用藥（「登記藥劑」只在前面有「登記」時才算）
GENERIC_DRUGS = ('銅劑', '登記藥劑', '登記的藥劑')
# 「參考資料沒有提到…」這類誠實句、列點前的引導句不需要切片根據
HONEST = re.compile(r'(參考)?資料(裡)?(只|主要)?(沒有|只有|只提到|只說|只舉|是)|沒有(提到|寫|說|列|整理|比較)')
# 回答開頭的是非判斷，判斷寫反是最嚴重的錯誤，一律給人看
VERDICT = re.compile(r'^(會|不會|有關|沒有關係|可以|不可以|不行|不能|要|不用|不必|需要|不需要|是|不是)[。，、：]')
# 寫作準則允許的固定說法（切片不會有，但不是編造）
TEMPLATES = [
    '實際用藥以農藥資訊服務網最新登記為準使用前詳細查看農藥標示',
    '最後一次施藥後要分別等', '最後一次施藥後要等', '最後一次施藥後', '才能採收', '要等滿天數',
    '參考資料是', '參考資料主要談', '參考資料沒有提到', '參考資料沒有比較哪一種比較好', '參考資料沒有',
    '沒有提到', '沒有整理', '的內容', '所以這裡無法回答', '所以這裡無法告訴您', '這裡無法', '無法給您具體的',
    '建議點平時怎麼預防', '建議查農藥資訊服務網上', '請查農藥資訊服務網上', '的登記藥劑', '或詢問當地農業改良場',
    '建議詢問當地農業改良場', '詢問當地農業改良場', '不能拿來套用在', '可以問我', '或點下方的主題',
    '施藥間隔請看藥劑標示', '請以藥劑標示為準', '請查農藥資訊服務網',
    '防治', '例如', '另外', '所以', '因為', '也就是', '天數是',
]


def norm(text):
    text = unicodedata.normalize('NFKC', text).replace('桔', '橘')
    return re.sub(r'[\s，。、；：「」『』（）()【】!?！？…·,.;:/*•\-]', '', text)


_TEMPLATES = sorted({norm(t) for t in TEMPLATES}, key=len, reverse=True)


def units(answer):
    for raw in re.split(r'[。；\n]', answer):
        raw = re.sub(r'^\s*\d+[.、)]\s*', '', raw).strip()
        if raw:
            yield raw


def coverage(sentence, ctx_norm):
    s = norm(sentence)
    for t in _TEMPLATES:
        s = s.replace(t, '')
    if not s:
        return 1.0, 0, s
    covered = [False] * len(s)
    for i in range(len(s)):
        n = 0
        while i + n < len(s) and s[i:i + n + 1] in ctx_norm:
            n += 1
        if n >= MIN_RUN:
            for k in range(i, i + n):
                covered[k] = True
    miss = covered.count(False)
    return 1 - miss / len(s), miss, s


def ungrounded(answer, ctx):
    ctx_norm = norm(ctx)
    out = []
    for u in units(answer):
        if HONEST.search(u) or u.endswith('：'):
            continue
        cov, miss, _ = coverage(u, ctx_norm)
        if miss > MAX_UNCOVERED and cov < MIN_COVERAGE:
            out.append((u, round(cov, 2), miss))
    return out


def verdict(answer):
    m = VERDICT.match(answer.strip())
    return m.group(1) if m else None


def negated_drugs(ctx, names):
    """切片裡被直接否定的藥（藥名後同一個子句的 20 字內有「沒有登記／不要」）"""
    negated = set()
    for n in names:
        if len(n) < 2:
            continue
        for m in re.finditer(re.escape(n), ctx):
            if DRUG_NEGATION.search(re.split(r'[，。；]', ctx[m.end():m.end() + 20])[0]):
                negated.add(n)
    return negated


def negation_flips(answer, ctx, names):
    """切片裡被直接否定的藥；回答提到它的句子也要有否定詞。"""
    negated = negated_drugs(ctx, names)
    # 只看最長的名稱（鋅錳乃浦 包含 錳乃浦）
    negated = {n for n in negated if not any(n != m and n in m for m in negated)}
    flips = []
    for sent in re.split(r'[。；\n]', answer):
        for n in negated:
            if n in sent and not NEGATION.search(sent) and '沒有' not in sent:
                flips.append(f'{n}：{sent.strip()}')
    return flips


def blocked_drugs(answer, ctx, names):
    """切片裡要用的藥（出現在切片、沒有被否定），回答卻寫成「不要用／避免使用」它。
    例：切片寫潰瘍病的登記藥劑以銅劑為主，回答「不要用登記的銅劑」。"""
    negated = negated_drugs(ctx, list(names) + list(GENERIC_DRUGS))
    allowed = [n for n in list(names) + list(GENERIC_DRUGS) if len(n) >= 2 and n in ctx and n not in negated]
    named = [re.escape(n) for n in sorted(allowed, key=len, reverse=True) if n not in ('登記藥劑', '登記的藥劑')]
    alts = []
    if named:  # 藥名前可以有「登記（的）」：不要用登記的銅劑
        alts.append('(?:登記(?:的)?)?(' + '|'.join(named) + ')')
    if '登記藥劑' in allowed or '登記的藥劑' in allowed:
        alts.append('(登記(?:的)?藥劑)')
    if not alts:
        return []
    pattern = re.compile(PROHIBIT + '(?:' + '|'.join(alts) + ')')
    out = []
    for sent in re.split(r'[。；\n]', answer):
        m = pattern.search(sent)
        if m:
            out.append(f'{next(g for g in m.groups() if g)}：{sent.strip()}')
    return out
