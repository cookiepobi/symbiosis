"""냥냥마을 전시 모드 5분 체험 몬테카를로 시뮬레이터.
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


PLAYERS = {
    # 정확히 이해: 같은 등급끼리만, 가장 높은 등급 쌍 우선, 미시컬 새끼 적극 활용, 상점 고양이로 등급 맞추기
    "expert": dict(label="정확히 이해", t_breed=14, t_challenge=8, p_challenge=.9, p_random=0.0, shop_use=1.0, start=8),
    # 반쯤 이해: 절반은 아무 쌍이나(등급 불일치 → 보너스 없음), 절반은 같은 등급 내 고양이끼리, 느린 조작
    "half": dict(label="반쯤 이해(운)", t_breed=22, t_challenge=12, p_challenge=.65, p_random=0.5, shop_use=0.25, start=15),
    # 참고용: 완전 랜덤
    "novice": dict(label="거의 모름", t_breed=26, t_challenge=12, p_challenge=.55, p_random=1.0, shop_use=0.25, start=20),
}


def goal_hit(k, theme):
    return (k.costume == "santa") if theme == "christmas" else (k.special in ALIENS and k.costume == "alienglasses")


def run(P, player, rng, horizon=300.0):
    pl = PLAYERS[player]
    cats, nid = {}, [0]

    def add(c):
        cats[c.id] = c
        return c

    def new_id():
        nid[0] += 1
        return nid[0]

    mine = []
    for sex, code in P["start"]:
        c = Cat(new_id(), sex, genome_from(code, sex), "mine", -1e6).fin()
        add(c); mine.append(c.id)
    shop = [add(founder(rng, new_id())).id for _ in range(8)]
    coins = P["coins"]
    spent = 0
    t = pl["start"]
    log = []           # (time, kitten summary)
    first_goal = None
    first_dopa = None
    breeds = bonus_breeds = 0
    pen_blocks = 0
    while t < horizon:
        adults = lambda ids: [cats[i] for i in ids if t - cats[i].born >= P["growth"] and t - cats[i].last >= P["cooldown"]]
        own = adults(mine)
        sh = adults(shop)
        pairs = []
        for f in own + sh:
            if f.sex != "M":
                continue
            for m in own + sh:
                if m.sex != "F" or forbidden(f, m):
                    continue
                if f.src == "shop" and m.src == "shop":
                    continue
                pairs.append((f, m))
        if not pairs:
            t += 1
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
                shopc = p[0].src == "shop" or p[1].src == "shop"
                dt = pl["t_breed"] + (pl["t_challenge"] / pl["p_challenge"] if shopc else 0)
                return pg / dt, -dt
            cand = same if player == "expert" else [p for p in same if p[0].src == "mine" and p[1].src == "mine"] or same
            if not cand:
                if player == "expert":
                    t += 1          # 같은 등급 쌍이 풀릴 때까지 기다림
                    continue
                cand = pairs
            choice = max(cand, key=value) if player == "expert" else rng.choice(cand)
        f, m = choice
        shopc = f.src == "shop" or m.src == "shop"
        fee = 0
        if shopc:
            sc = f if f.src == "shop" else m
            base = [10, 25, 60, 150, 2500][sc.grade]
            carriers = sum(1 for loc in ["B", "D", "S", "C", "O"] if len(sc.g[loc]) == 2 and sc.g[loc][0] != sc.g[loc][1])
            fee = round(base * (1 + .15 * carriers) * 1.5)
        # 우리 정원
        if len(mine) >= P["capacity"]:
            pen_blocks += 1
            t += 6
            victim = min((cats[i] for i in mine if cats[i] not in (f, m)), key=lambda c: (c.grade, c.costume is not None))
            mine.remove(victim.id)
            coins += 10
            continue
        dt = pl["t_breed"]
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
                t += 1
                continue
        t += dt
        if t > horizon:
            break
        # 새끼 생성
        sex = "M" if rng.random() < .5 else "F"
        g = {loc: [rng.choice(f.g[loc]), rng.choice(m.g[loc])] for loc in AUTO}
        ma = rng.choice(m.g["O"])
        g["O"] = [ma] if sex == "M" else [f.g["O"][0], ma]
        sp, co, tier = roll_bonus(rng, f.grade, m.grade, P)
        k = add(Cat(new_id(), sex, g, "mine", t, father=f.id, mother=m.id, special=sp, costume=co).fin())
        mine.append(k.id)
        f.last = m.last = t
        breeds += 1
        if f.grade == m.grade:
            bonus_breeds += 1
        dopa = sp is not None or tier >= 1
        if dopa and first_dopa is None:
            first_dopa = t
        if goal_hit(k, P["theme"]) and first_goal is None:
            first_goal = t
        log.append((round(t), f.grade, m.grade, k.ph, sp, co, tier))
    return dict(goal=first_goal, dopa=first_dopa, breeds=breeds, bonus_breeds=bonus_breeds, spent=spent,
                pen_blocks=pen_blocks, log=log, final_cats=len(mine))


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
