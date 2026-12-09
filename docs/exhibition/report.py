"""과제전 체험(시간 제한 없는 자유 플레이) 숫자 검증 리포트.

    python report.py          # 시뮬레이션 → report_data.json + odds_report.html
    python report.py tune     # 목표 비율에 맞춰 맵별 배율을 다시 찾음 (값을 바꾼 뒤 params.gd에 옮겨 적기)

게임 값은 godot/scripts/core/params.gd의 EXHIBITION_* 와 같아야 합니다.
"""
import json, random, sys, html
from nyangsim import BASE, run

# ───── params.gd EXHIBITION_* 와 같은 값 ─────
ODDS = {
    "normal": {"special": [0.026, 0.073, 0.182, 0.222, 0.269], "rare": [0.052, 0.103, 0.172, 0.201, 0.201], "santa": [0.0] * 5},
    "christmas": {"special": [0.010, 0.027, 0.067, 0.083, 0.100], "rare": [0.072, 0.143, 0.240, 0.280, 0.280],
                  "santa": [0.013, 0.040, 0.107, 0.128, 0.160]},
}
SKIN_NORMAL = [0.20, 0.24, 0.28, 0.30, 0.32]
ECON = dict(cooldown=45, growth=40, capacity=32, coins=200, income=[6, 12, 24, 48, 96],
            sell=[60, 120, 240, 480, 960], shop_mult=1.2, dex=[10, 20, 40, 80, 200],
            tut_income=60, tutorial=True, relaxed=True, lock_all=True, goal_unlock=90,
            pen_levels=[(10, 0), (12, 150), (14, 250), (17, 400), (20, 600), (24, 900), (28, 1300), (32, 1800)],
            shop_reset=100)
# 관람객 가정: (비율, 자유 플레이 최소~최대 초). 이해도는 정확히 이해 / 반쯤 이해 반반
MIX = [("short", .25, 60, 180), ("typical", .60, 240, 480), ("long", .15, 600, 900)]
TARGET = {"normal": {"alien": 13, "princess": 12}, "christmas": {"santa": 13, "princess": 7, "alien": 5}}
KIND_NAME = {"alien": "외계 선글라스냥", "princess": "프린세스냥", "santa": "산타냥"}
HORIZON = 900.0


def table(odds):
    return [[odds["special"][g], SKIN_NORMAL[g], odds["rare"][g], odds["santa"][g]] for g in range(5)]


def simulate(theme, odds, n, seed):
    P = dict(BASE); P.update(ECON); P.update(theme=theme, bonus=table(odds))
    rng, lr = random.Random(seed), random.Random(seed + 1)
    out = []
    for pl in ("expert", "half"):
        for _ in range(n):
            r = run(P, pl, rng, horizon=HORIZON)
            u, acc = lr.random(), 0
            for name, w, a, b in MIX:
                acc += w
                if u < acc:
                    r["L"], r["len"] = lr.uniform(a, b), name
                    break
            r["pl"] = pl
            out.append(r)
    return out


def q(vals, p):
    vals = sorted(vals)
    return vals[int(p * (len(vals) - 1))] if vals else 0


def got(r, T=None):
    T = r["L"] if T is None else T
    return r["lucky"] is not None and r["lucky"] <= T


def summarize(res):
    n = len(res)
    kinds = {}
    for r in res:
        if got(r):
            kinds[r["lucky_kind"]] = kinds.get(r["lucky_kind"], 0) + 1
    out = dict(
        total=round(100 * sum(got(r) for r in res) / n, 1),
        kinds={k: round(100 * v / n, 1) for k, v in kinds.items()},
        curve=[round(100 * sum(got(r, m * 60) for r in res) / n, 1) for m in range(16)],
        by_len={name: round(100 * sum(got(r) for r in res if r["len"] == name) / max(1, sum(1 for r in res if r["len"] == name)), 1) for name, *_ in MIX},
        by_pl={pl: round(100 * sum(got(r) for r in res if r["pl"] == pl) / sum(1 for r in res if r["pl"] == pl), 1) for pl in ("expert", "half")},
        econ={})
    for pl in ("expert", "half"):
        rs = [r for r in res if r["pl"] == pl]
        out["econ"][pl] = dict(
            coins={m: [q([r["coin_at"].get(m, 0) for r in rs], p) for p in (.1, .5, .9)] for m in range(0, 13)},
            coin_min_p10=q([r["coin_min"] for r in rs], .1),
            poor_p90=round(q([r["poor_time"] for r in rs], .9)),
            breeds6=q([sum(1 for e in r["log"] if e[0] <= 360) for r in rs], .5),
            same6=q([sum(1 for e in r["log"] if e[0] <= 360 and e[1] == e[2]) for r in rs], .5),
            pen_full=round(100 * sum(1 for r in rs if r["first_pen_full"] is not None) / len(rs), 1),
            pen_full_med=round(q([r["first_pen_full"] for r in rs if r["first_pen_full"] is not None], .5) / 60, 1),
            pen_lv={m: q([max([1] + [l for l, t in r["pen_at"].items() if t <= m * 60]) for r in rs], .5) for m in (4, 6, 8, 10, 12, 15)},
            pen_maxed=round(100 * sum(1 for r in rs if r["pen_lv"] == len(ECON["pen_levels"])) / len(rs)),
            resets=q([r["resets"] for r in rs], .5), sells=q([r["pen_blocks"] for r in rs], .5))
    return out


