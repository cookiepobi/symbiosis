"""냥냥마을 전시 모드 몬테카를로 시뮬레이터 (자유 플레이 검증은 report.py가 이 run()을 씀).
godot/scripts/{genetics,core}의 규칙을 그대로 옮김:
- 멘델 유전 (B,D,S,C 상염색체 + O X연관), 표현형 판정 순서 동일
- 보너스 추첨은 부모 등급이 같을 때만, 스페셜(→미시컬) 1/4 확률로 4종, 스킨 tier0/1/2 순차 차감
- 전시 규칙(제안): 외계 민트/라임(special_1/4)은 무조건 외계 선글라스, 선글라스는 일반 스킨 풀에서 제거
"""
import random, json, sys, math
from dataclasses import dataclass, field

FREQ = {"B": {"B": .70, "b": .30}, "D": {"D": .70, "d": .30}, "S": {"S": .28, "s": .72},
        "C": {"C": .90, "cs": .10}, "O": {"O": .15, "o": .85}}
AUTO = ["B", "D", "S", "C"]
GRADE = {"black": 0, "black_bicolor": 0, "chocolate": 0, "blue": 0, "chocolate_bicolor": 0,
         "blue_bicolor": 1, "lilac": 1, "white": 1, "cheese": 1,
         "lilac_bicolor": 2, "calico": 2, "siamese": 3, "ragdoll": 3}
NAME = {"black": "블랙", "black_bicolor": "블랙 바이컬러", "chocolate": "초콜릿", "blue": "블루",
        "chocolate_bicolor": "초콜릿 바이컬러", "blue_bicolor": "블루 바이컬러", "lilac": "라일락",
        "lilac_bicolor": "라일락 바이컬러", "white": "화이트", "cheese": "치즈", "calico": "삼색",
        "siamese": "샴", "ragdoll": "랙돌"}
SPECIALS = ["special_1", "special_2", "special_3", "special_4"]
SPECIAL_NAME = {"special_1": "외계 민트+선글라스", "special_2": "오로라", "special_3": "우주", "special_4": "외계 라임+선글라스"}
ALIENS = ("special_1", "special_4")


def skin_pool(tier, theme, glasses_in_pool=False):
    normal = [["chef", "navy", "detective", "hanbok", "monster", "pinkmonster"], ["wizard", "crown", "princess"] + (["alienglasses"] if glasses_in_pool else []), []]
    xmas = [["rudolph", "candycane", "snowberry", "snowman", "festivefir"],
            ["nutcracker", "midnightrabbit", "matchgirl", "storybookwolf"], ["santa"]]
    return normal[tier] + xmas[tier] if theme == "christmas" else normal[tier]


def phenotype(g):
    if g["C"] == ["cs", "cs"]:
        return "ragdoll" if "S" in g["S"] else "siamese"
    o = g["O"]
    if len(o) == 2 and o[0] != o[1]:
        return "calico"
    if "O" in o:
        return "cheese"
    if g["S"] == ["S", "S"]:
        return "white"
    dense = "D" in g["D"]
    base = ("black" if dense else "blue") if "B" in g["B"] else ("chocolate" if dense else "lilac")
    return base + "_bicolor" if "S" in g["S"] else base


def draw(rng, t):
    r = rng.random()
    for k, v in t.items():
        r -= v
        if r < 0:
            return k
    return k


@dataclass
class Cat:
    id: int
    sex: str
    g: dict
    src: str           # mine / shop
    born: float        # 성체 판정용 (birth time)
    last: float = -1e9
    father: int = None
    mother: int = None
    special: str = None
    costume: str = None
    ph: str = ""
    grade: int = 0

    def fin(self):
        self.ph = phenotype(self.g)
        self.grade = 4 if self.special else GRADE[self.ph]
        return self


def genome_from(code, sex):
    # "BBDDss" 형식 + 선택적 C/O
    g = {"B": [code[0], code[1]], "D": [code[2], code[3]], "S": [code[4], code[5]], "C": ["C", "C"],
         "O": ["o"] if sex == "M" else ["o", "o"]}
    return g


