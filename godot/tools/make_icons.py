"""UI 선 아이콘(assets/ui/icons/*.svg)을 만든다. 컨셉 시트의 둥근 선 아이콘 스타일.
흰색으로 그리고 Godot에서 modulate/icon color로 색을 입힘 (coin 등 몇 개만 고유색).
    python godot/tools/make_icons.py
"""
import os

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "icons")
S = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round">%s</svg>'
F = 'fill="#fff" stroke="none"'

I = {
    "cat": '<path %s d="M4.6 20.5C3.5 18.9 3 17 3 15c0-1.7.4-3.2 1.1-4.6L3.7 3.6l4.9 2.8C9.6 6 10.8 5.8 12 5.8s2.4.2 3.4.6l4.9-2.8-.4 6.8c.7 1.4 1.1 2.9 1.1 4.6 0 2-.5 3.9-1.6 5.5z"/>' % F,
    "map": '<path d="M3 6.5l6-2.5 6 2.5 6-2.5v13.5l-6 2.5-6-2.5-6 2.5z"/><path d="M9 4v13.5M15 6.5V20"/>',
    "gear": '<circle cx="12" cy="12" r="3.2"/><path d="M12 2.8l1.5 2.2 2.6-.8.6 2.7 2.6.8-.8 2.6 2.2 1.7-2.2 1.7.8 2.6-2.6.8-.6 2.7-2.6-.8-1.5 2.2-1.5-2.2-2.6.8-.6-2.7-2.6-.8.8-2.6L2.8 12l2.2-1.7-.8-2.6 2.6-.8.6-2.7 2.6.8z"/>',
    "paw": '<g %s><circle cx="6.3" cy="10" r="2"/><circle cx="9.9" cy="6.3" r="2"/><circle cx="14.1" cy="6.3" r="2"/><circle cx="17.7" cy="10" r="2"/><path d="M12 11.5c2.8 0 5.3 3 5.3 5.4 0 2-1.6 2.6-3 2.6-1 0-1.5-.5-2.3-.5s-1.3.5-2.3.5c-1.4 0-3-.6-3-2.6 0-2.4 2.5-5.4 5.3-5.4z"/></g>' % F,
    "eye": '<path d="M2 12s3.6-6.5 10-6.5S22 12 22 12s-3.6 6.5-10 6.5S2 12 2 12z"/><circle cx="12" cy="12" r="3"/>',
    "heart": '<path %s d="M12 20.5S3 15.2 3 9.3C3 6.6 5 4.5 7.6 4.5c1.8 0 3.3 1 4.4 2.6 1.1-1.6 2.6-2.6 4.4-2.6C19 4.5 21 6.6 21 9.3c0 5.9-9 11.2-9 11.2z"/>' % F,
    "home": '<path d="M3 11l9-7 9 7"/><path d="M5.5 9.5V20h13V9.5M10 20v-6h4v6"/>',
    "fence": '<path d="M5 20.5V8l2-2.5L9 8v12.5M10 20.5V8l2-2.5L14 8v12.5M15 20.5V8l2-2.5L19 8v12.5M3 11.5h18M3 16.5h18"/>',
    "shop": '<path d="M4 9.5l1.6-5.5h12.8L20 9.5"/><path d="M4 9.5c0 1.6 1.2 2.8 2.7 2.8s2.6-1.2 2.6-2.8c0 1.6 1.2 2.8 2.7 2.8s2.7-1.2 2.7-2.8c0 1.6 1.1 2.8 2.6 2.8S20 11.1 20 9.5"/><path d="M5.5 12v8.5h13V12M10 20.5v-5h4v5"/>',
    "book": '<path d="M12 6.5C10 5 7 4.5 3.5 5v14c3.5-.5 6.5 0 8.5 1.5 2-1.5 5-2 8.5-1.5V5C17 4.5 14 5 12 6.5zM12 6.5v14"/>',
    "clock": '<circle cx="12" cy="12" r="9"/><path d="M12 7v5l3.2 2"/>',
    "broom": '<path d="M15.5 2.5l-3.8 8.5"/><path d="M7 11h8l2 10H5z"/><path d="M8.6 15l-.6 6M12 15v6M15.2 15l.4 6"/>',
    "bowl": '<path d="M3 12h18c0 4.4-4 8-9 8s-9-3.6-9-8z"/><path d="M8 8.5c1-1 1-2 0-3.2M12 8.5c1-1 1-2 0-3.2M16 8.5c1-1 1-2 0-3.2"/>',
    "yarn": '<circle cx="11" cy="11.5" r="8"/><path d="M5.5 7c4 .3 8 3.5 9.5 10.5M3.5 12.5c4-1 8.5 1 10.5 6.5M9 3.8c3 2 4.8 6.5 4.6 12"/><path d="M17.2 17.5c1.5 1 3 1.2 4.3 1"/>',
    "hand": '<path d="M7.5 12V6.8a1.5 1.5 0 013 0V11M10.5 11V5.3a1.5 1.5 0 013 0V11M13.5 11V6.3a1.5 1.5 0 013 0V12M16.5 12V9a1.5 1.5 0 013 0v5c0 4-3 7-7 7-2.7 0-4.7-1.3-6.2-3.6l-2.4-3.6c-.6-1 .6-2.2 1.6-1.5l2 1.5"/>',
    "search": '<circle cx="10.5" cy="10.5" r="6.5"/><path d="M15.5 15.5L21 21"/>',
    "list": '<path d="M8.5 6h12M8.5 12h12M8.5 18h12"/><g %s><circle cx="4.2" cy="6" r="1.4"/><circle cx="4.2" cy="12" r="1.4"/><circle cx="4.2" cy="18" r="1.4"/></g>' % F,
    "lock": '<rect x="5" y="10.5" width="14" height="10.5" rx="2.5"/><path d="M8 10.5V8a4 4 0 018 0v2.5M12 14.5v2.5"/>',
    "check": '<path d="M5 12.5l4.5 4.5L19 7.5" stroke-width="2.8"/>',
    "close": '<path d="M6.5 6.5l11 11M17.5 6.5l-11 11" stroke-width="2.6"/>',
    "back": '<path d="M20 12H5M11 5.5L4.5 12l6.5 6.5" stroke-width="2.4"/>',
    "chevron": '<path d="M9 5.5l6.5 6.5L9 18.5" stroke-width="2.4"/>',
    "swap": '<path d="M4 8h15M15 4l4 4-4 4M20 16H5M9 12l-4 4 4 4"/>',
    "tag": '<path d="M3 12.5V4h8.5L21 13.5 13.5 21z"/><circle cx="7.5" cy="8.5" r="1.4"/>',
    "sound": '<path %s d="M4 9h3.5L13 4.5v15L7.5 15H4z"/><path d="M16.2 9c1.4 1.6 1.4 4.4 0 6M18.8 6.3c2.9 3 2.9 8.4 0 11.4"/>' % F,
    "help": '<circle cx="12" cy="12" r="9"/><path d="M9.4 9.4a2.6 2.6 0 015.2.2c0 2-2.6 2.1-2.6 4.1M12 17.2v.3"/>',
    "save": '<path d="M5 3.5h11l3.5 3.5v13.5H5z"/><path d="M8 3.5v5h7.5v-5M8 20.5v-6.5h8.5v6.5"/>',
    "folder": '<path d="M3 7V5h6l2 2.5h10V19H3z"/>',
    "download": '<path d="M12 4v11M7 10.5l5 5 5-5M5 20h14"/>',
    "upload": '<path d="M12 20V9M7 13.5l5-5 5 5M5 4h14"/>',
    "pin": '<path d="M12 21.5s-6.5-6-6.5-11.5a6.5 6.5 0 0113 0c0 5.5-6.5 11.5-6.5 11.5z"/><circle cx="12" cy="10" r="2.3"/>',
    "bulb": '<path d="M9.2 17.5h5.6M10.2 21h3.6M8.6 14.5C7.2 13.3 6 11.6 6 9.5a6 6 0 0112 0c0 2.1-1.2 3.8-2.6 5l-.6 3H9.2z"/>',
    "bottle": '<path d="M9.5 3h5M9.8 5.5h4.4M10.3 5.5v2.4C8.6 8.7 7.5 10 7.5 12v8.5h9V12c0-2-1.1-3.3-2.8-4.1V5.5M7.5 13.5h9"/>',
    "palette": '<path d="M12 3a9 9 0 100 18c1.2 0 1.9-.8 1.9-1.8 0-1.3-1-1.6-1-2.7 0-.9.7-1.6 1.7-1.6H17a4 4 0 004-4.1C21 6.6 17 3 12 3z"/><g %s><circle cx="7.5" cy="11" r="1.4"/><circle cx="9.8" cy="7.2" r="1.4"/><circle cx="14.5" cy="7.2" r="1.4"/></g>' % F,
    "pattern": '<circle cx="12" cy="12" r="8.5"/><path %s d="M12 3.5a8.5 8.5 0 010 17z"/>' % F,
    "family": '<circle cx="12" cy="5" r="2.5"/><circle cx="5.5" cy="19" r="2.5"/><circle cx="18.5" cy="19" r="2.5"/><path d="M12 7.5v4M5.5 16.5v-5h13v5"/>',
    "dna": '<path d="M7 3c0 5 10 7 10 12 0 2.8-1.5 4.8-3 6M17 3c0 5-10 7-10 12 0 2.8 1.5 4.8 3 6M8.6 7.3h6.8M8.6 16.7h6.8"/>',
    "flask": '<path d="M9 3h6M10 3v6.2L4.6 18.8A1.5 1.5 0 005.9 21h12.2a1.5 1.5 0 001.3-2.2L14 9.2V3M7 15h10"/>',
    "chart": '<path d="M4 20.5h16M7 16.5v-4M12 16.5V8M17 16.5v-7"/>',
    "gift": '<rect x="4" y="10" width="16" height="11" rx="1.5"/><path d="M3 7h18v3H3zM12 7v14M12 7C11 4 7.5 3.4 7.5 5.3S11 7 12 7c1 0 4.5.2 4.5-1.7S13 4 12 7z"/>',
    "moon": '<path d="M20 14.5A8 8 0 019.5 4a8 8 0 1010.5 10.5z"/>',
    "skip": '<path %s d="M3.5 5.5l8 6.5-8 6.5zM12.5 5.5l8 6.5-8 6.5z"/>' % F,
    "warn": '<path d="M12 3.5l9.5 16.5h-19z"/><path d="M12 10v4.5M12 17.3v.3"/>',
    "info": '<circle cx="12" cy="12" r="9"/><path d="M12 11v6M12 7.6v.3"/>',
    "star": '<path d="M12 3.5l2.6 5.4 5.9.8-4.3 4.1 1 5.9L12 17l-5.2 2.7 1-5.9-4.3-4.1 5.9-.8z"/>',
    "body": '<circle cx="12" cy="7" r="3"/><path d="M5.5 21c0-5 2.9-9 6.5-9s6.5 4 6.5 9z"/>',
    "hair": '<path d="M4 8c2.7-2 5.3 2 8 0s5.3 2 8 0M4 13c2.7-2 5.3 2 8 0s5.3 2 8 0M4 18c2.7-2 5.3 2 8 0s5.3 2 8 0"/>',
    "sex": '<circle cx="10" cy="14" r="5.5"/><path d="M14 10l6-6M15 4h5v5"/>',
    "plus": '<path d="M12 5v14M5 12h14" stroke-width="2.6"/>',
    "refresh": '<path d="M20 12a8 8 0 11-2.4-5.7M20 4v4.5h-4.5"/>',
    "leaf": '<path d="M5 19.5C5 10.5 10 5 20 4c-1 10-6.5 15.5-15 15.5zM5 19.5l8.5-8.5"/>',
    "music": '<path d="M9 18V5.5l11-2V16"/><circle cx="6.5" cy="18" r="2.5"/><circle cx="17.5" cy="16" r="2.5"/>',
    "file": '<path d="M6 3h8.5L19 7.5V21H6zM14 3v5h5"/>',
    "filter": '<path d="M4 5h16l-6 7.5v6l-4 2v-8z"/>',
    "play": '<path %s d="M7 4.5l12 7.5-12 7.5z"/>' % F,
    "sparkle": '<path %s d="M12 2l2.2 7.8L22 12l-7.8 2.2L12 22l-2.2-7.8L2 12l7.8-2.2z"/>' % F,
    "people": '<circle cx="9" cy="8" r="3.2"/><path d="M3 20c0-3.6 2.7-6 6-6s6 2.4 6 6"/><circle cx="17" cy="9" r="2.6"/><path d="M15.5 14.2c3 .2 5.5 2.3 5.5 5.8"/>',
    "lightning": '<path d="M13 2.5L5 13.5h6l-1 8 8-11h-6z"/>',
}
# 고유색 아이콘
COLOR = {
    "coin": '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10" fill="#f6c445" stroke="#d6962a" stroke-width="1.6"/><circle cx="12" cy="12" r="7.2" fill="none" stroke="#e8ae35" stroke-width="1"/><g fill="#c9861d"><circle cx="8.8" cy="10.6" r="1.1"/><circle cx="10.9" cy="8.6" r="1.1"/><circle cx="13.1" cy="8.6" r="1.1"/><circle cx="15.2" cy="10.6" r="1.1"/><path d="M12 11.4c1.6 0 3 1.7 3 3 0 1.1-.9 1.5-1.7 1.5-.6 0-.9-.3-1.3-.3s-.7.3-1.3.3c-.8 0-1.7-.4-1.7-1.5 0-1.3 1.4-3 3-3z"/></g></svg>',
    "sparkle_gold": '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24"><path fill="#f6c445" d="M12 2l2.2 7.8L22 12l-7.8 2.2L12 22l-2.2-7.8L2 12l7.8-2.2z"/></svg>',
    "check_badge": '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24"><circle cx="12" cy="12" r="10.5" fill="#5f9e6f" stroke="#fff" stroke-width="2"/><path d="M7 12.4l3.3 3.3L17 9" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/></svg>',
}


