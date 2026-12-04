class_name Navigation
extends RefCounted
## 웹 navigation.js: 건물·울타리를 피하는 격자 A* + 연속 선분 검사.
## 점은 Vector2(x, z), 장애물은 [x0, x1, z0, z1], bounds는 {minX,maxX,minZ,maxZ}.


static func segment_clear(a: Vector2, b: Vector2, obstacles: Array, radius := 0.42) -> bool:
	var lo_x := minf(a.x, b.x)
	var hi_x := maxf(a.x, b.x)
	var lo_z := minf(a.y, b.y)
	var hi_z := maxf(a.y, b.y)
	for o in obstacles:
		# 최적화: 선분의 바운딩 박스가 (반지름만큼 넓힌) 장애물과 떨어져 있으면 아래 검사도 '통과'라서 바로 넘어감
		if hi_x < o[0] - radius or lo_x > o[1] + radius or hi_z < o[2] - radius or lo_z > o[3] + radius:
			continue
		if o.size() > 7 and o[7] == "ellipse":
			var local: Array = o[6]
			var center := Vector2((local[0]+local[1])*.5,(local[2]+local[3])*.5)
			var radii := Vector2((local[1]-local[0])*.5+radius,(local[3]-local[2])*.5+radius)
			var aa: Vector2 = ((a-o[4]).rotated(o[5])-center)/radii
			var bb: Vector2 = ((b-o[4]).rotated(o[5])-center)/radii
			var delta := bb-aa
			var nearest := aa+delta*clampf(-aa.dot(delta)/maxf(delta.length_squared(),1e-12),0,1)
			if nearest.length_squared() <= 1: return false
			continue
		if o.size() > 6:
			# Rotate into the building's own footprint; its empty AABB corners are walkable.
			if not segment_clear((a-o[4]).rotated(o[5]),(b-o[4]).rotated(o[5]),[o[6]],radius):
				return false
			continue
		var low := 0.0
		var high := 1.0
		var separated := false
		for axis in 2:
			var origin: float = a.x if axis == 0 else a.y
			var delta: float = (b.x - a.x) if axis == 0 else (b.y - a.y)
			var mn: float = (o[0] if axis == 0 else o[2]) - radius
			var mx: float = (o[1] if axis == 0 else o[3]) + radius
			if absf(delta) < 1e-9:
				if origin < mn or origin > mx:
					separated = true
					break
			else:
				var u := (mn - origin) / delta
				var v := (mx - origin) / delta
				if u > v:
					var tmp := u
					u = v
					v = tmp
				low = maxf(low, u)
				high = minf(high, v)
				if low > high:
					separated = true
					break
		if not separated and high >= 0 and low <= 1:
			return false
	return true


static func _within(p: Vector2, bounds: Dictionary) -> bool:
	return p.x >= bounds["minX"] and p.x <= bounds["maxX"] and p.y >= bounds["minZ"] and p.y <= bounds["maxZ"]


const CELL := 3.0   # 장애물 격자 칸 (짧은 선분 검사에서 가까운 장애물만 보기 위한 색인. 결과는 전체 검사와 같음)


## 장애물 격자 색인: 칸 → 그 칸(반지름 포함)에 걸치는 장애물 목록
static func _index(obstacles: Array, radius: float) -> Dictionary:
	var buckets := {}
	for o in obstacles:
		for cx in range(floori((o[0] - radius) / CELL), floori((o[1] + radius) / CELL) + 1):
			for cz in range(floori((o[2] - radius) / CELL), floori((o[3] + radius) / CELL) + 1):
				var k := Vector2i(cx, cz)
				if not buckets.has(k):
					buckets[k] = []
				buckets[k].append(o)
	return buckets


## 선분 a-b가 지나는 칸들의 장애물 (겹쳐 들어가도 검사 결과는 같음)
static func _near(buckets: Dictionary, a: Vector2, b: Vector2) -> Array:
	var x0 := floori(minf(a.x, b.x) / CELL)
	var x1 := floori(maxf(a.x, b.x) / CELL)
	var z0 := floori(minf(a.y, b.y) / CELL)
	var z1 := floori(maxf(a.y, b.y) / CELL)
	if x0 == x1 and z0 == z1:
		return buckets.get(Vector2i(x0, z0), [])
	var out := []
	for cx in range(x0, x1 + 1):
		for cz in range(z0, z1 + 1):
			out.append_array(buckets.get(Vector2i(cx, cz), []))
	return out