def founder(rng, cid, sex=None, t=0.0):
    sex = sex or ("M" if rng.random() < .5 else "F")
    g = {}
    for loc in ["B", "D", "S", "C", "O"]:
        g[loc] = [draw(rng, FREQ[loc])] if (loc == "O" and sex == "M") else [draw(rng, FREQ[loc]), draw(rng, FREQ[loc])]
    return Cat(cid, sex, g, "shop", t - 1e6).fin()


def roll_bonus(rng, a, b, P):
    if a != b:
        return None, None, -1
    row = P["bonus"][a]
    special = None
    if rng.random() < row[0]:
        special = rng.choice(SPECIALS)
    costume, tier_hit = None, -1
    r = rng.random()
    for tier in range(3):
        r -= row[tier + 1]
        if r < 0:
            pool = skin_pool(tier, P["theme"], not P.get("alien_glasses", True))
            if pool:
                costume, tier_hit = rng.choice(pool), tier
            break
    if P.get("alien_glasses", True) and special in ALIENS:
        costume, tier_hit = "alienglasses", 1
    return special, costume, tier_hit


def forbidden(a, b):
    if a.father == b.id or a.mother == b.id or b.father == a.id or b.mother == a.id:
        return True
    if (a.father is not None and a.father == b.father) or (a.mother is not None and a.mother == b.mother):
        return True
    return False


# 위치 (godot 맵 좌표) · 이동속도 3.8/s, 길이 꺾이는 만큼 1.3배 + 지도 열고 고르는 2초
ZONES = {"breed": (-15.0, 23.3), "n1": (-10.6, -14.3), "n2": (3.7, -17.3), "n3": (21.8, -13.8),
         "n4": (-17.8, 8.7), "n5": (-26.8, -14.3)}
SPEED, PATH, MAP_SEC = 3.8, 1.3, 2.0


def travel(a, b):
    if a == b:
        return 0.0
    (x1, z1), (x2, z2) = ZONES[a], ZONES[b]
    return math.hypot(x1 - x2, z1 - z2) / SPEED * PATH + MAP_SEC


def cross(rng, f, m, sex=None):
    sex = sex or ("M" if rng.random() < .5 else "F")
    g = {loc: [rng.choice(f.g[loc]), rng.choice(m.g[loc])] for loc in AUTO}
    ma = rng.choice(m.g["O"])
    g["O"] = [ma] if sex == "M" else [f.g["O"][0], ma]
    return sex, g


PLAYERS = {
    # 정확히 이해: 같은 등급끼리만, 가장 높은 등급 쌍 우선, 미시컬 새끼 적극 활용, 상점 고양이로 등급 맞추기
    "expert": dict(label="정확히 이해", p_reset=.2, p_expand=1.0, t_idle=10, t_breed=14, t_challenge=8, p_challenge=.9, p_random=0.0, shop_use=1.0, start=8, start_tut=4),
    # 반쯤 이해: 절반은 아무 쌍이나(등급 불일치 → 보너스 없음), 절반은 같은 등급 내 고양이끼리, 느린 조작
    "half": dict(label="반쯤 이해(운)", p_reset=.05, p_expand=.7, t_idle=18, t_breed=22, t_challenge=12, p_challenge=.65, p_random=0.5, shop_use=0.25, start=15, start_tut=10),
    # 참고용: 완전 랜덤
    "novice": dict(label="거의 모름", p_reset=.03, p_expand=.5, t_idle=18, t_breed=26, t_challenge=12, p_challenge=.55, p_random=1.0, shop_use=0.25, start=20, start_tut=15),
}


def goal_hit(k, theme):
    return (k.costume == "santa") if theme == "christmas" else (k.special in ALIENS and k.costume == "alienglasses")


def lucky_kind(k):
    """축하 카드 대상 (게임 ExhibitionSession.lucky_kind와 같음)"""
    if k.special in ALIENS:
        return "alien"
    if k.costume == "santa":
        return "santa"
    if k.costume == "princess":
        return "princess"
    return None