def scallop(r_out, r_in, n, cx=12, cy=12):
    """핑킹 가위처럼 가장자리가 물결진 원 (도장 모양)"""
    import math
    pts = []
    for i in range(n * 2):
        a = math.pi * 2 * i / (n * 2) - math.pi / 2
        r = r_out if i % 2 == 0 else r_in
        pts.append("%.2f,%.2f" % (cx + math.cos(a) * r, cy + math.sin(a) * r))
    return " ".join(pts)


# 이펙트용 (컨셉 시트 04·09·10의 목적지 핀·하트·느낌표 선)
COLOR["pin_paw"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24">'
                    '<path d="M12 23s-7.5-7-7.5-13a7.5 7.5 0 0115 0c0 6-7.5 13-7.5 13z" fill="#5f9e6f" stroke="#fff" stroke-width="1.3"/>'
                    '<circle cx="12" cy="10" r="5.2" fill="#fff"/>'
                    '<g fill="#5f9e6f"><circle cx="9.6" cy="9.2" r=".95"/><circle cx="11.1" cy="7.7" r=".95"/><circle cx="12.9" cy="7.7" r=".95"/><circle cx="14.4" cy="9.2" r=".95"/>'
                    '<path d="M12 9.8c1.4 0 2.5 1.4 2.5 2.5 0 .9-.7 1.2-1.4 1.2-.5 0-.7-.3-1.1-.3s-.6.3-1.1.3c-.7 0-1.4-.3-1.4-1.2 0-1.1 1.1-2.5 2.5-2.5z"/></g></svg>')