## 열린 목록(힙): f가 가장 작은 것, 같으면 먼저 넣은 것 (웹의 배열 앞에서부터 찾기와 같은 순서)
class OpenHeap:
	var f := PackedFloat64Array()
	var seq := PackedInt32Array()
	var node := PackedInt32Array()
	var g := PackedFloat64Array()

	func _less(i: int, j: int) -> bool:
		return f[i] < f[j] or (f[i] == f[j] and seq[i] < seq[j])

	func _swap(i: int, j: int) -> void:
		var a := f[i]; f[i] = f[j]; f[j] = a
		var b := seq[i]; seq[i] = seq[j]; seq[j] = b
		var c := node[i]; node[i] = node[j]; node[j] = c
		var d := g[i]; g[i] = g[j]; g[j] = d

	func push(ff: float, s: int, n: int, gg: float) -> void:
		f.append(ff); seq.append(s); node.append(n); g.append(gg)
		var i := f.size() - 1
		while i > 0:
			var parent := (i - 1) / 2
			if not _less(i, parent):
				break
			_swap(i, parent)
			i = parent

	## 맨 위를 0번 자리에서 꺼내기 전에 읽고, pop()으로 지움
	func pop() -> void:
		var last := f.size() - 1
		_swap(0, last)
		f.resize(last); seq.resize(last); node.resize(last); g.resize(last)
		var i := 0
		while true:
			var l := i * 2 + 1
			var r := l + 1
			var m := i
			if l < last and _less(l, m):
				m = l
			if r < last and _less(r, m):
				m = r
			if m == i:
				break
			_swap(i, m)
			i = m


const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]


## p가 장애물(반지름 포함) 안이면 가장 가까운 빈 곳을 찾음 (없으면 null)
## 예: 도서관 앞 장소 자리는 건물 충돌 상자 여유 안에 들어가 있어서, 거기서 출발하면 길을 못 찾았음
static func free_point(p: Vector2, obstacles: Array, bounds: Dictionary):
	if segment_clear(p, p, obstacles):
		return p
	var r := 0.3
	while r <= 3.0:
		var best = null
		for i in 24:
			var a := TAU * i / 24.0
			var q := p + Vector2(cos(a), sin(a)) * r
			if _within(q, bounds) and segment_clear(q, q, obstacles):
				best = q
				break
		if best != null:
			return best
		r += 0.3
	return null


static func find_path(start: Vector2, end: Vector2, obstacles: Array, bounds: Dictionary, step := 0.75) -> Array:
	if not _within(start, bounds) or not _within(end, bounds) or not segment_clear(start, start, obstacles) or not segment_clear(end, end, obstacles):
		return []
	if segment_clear(start, end, obstacles):
		return [end]
	var buckets := _index(obstacles, 0.42)
	var min_x: float = bounds["minX"]
	var min_z: float = bounds["minZ"]
	# 격자 노드 번호 = z * W + x (경계 안의 점만 씀)
	var W := floori((bounds["maxX"] - min_x) / step) + 2
	var H := floori((bounds["maxZ"] - min_z) / step) + 2
	var near_node := func(p: Vector2) -> Vector3i:   # (x, z, 찾음=1)
		var x := int(round((p.x - min_x) / step))
		var z := int(round((p.y - min_z) / step))
		var best := Vector3i(0, 0, 0)
		var best_d := INF
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var q := Vector2(min_x + (x + dx) * step, min_z + (z + dz) * step)
				if _within(q, bounds) and segment_clear(p, q, _near(buckets, p, q)):
					var d := p.distance_to(q)
					if d < best_d:
						best_d = d
						best = Vector3i(x + dx, z + dz, 1)
		return best
	var first: Vector3i = near_node.call(start)
	var last: Vector3i = near_node.call(end)
	if first.z == 0 or last.z == 0:
		return []
	var last_p := Vector2(min_x + last.x * step, min_z + last.y * step)
	var target := last.y * W + last.x
	var scores := PackedFloat64Array()
	scores.resize(W * H)
	scores.fill(INF)
	var closed := PackedByteArray()
	closed.resize(W * H)
	var parents := PackedInt32Array()
	parents.resize(W * H)
	parents.fill(-1)
	var first_id := first.y * W + first.x
	scores[first_id] = 0.0
	var open := OpenHeap.new()
	open.push(0.0, 0, first_id, 0.0)
	var seq := 0
	var found := -1
	var diag := Vector2(1, 1).length() * step
	while not open.f.is_empty():
		var id: int = open.node[0]
		var cg: float = open.g[0]
		open.pop()
		if closed[id]:
			continue
		if id == target:
			found = id
			break
		closed[id] = 1
		var cx := id % W
		var cz := id / W
		var cp := Vector2(min_x + cx * step, min_z + cz * step)
		for d: Vector2i in DIRS:
			var x := cx + d.x
			var z := cz + d.y
			var p := Vector2(min_x + x * step, min_z + z * step)
			if not _within(p, bounds):
				continue
			var key := z * W + x
			var g: float = cg + (step if d.x == 0 or d.y == 0 else diag)
			if closed[key] or g >= scores[key] or not segment_clear(cp, p, _near(buckets, cp, p)):
				continue
			scores[key] = g
			parents[key] = id
			seq += 1
			open.push(g + p.distance_to(last_p), seq, key, g)
	if found < 0:
		return []
	var route := [end]
	var node := found
	while node >= 0:
		route.push_front(Vector2(min_x + (node % W) * step, min_z + (node / W) * step))
		node = parents[node]
	var compact := []
	var anchor := start
	var index := 0
	while index < route.size():
		var far := index
		while far + 1 < route.size() and segment_clear(anchor, route[far + 1], obstacles):
			far += 1
		compact.append(route[far])
		anchor = route[far]
		index = far + 1
	return compact
