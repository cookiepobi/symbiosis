import json, sys
from nyangsim import BASE, summarize

SP_SHAPE = [.375, 1, 2.5, 3, 3.75]
T0 = [.20, .24, .28, .30, .32]
T1_SHAPE = [.5, 1, 1.7, 2, 2.3]
T2_SHAPE = [.33, 1, 2.67, 3.33, 4]
import os
MIX = {"half": 1.0} if os.environ.get("HALF") else {"expert": .5, "half": .5}


def table(s, u, c, theme):
    rows = []
    for i in range(5):
        sp = min(.6, s * SP_SHAPE[i])
        t1 = min(.35, u * T1_SHAPE[i])
        t2 = min(.4, c * T2_SHAPE[i]) if theme == "christmas" else 0.0
        rows.append([round(sp, 4), T0[i], round(t1, 4), round(t2, 4)])
    return rows


def P_for(theme, s, u, c, extra):
    P = dict(BASE)
    P.update(extra)
    P["theme"] = theme
    P["bonus"] = table(s, u, c, theme)
    return P


def mix_success(P, n, key="success"):
    out = {pl: summarize(P, pl, n=n, seed=7) for pl in MIX}
    return sum(MIX[pl] * out[pl][key] for pl in MIX), out


def bisect(fn, target, lo, hi, it=9):
    for _ in range(it):
        mid = (lo + hi) / 2
        if fn(mid) < target:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


if __name__ == "__main__":
    extra = json.loads(sys.argv[1])
    targets = [float(x) for x in sys.argv[2].split(",")]
    u = float(sys.argv[3]) if len(sys.argv) > 3 else .10
    result = {}
    for T in targets:
        s = bisect(lambda s: mix_success(P_for("normal", s, u, 0, extra), 1500)[0], T, 0.0, .30)
        c = bisect(lambda c: mix_success(P_for("christmas", s, u, c, extra), 1500)[0], T, 0.0, .20)
        result[str(int(T))] = {"s": round(s, 4), "c": round(c, 4), "u": u}
        print(T, result[str(int(T))], flush=True)
    json.dump(result, open("tuned.json", "w"))
