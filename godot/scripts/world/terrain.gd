class_name Terrain
extends RefCounted
## 웹 terrain.js: 계단식 지형. 배치 파일의 terrain.lines(가로 경계선)마다 위쪽(-z)과 아래쪽(+z) 높이가 다름.
## 경계는 돌 축대 아래에서 절벽처럼 짧게, 계단(stairs) 자리에서는 걸을 수 있는 비탈로 이어짐.

const CLIFF := 0.28   # 절벽 반폭
const RAMP := 1.05    # 계단 비탈 반폭
const EDGE := 0.35    # 계단 옆 이어짐 폭

var lines: Array = []
var enabled := false


static func make(terrain) -> Terrain:
	var t := Terrain.new()
	if terrain is Dictionary:
		for L in terrain.get("lines", []):
			var line: Dictionary = L.duplicate(true)
			if line.has("pts") and not line["pts"].is_empty():
				var P: Array = line["pts"].duplicate()
				P.sort_custom(func(a, b): return a[0] < b[0])
				line["pts"] = P
				var sum := 0.0
				for q in P:
					sum += q[1]
				line["zMid"] = sum / P.size()
			else:
				line["zMid"] = line["z"]
			t.lines.append(line)
	t.lines.sort_custom(func(a, b): return a["zMid"] < b["zMid"])
	t.enabled = not t.lines.is_empty()
	return t


## pts가 있으면 꺾인 경계선 [[x,z],...] (x 오름차순). 없으면 z 한 줄
static func _z_at(L: Dictionary, x: float) -> float:
	if not L.has("pts"):
		return L["z"]
	var P: Array = L["pts"]
	if x <= P[0][0]:
		return P[0][1]
	for i in range(1, P.size()):
		if x <= P[i][0]:
			var t: float = (x - P[i - 1][0]) / (P[i][0] - P[i - 1][0])
			return P[i - 1][1] + (P[i][1] - P[i - 1][1]) * t
	return P[P.size() - 1][1]


static func _smooth(t: float) -> float:
	return t * t * (3 - 2 * t)


func height(x: float, z: float) -> float:
	if not enabled:
		return 0.0
	var h: float = lines[0]["above"]
	for L in lines:
		var d := z - _z_at(L, x)
		var ramp: float = L.get("ramp", RAMP)
		var t_cliff := clampf((d + CLIFF) / (2 * CLIFF), 0, 1)
		var t_stair := t_cliff
		var w := 0.0
		for s in L.get("stairs", []):
			var inside := clampf((s["w"] / 2.0 + EDGE - absf(x - s["x"])) / EDGE, 0, 1)
			if inside > w:
				w = inside
				t_stair = clampf((d + ramp) / (2 * ramp), 0, 1)
		var t := t_cliff + (t_stair - t_cliff) * w
		h += (L["below"] - L["above"]) * _smooth(t)
	return h


## 최적화: 격자 꼭짓점 높이를 한 번에 (height()와 같은 식). 경계선 위치·계단 가중치는 x마다 한 번만 계산
## 결과는 행(z) 우선: out[iz * (nx + 1) + ix] = height(x0 + ix*step, z0 + iz*step)
func height_grid(x0: float, z0: float, step: float, nx: int, nz: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize((nx + 1) * (nz + 1))
	if not enabled:
		return out
	var cols := []   # 경계선마다 [zl, w, ramp, delta] 배열(x별)
	for L in lines:
		var zl := PackedFloat32Array()
		var ws := PackedFloat32Array()
		var ramp: float = L.get("ramp", RAMP)
		for ix in nx + 1:
			var x := x0 + ix * step
			zl.append(_z_at(L, x))
			var w := 0.0
			for s in L.get("stairs", []):
				w = maxf(w, clampf((s["w"] / 2.0 + EDGE - absf(x - s["x"])) / EDGE, 0, 1))
			ws.append(w)
		cols.append([zl, ws, ramp, L["below"] - L["above"]])
	var top: float = lines[0]["above"]
	for iz in nz + 1:
		var z := z0 + iz * step
		var row := iz * (nx + 1)
		for ix in nx + 1:
			var h := top
			for c in cols:
				var d: float = z - c[0][ix]
				var t_cliff := clampf((d + CLIFF) / (2 * CLIFF), 0, 1)
				var w: float = c[1][ix]
				var t := t_cliff
				if w > 0:
					t = t_cliff + (clampf((d + c[2]) / (2 * c[2]), 0, 1) - t_cliff) * w
				h += c[3] * _smooth(t)
			out[row + ix] = h
	return out