# 이펙트 스티커 규칙: 흰 테두리 + 금색(또는 분홍·초록) 면. 모든 이펙트가 이 모양을 씀
COLOR["attention"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" fill="none" stroke-linecap="round">'
                      '<path d="M12 3.5v6M5.5 6.5l3 4.5M18.5 6.5l-3 4.5" stroke="#fff" stroke-width="4.4"/>'
                      '<path d="M12 3.5v6M5.5 6.5l3 4.5M18.5 6.5l-3 4.5" stroke="#f2bf3d" stroke-width="2.4"/></svg>')
COLOR["star_sticker"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24">'
                         '<path d="M12 2.2l2.4 7.4 7.4 2.4-7.4 2.4L12 21.8l-2.4-7.4L2.2 12l7.4-2.4z" fill="#f6c445" stroke="#fff" stroke-width="1.8" stroke-linejoin="round"/></svg>')
COLOR["dot_sticker"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24">'
                        '<circle cx="12" cy="12" r="8" fill="#f6c445" stroke="#fff" stroke-width="3"/></svg>')
COLOR["heart_pink"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24">'
                       '<path d="M12 20.5S3 15.2 3 9.3C3 6.6 5 4.5 7.6 4.5c1.8 0 3.3 1 4.4 2.6 1.1-1.6 2.6-2.6 4.4-2.6C19 4.5 21 6.6 21 9.3c0 5.9-9 11.2-9 11.2z" fill="#f0708f" stroke="#fff" stroke-width="1.6"/>'
                       '<path d="M7 8.3c.5-1 1.3-1.5 2.2-1.5" stroke="#fff" stroke-width="1.3" stroke-linecap="round" fill="none" opacity=".8"/></svg>')

