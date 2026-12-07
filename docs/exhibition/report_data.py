import json, random
from nyangsim import BASE, summarize, run, skin_pool, SPECIAL_NAME

T0 = [.20, .24, .28, .30, .32]
T1 = [.09, .18, .30, .35, .35]
PRESETS = {
    "현재 배포값": dict(cooldown=60, growth=30, capacity=6, coins=999, alien_glasses=False,
                   bonus_normal=BASE["bonus"], bonus_christmas=BASE["bonus"]),
    "전시 20%": dict(cooldown=20, growth=20, capacity=30, coins=3000,
                   special=[.027, .067, .174, .201, .254], santa=[.014, .036, .100, .124, .149]),
    "전시 25%": dict(cooldown=20, growth=20, capacity=30, coins=3000,
                   special=[.034, .093, .232, .285, .344], santa=[.016, .048, .128, .154, .192]),
}


def tables(p):
    if "bonus_normal" in p:
        return p["bonus_normal"], p["bonus_christmas"]
    n = [[p["special"][i], T0[i], T1[i], 0.0] for i in range(5)]
    c = [[p["special"][i], T0[i], T1[i], p["santa"][i]] for i in range(5)]
    return n, c


def per_breed(row, theme, glasses):
    sp, t0, t1, t2 = row
    out = {}
    q = sp / 4
    out["외계 민트" + ("+선글라스" if glasses else "")] = q
    out["외계 라임" + ("+선글라스" if glasses else "")] = q
    out["오로라"] = q
    out["우주"] = q
    # 스킨 추첨은 털과 독립. 외계냥이면 스킨 결과는 선글라스로 덮어씀
    rest = 1 - (2 * q if glasses else 0)
    t2eff = t2 if skin_pool(2, theme) else 0
    out["산타냥"] = t2eff * rest
    out["희귀 스킨"] = t1 * rest
    out["일반 스킨"] = t0 * rest
    if not glasses:
        out["(참고) 선글라스 단독 스킨"] = t1 * rest * (1 / 4 if theme == "normal" else 1 / 13)
    out["goal"] = (t2eff if theme == "christmas" else (2 * q if glasses else 2 * q * t1 * (1 / 4)))
    return {k: round(v * 100, 2) for k, v in out.items()}


def route_stats(P, n=1500):
    rng = random.Random(5)
    combos = {}
    tot = 0
    for _ in range(n):
        r = run(P, "expert", rng)
        for (_, fg, mg, *_rest) in r["log"]:
            key = f"{fg}-{mg}"
            combos[key] = combos.get(key, 0) + 1
            tot += 1
    return {k: round(v / n, 2) for k, v in sorted(combos.items(), key=lambda kv: -kv[1])}


data = {}
for name, p in PRESETS.items():
    bn, bc = tables(p)
    glasses = p.get("alien_glasses", True)
    entry = {"params": {k: v for k, v in p.items() if k not in ("bonus_normal", "bonus_christmas")},
             "tables": {"normal": bn, "christmas": bc}, "themes": {}}
    for theme, b in (("normal", bn), ("christmas", bc)):
        P = dict(BASE)
        P.update(cooldown=p["cooldown"], growth=p["growth"], capacity=p["capacity"], coins=p["coins"],
                 theme=theme, bonus=b, alien_glasses=glasses, tutorial=p.get("tutorial", True),
                 goal_unlock=p.get("goal_unlock", 0 if name == "현재 배포값" else 90))
        res = {pl: summarize(P, pl, n=5000, seed=21) for pl in ("expert", "half", "novice")}
        mix = round((res["expert"]["success"] + res["half"]["success"]) / 2, 1)
        entry["themes"][theme] = {"players": res, "mix": mix,
                                  "per_breed": [per_breed(b[g], theme, glasses) for g in range(5)],
                                  "route": route_stats(P) if name != "현재 배포값" else {}}
        print(name, theme, "mix", mix, {pl: (res[pl]["success"], res[pl]["dopa3"], res[pl]["breeds_med"], res[pl]["travel_avg"]) for pl in res}, flush=True)
    data[name] = entry
json.dump(data, open("report_data.json", "w", encoding="utf-8"), ensure_ascii=False)