def run(P, player, rng, horizon=300.0):
    pl = PLAYERS[player]
    econ = "income" in P          # 전시 경제(분당 수입·판매가·사랑방 교배비·도감 보상)
    sell_tab = P.get("sell", [10, 25, 60, 150, 2500])
    shop_mult = P.get("shop_mult", 1.5)
    cats, nid = {}, [0]

    def add(c):
        cats[c.id] = c
        return c

    def new_id():
        nid[0] += 1
        return nid[0]

    def carriers(c):
        return sum(1 for loc in ["B", "D", "S", "C", "O"] if len(c.g[loc]) == 2 and c.g[loc][0] != c.g[loc][1])

    def sell_price(c):
        base = sell_tab[4] if c.special else sell_tab[c.grade]
        if c.costume:
            base *= 1.3
        return round(base * (1 + .15 * carriers(c)))

    def shop_fee(c):
        if econ:
            return round(sell_price(c) * shop_mult)
        return round([10, 25, 60, 150, 2500][c.grade] * (1 + .15 * carriers(c)) * 1.5)

    def income_rate(c):   # 냥/초
        inc = P["income"]
        base = inc[c.grade]
        if c.special:
            base = max(base, inc[4])
        if c.special or c.costume:
            base *= 2
        return base / 60.0

    dex = set()

    def dex_key(c):
        if c.special:
            return c.special
        return "calico:%d" % rng.randrange(3) if c.ph == "calico" else c.ph

    def register(c, silent=False):
        key = dex_key(c)
        if key in dex:
            return 0
        dex.add(key)
        if silent or not econ:
            return 0
        return P["dex"][4] if c.special else P["dex"][c.grade]

    mine = []
    for sex, code in P["start"]:
        c = Cat(new_id(), sex, genome_from(code, sex), "mine", -1e6).fin()
        add(c); mine.append(c.id)
        register(c, True)
    shop = [add(founder(rng, new_id())).id for _ in range(8)]
    npc = {}   # cat id -> 이웃 구역
    pos = "breed"
    coins = P["coins"]
    if P.get("tutorial"):
        # 튜토리얼이 끝난 상태: 이웃 5집 × 4마리(첫째 수컷, 둘째 암컷), n4 둘째는 삼색 암컷
        for z in ("n1", "n2", "n3", "n4", "n5"):
            for i in range(4):
                c = add(founder(rng, new_id(), "M" if i == 0 else ("F" if i == 1 else None)))
                c.src = "npc"
                if z == "n4" and i == 1:
                    c.g = {"B": ["B", "b"], "D": ["D", "d"], "S": ["s", "s"], "C": ["C", "C"], "O": ["O", "o"]}
                    c.fin()
                    calico_mom = c
                npc[c.id] = z
        black_m, white_m = cats[mine[0]], cats[mine[2]]
        guests = [cats[i] for i in shop if cats[i].sex == "F"]
        guest = min(guests, key=lambda c: c.grade) if guests else cats[shop[0]]
        if econ:
            coins -= shop_fee(guest)              # 튜토리얼 첫 교배도 사랑방 교배비를 냄
        # ① 검은 수컷 × 사랑방 손님(가장 낮은 등급 암컷) → 평범한 아기 (스페셜·스킨 없음)
        sex, g = cross(rng, black_m, guest)
        k1 = add(Cat(new_id(), sex, g, "mine", -45.0, father=black_m.id, mother=guest.id).fin())
        black_m.last = guest.last = -45.0
        # ② 흰 수컷 × 이웃 삼색 → 삼색 암컷 (희귀 등급), 아빠 o / 엄마 O 고정
        _, g = cross(rng, white_m, calico_mom, "F")
        g["O"] = ["o", "O"]
        k2 = add(Cat(new_id(), "F", g, "mine", -5.0, father=white_m.id, mother=calico_mom.id).fin())
        white_m.last = calico_mom.last = -5.0
        mine += [k1.id, k2.id]
        coins += register(k1) + register(k2) + P.get("tut_income", 0)
        pos = "n4"
    spent = 0
    t = pl["start_tut"] if P.get("tutorial") else pl["start"]
    log = []           # (time, kitten summary)
    first_goal = first_dopa = first_lucky = None
    lucky_k = None
    breeds = bonus_breeds = 0
    pen_blocks = 0
    first_pen_full = None
    poor_time = 0.0          # 가장 싼 사랑방 손님도 못 고르는 시간(초)
    levels = P.get("pen_levels")          # [(수용, 비용), ...] 있으면 1단계부터 확장
    pen_lv = 1
    pen_at = {}                            # 단계 → 도달 시각
    pen_spent = reset_spent = resets = 0
    capacity = (lambda: levels[pen_lv - 1][0]) if levels else (lambda: P["capacity"])
    cheapest = [0]
    travel_sum = 0.0
    coin_at = {}             # 분 → 잔액
    coin_min = coins
    next_refresh = P.get("refresh", 1e9)

    def advance(dt):
        nonlocal t, coins
        nonlocal poor_time
        if econ and dt > 0:
            if coins < cheapest[0]:
                poor_time += dt
            coins += sum(income_rate(cats[i]) for i in mine) * dt
        t += dt

    while t < horizon:
        while econ and t >= next_refresh:      # 사랑방 손님 교체
            shop[:] = [add(founder(rng, new_id(), t=t)).id for _ in range(8)]
            next_refresh += P["refresh"]
        for mnt in range(int(horizon // 60) + 1):
            if mnt not in coin_at and t >= mnt * 60:
                coin_at[mnt] = round(coins)
        coin_min = min(coin_min, coins)
        adults = lambda ids: [cats[i] for i in ids if t - cats[i].born >= P["growth"] and t - cats[i].last >= P["cooldown"]]
        own = adults(mine)
        sh = adults(shop)
        nb = adults(list(npc))
        pairs = []
        for f in own + sh + nb:
            if f.sex != "M":
                continue
            for m in own + sh + nb:
                if m.sex != "F" or forbidden(f, m):
                    continue
                if f.src != "mine" and m.src != "mine":
                    continue
                pairs.append((f, m))
        fee_of = lambda p: shop_fee(p[0] if p[0].src == "shop" else p[1]) if (p[0].src == "shop" or p[1].src == "shop") else 0
        if econ:   # 냥이 모자란 사랑방 쌍은 고를 수 없음 → 다른 쌍으로
            pairs = [p for p in pairs if fee_of(p) <= coins]
            cheapest[0] = min(shop_fee(cats[i]) for i in shop)
        loc = lambda p: npc.get(p[0].id) or npc.get(p[1].id) or "breed"
        R = P.get("shop_reset")
        if econ and R and coins >= R + cheapest[0] and rng.random() < pl.get("p_reset", 0):
            # 내 가장 높은 등급(미시컬 제외) 성체와 등급이 맞는 이성 손님이 없으면 냥을 내고 손님을 새로 받음
            best = max((c for c in own if c.grade < 4), key=lambda c: c.grade, default=None)
            if best is not None and best.grade >= 1 and not any(cats[i].grade == best.grade and cats[i].sex != best.sex for i in shop):
                coins -= R; reset_spent += R; resets += 1
                shop[:] = [add(founder(rng, new_id(), t=t)).id for _ in range(8)]
                advance(4)
                continue
        if not pairs:
            advance(1)
            continue
        own_pairs = [p for p in pairs if p[0].src == "mine" and p[1].src == "mine"]
        same = [p for p in pairs if p[0].grade == p[1].grade]
        if rng.random() < pl["p_random"]:
            pool = own_pairs if (own_pairs and rng.random() > pl["shop_use"]) else pairs
            choice = rng.choice(pool)
        else:
            def value(p):
                g = p[0].grade
                row = P["bonus"][g]
                pg = (row[3] if P["theme"] == "christmas" else row[0] / 2)
                shopc = p[0].src != "mine" or p[1].src != "mine"
                dt = pl["t_breed"] + (pl["t_challenge"] / pl["p_challenge"] if shopc else 0) + travel(pos, loc(p))
                return pg / dt, -dt
            cand = same if player == "expert" else [p for p in same if p[0].src == "mine" and p[1].src == "mine"] or same
            if not cand:
                if player == "expert":
                    advance(1)          # 같은 등급 쌍이 풀릴 때까지 기다림
                    continue
                cand = pairs
            choice = max(cand, key=value) if player == "expert" else rng.choice(cand)
        f, m = choice
        shopc = f.src != "mine" or m.src != "mine"   # 사랑방 손님·이웃 고양이 = 미니게임
        fee = fee_of(choice)
        # 우리 정원
        if len(mine) >= capacity():
            if levels and pen_lv < len(levels) and coins >= levels[pen_lv][1] and rng.random() < pl.get("p_expand", 1):
                coins -= levels[pen_lv][1]; pen_spent += levels[pen_lv][1]
                pen_lv += 1; pen_at[pen_lv] = t
                advance(5)
                continue
            pen_blocks += 1
            if first_pen_full is None:
                first_pen_full = t
            victim = min((cats[i] for i in mine if cats[i] not in (f, m)), key=lambda c: (c.grade, c.costume is not None))
            mine.remove(victim.id)
            coins += sell_price(victim) if econ else 10
            advance(6)
            continue
        move = travel(pos, loc(choice))
        travel_sum += move
        dt = pl["t_breed"] + move + (pl.get("t_idle", 0) if P.get("relaxed") else 0)   # 교배 사이 구경·쓰담·도감
        pos = loc(choice)
        if shopc:
            while True:
                if coins < fee:
                    dt = None
                    break
                coins -= fee; spent += fee
                dt += pl["t_challenge"]
                if rng.random() < pl["p_challenge"]:
                    break
                fee = math.ceil(fee / 2)
            if dt is None:
                advance(1)
                continue
        advance(dt)
        if t > horizon:
            break
        # 새끼 생성
        sex, g = cross(rng, f, m)
        sp, co, tier = roll_bonus(rng, f.grade, m.grade, P)
        if t < P.get("goal_unlock", 0):
            if P.get("lock_all"):   # 과제전: 초반엔 귀한 고양이 3종 모두 잠금 (게임 CatEngine.roll_bonus와 같은 처리)
                if sp in ALIENS:
                    sp = rng.choice([x for x in SPECIALS if x not in ALIENS])
                    co, tier = None, -1
                    r = rng.random()
                    for tr in range(3):
                        r -= P["bonus"][f.grade][tr + 1]
                        if r < 0:
                            pool = skin_pool(tr, P["theme"])
                            if pool:
                                co, tier = rng.choice(pool), tr
                            break
                if co in ("santa", "princess"):
                    co, tier = rng.choice([x for x in skin_pool(1, P["theme"]) if x != "princess"]), 1
            else:   # 이전 규칙: 일반 맵 외계 / 크리스마스 산타만 잠금
                if P["theme"] != "christmas" and sp in ALIENS:
                    sp = rng.choice([x for x in SPECIALS if x not in ALIENS])
                    co, tier = None, -1
                    r = rng.random()
                    for tr in range(3):
                        r -= P["bonus"][f.grade][tr + 1]
                        if r < 0:
                            pool = skin_pool(tr, P["theme"])
                            if pool:
                                co, tier = rng.choice(pool), tr
                            break
                if P["theme"] == "christmas" and co == "santa":
                    co, tier = rng.choice(["nutcracker", "midnightrabbit", "matchgirl", "storybookwolf"]), 1
            if sp in ALIENS:
                co, tier = "alienglasses", 1
        k = add(Cat(new_id(), sex, g, "mine", t, father=f.id, mother=m.id, special=sp, costume=co).fin())
        mine.append(k.id)
        coins += register(k)
        f.last = m.last = t
        breeds += 1
        if f.grade == m.grade:
            bonus_breeds += 1
        dopa = sp is not None or tier >= 1
        if dopa and first_dopa is None:
            first_dopa = t
        if goal_hit(k, P["theme"]) and first_goal is None:
            first_goal = t
        if lucky_kind(k) and first_lucky is None:
            first_lucky, lucky_k = t, lucky_kind(k)
        log.append((round(t), f.grade, m.grade, k.ph, sp, co, tier))
    return dict(goal=first_goal, dopa=first_dopa, lucky=first_lucky, lucky_kind=lucky_k, breeds=breeds,
                bonus_breeds=bonus_breeds, spent=spent, pen_blocks=pen_blocks, first_pen_full=first_pen_full,
                poor_time=poor_time, pen_lv=pen_lv, pen_at=pen_at, pen_spent=pen_spent, resets=resets, reset_spent=reset_spent, coin_at=coin_at, coin_min=round(coin_min), log=log,
                final_cats=len(mine), travel=travel_sum)


def summarize(P, player, n=4000, seed=1):
    rng = random.Random(seed)
    res = [run(P, player, rng) for _ in range(n)]
    hit = lambda key, T: sum(1 for r in res if r[key] is not None and r[key] <= T) / n
    curve = [round(hit("goal", T) * 100, 2) for T in range(0, 301, 10)]
    dcurve = [round(hit("dopa", T) * 100, 2) for T in range(0, 301, 10)]
    br = sorted(r["breeds"] for r in res)
    sp = sorted(r["spent"] for r in res)
    # 결과물 분포
    kinds = {}
    tot = 0
    for r in res:
        for (_, fg, mg, ph, s, c, tier) in r["log"]:
            tot += 1
            if s:
                key = "미시컬 · " + SPECIAL_NAME[s]
            elif tier == 2:
                key = "산타냥 (최고 스킨)"
            elif tier == 1:
                key = "희귀 스킨"
            elif tier == 0:
                key = "일반 스킨"
            else:
                key = "스킨 없음"
            kinds[key] = kinds.get(key, 0) + 1
    return dict(player=player, success=round(hit("goal", 300) * 100, 1), success3=round(hit("goal", 180) * 100, 1),
                dopa3=round(hit("dopa", 180) * 100, 1), dopa5=round(hit("dopa", 300) * 100, 1),
                breeds_med=br[n // 2], breeds_p10=br[n // 10], breeds_p90=br[9 * n // 10],
                bonus_share=round(sum(r["bonus_breeds"] for r in res) / max(1, sum(r["breeds"] for r in res)) * 100, 1),
                travel_avg=round(sum(r["travel"] for r in res) / n, 1),
                spent_p95=sp[int(n * .95)], spent_max=sp[-1], pen_blocks=round(sum(r["pen_blocks"] for r in res) / n, 2),
                curve=curve, dcurve=dcurve,
                kinds={k: round(v / tot * 100, 2) for k, v in sorted(kinds.items(), key=lambda kv: -kv[1])})


BASE = dict(theme="normal", cooldown=60, growth=30, coins=999, capacity=6,
            start=[("M", "BBDDss"), ("F", "BBDDss"), ("M", "BBDDSS"), ("F", "BBDDSS")],
            bonus=[[0.03, 0.14, 0.03, 0.01], [0.08, 0.20, 0.07, 0.03], [0.20, 0.28, 0.12, 0.08],
                   [0.24, 0.30, 0.14, 0.10], [0.30, 0.32, 0.16, 0.12]])

if __name__ == "__main__":
    P = dict(BASE)
    if len(sys.argv) > 1:
        P.update(json.loads(sys.argv[1]))
    for th in ["normal", "christmas"]:
        P["theme"] = th
        for pl in ["expert", "half", "novice"]:
            s = summarize(P, pl, n=2000)
            print(th, pl, {k: v for k, v in s.items() if k not in ("curve", "dcurve", "kinds")})