# 도장: 초록 물결 원 + 흰 체크 / 흰 테두리 도장(결과 화면)
COLOR["stamp"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24">'
                  '<polygon points="%s" fill="#5f9e6f" stroke="#fff" stroke-width="1.4" stroke-linejoin="round"/>'
                  '<circle cx="12" cy="12" r="7.6" fill="none" stroke="#fff" stroke-width="0.9" stroke-dasharray="1.6 1.2"/>'
                  '<path d="M8 12.3l2.7 2.7L16.2 9.4" fill="none" stroke="#fff" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/></svg>') % scallop(11.4, 10.0, 16)
COLOR["stamp_white"] = ('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 24 24">'
                        '<polygon points="%s" fill="none" stroke="#fff" stroke-width="1.3" stroke-linejoin="round"/>'
                        '<circle cx="12" cy="12" r="8.2" fill="none" stroke="#fff" stroke-width="1.1"/>'
                        '<path d="M8 12.3l2.7 2.7L16.2 9.4" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>') % scallop(11.4, 10.0, 16)

os.makedirs(OUT, exist_ok=True)
for k, v in I.items():
    open(os.path.join(OUT, k + ".svg"), "w").write(S % v)
for k, v in COLOR.items():
    open(os.path.join(OUT, k + ".svg"), "w").write(v)
print(len(I) + len(COLOR), "icons")