def tune():
    keymap = {"alien": "special", "princess": "rare", "santa": "santa"}
    for theme, tgt in TARGET.items():
        odds = json.loads(json.dumps(ODDS[theme]))
        for it in range(5):
            s = summarize(simulate(theme, odds, 1500, 11 + it))
            print(theme, it, s["total"], s["kinds"], flush=True)
            for kind, want in tgt.items():
                f = (want / max(.3, s["kinds"].get(kind, 0))) ** .9
                odds[keymap[kind]] = [round(x * f, 3) for x in odds[keymap[kind]]]
        print(theme, json.dumps(odds))


# ───── HTML ─────
C1, C2 = "#257de0", "#f47230"   # 일반 맵 / 크리스마스 맵 (정확히 이해 / 반쯤 이해)


def line_svg(series, xs, ymax, ylab, xlab, w=640, h=240):
    L, R, T, B = 48, 16, 12, 34
    pw, ph = w - L - R, h - T - B
    X = lambda i: L + pw * i / (len(xs) - 1)
    Y = lambda v: T + ph * (1 - v / ymax)
    g = [f'<svg viewBox="0 0 {w} {h}" role="img" style="width:100%;height:auto">']
    for k in range(5):
        v = ymax * k / 4
        g.append(f'<line x1="{L}" x2="{w-R}" y1="{Y(v):.1f}" y2="{Y(v):.1f}" stroke="var(--grid)" />')
        g.append(f'<text x="{L-6}" y="{Y(v)+4:.1f}" text-anchor="end" class="tick">{ylab(v)}</text>')
    for i, x in enumerate(xs):
        if i % max(1, len(xs) // 8) == 0 or i == len(xs) - 1:
            g.append(f'<text x="{X(i):.1f}" y="{h-B+16}" text-anchor="middle" class="tick">{x}</text>')
    g.append(f'<text x="{L+pw/2}" y="{h-4}" text-anchor="middle" class="tick">{xlab}</text>')
    for s in series:
        if s.get("band"):
            lo, hi = s["band"]
            pts = " ".join(f"{X(i):.1f},{Y(v):.1f}" for i, v in enumerate(hi)) + " " + " ".join(f"{X(i):.1f},{Y(v):.1f}" for i, v in reversed(list(enumerate(lo))))
            g.append(f'<polygon points="{pts}" fill="{s["color"]}" opacity=".12" />')
        pts = " ".join(f"{X(i):.1f},{Y(v):.1f}" for i, v in enumerate(s["data"]))
        dash = ' stroke-dasharray="6 4"' if s.get("dash") else ""
        g.append(f'<polyline points="{pts}" fill="none" stroke="{s["color"]}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"{dash}><title>{html.escape(s["name"])}</title></polyline>')
        for i, v in enumerate(s["data"]):
            g.append(f'<circle cx="{X(i):.1f}" cy="{Y(v):.1f}" r="6" fill="transparent"><title>{html.escape(s["name"])} · {xs[i]}: {ylab(v) if not s.get("fmt") else s["fmt"](v)}</title></circle>')
    g.append("</svg>")
    return "".join(g)


def legend(items):
    return '<div class="legend">' + "".join(
        f'<span><i style="border-top:2px {"dashed" if d else "solid"} {c}"></i>{html.escape(t)}</span>' for t, c, d in items) + "</div>"


def page(data):
    nm, xm = data["normal"], data["christmas"]
    mins = [f"{m}분" for m in range(16)]
    tiles = "".join(f'<div class="tile"><div class="lab">{a}</div><div class="val">{b}</div><div class="sub">{c}</div></div>' for a, b, c in [
        ("일반 맵 전체", f'{nm["total"]}%', f'외계 {nm["kinds"].get("alien", 0)} · 프린세스 {nm["kinds"].get("princess", 0)}'),
        ("크리스마스 맵 전체", f'{xm["total"]}%', f'산타 {xm["kinds"].get("santa", 0)} · 프린세스 {xm["kinds"].get("princess", 0)} · 외계 {xm["kinds"].get("alien", 0)}'),
        ("보통 플레이(4~8분)", f'{nm["by_len"]["typical"]}%', f'한 바퀴형 {nm["by_len"]["short"]}% · 오래 {nm["by_len"]["long"]}%'),
        ("6분간 교배", f'{nm["econ"]["half"]["breeds6"]}~{nm["econ"]["expert"]["breeds6"]}번', "반쯤 이해 ~ 정확히 이해, 중앙값"),
    ])
    curve = line_svg([dict(name="일반 맵", data=nm["curve"], color=C1), dict(name="크리스마스 맵", data=xm["curve"], color=C2, dash=True)],
                     mins, 70, lambda v: f"{v:.0f}%", "튜토리얼 뒤 자유 플레이 시간")
    cm = [f"{m}분" for m in range(13)]
    ce = nm["econ"]
    coin = line_svg([dict(name=f"{lab} 중앙값", data=[ce[pl]["coins"][m][1] for m in range(13)], color=c, dash=d,
                          band=([ce[pl]["coins"][m][0] for m in range(13)], [ce[pl]["coins"][m][2] for m in range(13)]), fmt=lambda v: f"{v:.0f}냥")
                     for pl, lab, c, d in (("expert", "정확히 이해", C1, False), ("half", "반쯤 이해", C2, True))],
                    cm, max(500, max(ce["expert"]["coins"][m][2] for m in range(13)) * 1.05), lambda v: f"{v:.0f}", "자유 플레이 시간")
    def tr(cells, head=False):
        t = "th" if head else "td"
        return "<tr>" + "".join(f"<{t}>{c}</{t}>" for c in cells) + "</tr>"
    grades = ["커먼", "언커먼", "레어", "에픽", "미시컬"]
    money = "".join([tr([""] + grades, True),
                     tr(["분당 수입"] + ECON["income"]), tr(["판매가"] + ECON["sell"]),
                     tr(["사랑방 교배비"] + [round(x * ECON["shop_mult"]) for x in ECON["sell"]]), tr(["도감 보상"] + ECON["dex"])])
    odds_rows = [tr(["맵 · 칸"] + grades, True)]
    for th, lab in (("normal", "일반"), ("christmas", "크리스마스")):
        for key, kl in (("special", "스페셜 털"), ("rare", "희귀 스킨"), ("santa", "산타")):
            if th == "normal" and key == "santa":
                continue
            odds_rows.append(tr([f"{lab} · {kl}"] + [f"{x*100:.1f}%" for x in ODDS[th][key]]))
    odds_rows.append(tr(["공통 · 일반 스킨"] + [f"{x*100:.0f}%" for x in SKIN_NORMAL]))
    flow = "".join(tr(r) for r in [
        ["시작 냥", "200", "튜토리얼 첫 수입 연출 +60"], ["재교배 대기", "45초", "부모 둘 다"], ["아기 → 성체", "40초", ""],
        ["귀한 고양이 잠금", "90초", "자유 플레이 시작부터, 3종 모두"], ["돌보기 대기", "20초", "쓰담 등"],
        ["우리 확장", " → ".join(str(c) for c, _ in ECON["pen_levels"]) + "마리", "비용 " + " / ".join(str(x) for _, x in ECON["pen_levels"][1:]) + "냥"],
        ["확장 단계 (중앙값)", f'6분 {ce["half"]["pen_lv"][6]}~{ce["expert"]["pen_lv"][6]} · 12분 {ce["half"]["pen_lv"][12]}~{ce["expert"]["pen_lv"][12]} · 15분 {ce["half"]["pen_lv"][15]}~{ce["expert"]["pen_lv"][15]}', f'반쯤 이해 ~ 정확히 이해. 15분 안에 끝까지 확장: 정확히 이해 {ce["expert"]["pen_maxed"]}%'],
        ["사랑방 손님 새로 받기", f'{ECON["shop_reset"]}냥', f'정확히 이해한 관람객이 15분에 약 {ce["expert"]["resets"]}번'],
        ["냥이 모자란 시간", f'90%가 {ce["expert"]["poor_p90"]}초 이하', "가장 싼 사랑방 손님도 못 고르는 시간 (정확히 이해)"],
    ])
    css = """:root{color-scheme:light dark;--ink:light-dark(#1a1a1a,#efefef);--ink2:light-dark(#666,#9c9c9c);--grid:light-dark(#e7e7e7,#303030);--bg:light-dark(#fff,#191919);--tile:light-dark(#f4f4f2,#232322);--line:light-dark(rgba(11,11,11,.1),rgba(255,255,255,.1))}
:root[data-theme=light]{color-scheme:light}:root[data-theme=dark]{color-scheme:dark}*{box-sizing:border-box;min-width:0}
@media(max-width:520px){table{font-size:12px}td,th{padding:5px 2px}}
body{font-family:system-ui,-apple-system,'Apple SD Gothic Neo','Malgun Gothic',sans-serif;color:var(--ink);background:var(--bg);max-width:760px;margin:0 auto;padding:24px 20px 48px;line-height:1.6}
h1{font-size:22px;font-weight:500;margin:0 0 4px}h2{font-size:17px;font-weight:500;margin:32px 0 8px}p{color:var(--ink2);font-size:14px;margin:4px 0}
.tiles{display:grid;grid-template-columns:repeat(auto-fit,minmax(160px,1fr));gap:10px;margin:18px 0}.tile{background:var(--tile);border-radius:8px;padding:12px}
.lab{font-size:12px;color:var(--ink2)}.val{font-size:24px;font-weight:500;font-variant-numeric:tabular-nums}.sub{font-size:12px;color:var(--ink2)}
.tick{font-size:11px;fill:var(--ink2)}.legend{display:flex;gap:16px;font-size:12px;color:var(--ink2);margin:6px 0}.legend i{display:inline-block;width:16px;margin-right:5px;vertical-align:middle}
table{border-collapse:collapse;width:100%;font-size:13px;font-variant-numeric:tabular-nums}td,th{border-bottom:.5px solid var(--line);padding:6px 4px;text-align:left}th{font-weight:500;color:var(--ink2)}"""
    return f"""<!DOCTYPE html><html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>냥냥마을 과제전 숫자 검증</title><meta name="claude:search" content="고양이 교배 게임의 전시 체험판 숫자를 시뮬레이션으로 검증한 보고서. 자유 플레이 시간별 귀한 고양이 확률 곡선, 냥 잔액 곡선, 수입·판매가·교배비 표와 확률표를 보여 줍니다. 게임 밸런스 리포트."><style>{css}</style></head><body>
<h1>냥냥마을 과제전 숫자 검증</h1>
<p>시간 제한 없는 자유 플레이. 관람객 가정: 한 바퀴형 25%(자유 1~3분) · 보통 60%(4~8분) · 오래 15%(10~15분), 이해도는 정확히 이해 / 반쯤 이해 반반. 시뮬레이션 {data["n"]*2}명 × 맵 2개.</p>
<div class="tiles">{tiles}</div>
<h2>자유 플레이 시간별 귀한 고양이를 만난 비율</h2>
<p>외계 선글라스냥 · 프린세스냥 · 산타냥 중 하나라도. 교배할 때마다 같은 확률이라 시간에 따라 완만하게 오릅니다.</p>
{legend([("일반 맵", C1, False), ("크리스마스 맵", C2, True)])}{curve}
<h2>냥 잔액 (일반 맵)</h2>
<p>선은 중앙값, 띠는 하위 10% ~ 상위 10%. 냥은 사랑방 교배·우리 확장·사랑방 손님 새로 받기에 쓰입니다. 이웃집 교배는 무료라 돈 때문에 놀이가 멈추지는 않습니다.</p>
{legend([("정확히 이해", C1, False), ("반쯤 이해", C2, True)])}{coin}
<h2>돈</h2><table>{money}</table>
<p>수입은 성체·아기 모두, 특수털이나 스킨이 있으면 ×2. 판매가는 스킨 ×1.3, 숨은 유전자 1개당 +15%. 수입은 게임이 자동으로 받습니다.</p>
<h2>시간과 흐름</h2><table>{flow}</table>
<h2>확률표 (같은 등급 부모일 때)</h2><table>{"".join(odds_rows)}</table>
<p>희귀 스킨 칸에서 프린세스는 일반 맵 3종 중 1, 크리스마스 맵 7종 중 1. 외계 털 2종은 스페셜 털 4종 중 2이고 항상 선글라스를 씁니다.</p>
</body></html>"""


if __name__ == "__main__":
    if sys.argv[1:] == ["tune"]:
        tune()
        sys.exit()
    n = 3000
    data = {"n": n}
    for i, theme in enumerate(("normal", "christmas")):
        data[theme] = summarize(simulate(theme, ODDS[theme], n, 101 + i))
        print(theme, data[theme]["total"], data[theme]["kinds"], data[theme]["by_len"], flush=True)
    json.dump(data, open("report_data.json", "w", encoding="utf-8"), ensure_ascii=False)
    open("odds_report.html", "w", encoding="utf-8").write(page(data))
