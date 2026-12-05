# 할머니 다과상 소품: 찻잔(받침 포함), 초코칩 쿠키 접시 → assets/models/props/*.glb
# 그리고 테이블 세트(grandma_tea_set)에 찻잔 2개 + 쿠키 접시를 올린 새 버전을 내보냄
# 실행: blender -b --python tools/make_tea_snacks.py
#   (선택) -- --preview out.png  : 다과상 미리보기 렌더도 저장
# 단위: Blender 1m (게임에서는 분류 배율이 곱해짐. 테이블 세트는 building = 2.4배)
import bpy, bmesh, math, random, os, sys, mathutils
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
PROPS = os.path.join(HERE, '..', 'assets', 'models', 'props')
TABLE_SRC = os.path.join(PROPS, 'grandma_tea_set_261203.glb')
TABLE_OUT = os.path.join(PROPS, 'grandma_tea_set_261206.glb')
args = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
PREVIEW = args[args.index('--preview') + 1] if '--preview' in args else None

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# ---------- 재질 (sRGB 헥스 → 선형) ----------
def lin(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1]

MATS = {}
def mat(name, hexcol, rough=0.6):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value = lin(hexcol); b.inputs['Roughness'].default_value = rough
    MATS[name] = m; return m

CREAM = mat('tea_cream', '#F4E4C6', 0.4)
CARAMEL = mat('tea_caramel', '#C98A4C', 0.5)
TEA = mat('tea_milk', '#D6A784', 0.25)   # 밀크티: 테이블(진갈색)·찻잔(크림)과 구분되는 분홍빛 베이지
PETAL = mat('tea_flower_red', '#DA625A')
POLLEN = mat('tea_flower_yellow', '#F3D98C')
LEAF = mat('tea_leaf_green', '#8DBA77')
DOUGH = mat('cookie_dough', '#E0A257', 0.8)
CHOC = mat('cookie_choco', '#4A2717', 0.5)

# ---------- 도우미 ----------
def new_obj(name, bm, mats):
    me = bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for m in mats: me.materials.append(m)
    ob = bpy.data.objects.new(name, me); scene.collection.objects.link(ob)
    return ob

def lathe(name, profile, mats, seg=48, scallop=(0, 0), radial=None):
    """profile: [(r, z, mat_index, scallop_weight)]. 면 재질 = 아래쪽 점의 재질.
    scallop=(물결 개수, 진폭): 반지름 *= 1 + 진폭*가중치*cos(k θ). radial(θ)->배율: 추가 변형(쿠키 울퉁불퉁)"""
    k, amp = scallop
    bm = bmesh.new(); rings = []
    for (r, z, mi, w) in profile:
        if r == 0:
            rings.append(bm.verts.new((0, 0, z))); continue
        ring = []
        for i in range(seg):
            t = 2 * math.pi * i / seg
            rr = r * (1 + amp * w * math.cos(k * t)) * (radial(t) if radial else 1)
            ring.append(bm.verts.new((rr * math.cos(t), rr * math.sin(t), z)))
        rings.append(ring)
    for j in range(len(profile) - 1):
        a, b, mi = rings[j], rings[j + 1], profile[j][2]
        for i in range(seg):
            n = (i + 1) % seg
            if isinstance(a, list) and isinstance(b, list): vs = (a[i], a[n], b[n], b[i])
            elif isinstance(a, list): vs = (a[i], a[n], b)
            else: vs = (a, b[n], b[i])
            f = bm.faces.new(vs); f.material_index = mi
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return new_obj(name, bm, mats)

def smooth(ob, angle=35):
    for o in bpy.context.selected_objects: o.select_set(False)
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(angle))
    ob.select_set(False)

def blob(name, m, size, loc, rot=(0, 0, 0), subdiv=2):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1)
    bmesh.ops.scale(bm, vec=size, verts=bm.verts)
    bmesh.ops.rotate(bm, cent=(0, 0, 0), matrix=mathutils.Euler(rot).to_matrix(), verts=bm.verts)
    bmesh.ops.translate(bm, vec=loc, verts=bm.verts)
    ob = new_obj(name, bm, [m]); smooth(ob, 80); return ob

def join(name, obs):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active; ob.name = ob.data.name = name
    ob.select_set(False); return ob

# ---------- 받침 접시 / 쿠키 접시 (물결 테두리 + 카라멜색 테두리) ----------
def plate(name, R, depth):
    s = R / 0.055
    P = [  # (r, z, 재질 0=크림 1=카라멜, 물결 가중치)
        (0.0, 0.002 * s, 0, 0), (0.026 * s, 0.002 * s, 1, 0), (0.028 * s, 0.0, 1, 0), (0.031 * s, 0.0, 1, 0),
        (0.033 * s, 0.003 * s, 0, 0.2), (0.050 * s, depth, 1, 0.8),
        (0.0545 * s, depth + 0.0030, 1, 1), (0.0558 * s, depth + 0.0050, 1, 1), (0.0545 * s, depth + 0.0068, 1, 1),
        (0.0512 * s, depth + 0.0060, 0, 0.9), (0.033 * s, 0.0068 * s * 0.8 + 0.0012, 0, 0.2), (0.0, 0.0065 * min(s, 1.15), 0, 0),
    ]
    ob = lathe(name, P, [CREAM, CARAMEL], seg=45, scallop=(9, 0.035))
    smooth(ob, 40); return ob

# ---------- 찻잔 + 받침 ----------
def teacup():
    saucer = plate('saucer', 0.047, 0.0075)
    z0 = 0.0058
    P = [
        (0.0, z0, 1, 0), (0.0155, z0, 1, 0), (0.0175, z0 + 0.0015, 1, 0), (0.0182, z0 + 0.0055, 1, 0),   # 굽(카라멜)
        (0.0172, z0 + 0.0072, 0, 0), (0.0215, z0 + 0.0115, 0, 0), (0.0272, z0 + 0.0230, 0, 0.1),
        (0.0306, z0 + 0.0350, 0, 0.5), (0.0322, z0 + 0.0425, 1, 1),                                       # 입구 테두리(카라멜)
        (0.0330, z0 + 0.0455, 1, 1), (0.0313, z0 + 0.0470, 1, 1), (0.0294, z0 + 0.0445, 0, 1),
        (0.0280, z0 + 0.0365, 2, 0.6), (0.0, z0 + 0.0365, 2, 0),                                          # 찻물
    ]
    cup = lathe('cup', P, [CREAM, CARAMEL, TEA], seg=40, scallop=(10, 0.03))
    smooth(cup, 40)
    # 손잡이: 베지어 곡선 튜브 (+X 쪽)
    cu = bpy.data.curves.new('handle', 'CURVE'); cu.dimensions = '3D'
    cu.bevel_depth = 0.0036; cu.bevel_resolution = 1; cu.resolution_u = 6; cu.use_fill_caps = True
    sp = cu.splines.new('BEZIER'); sp.bezier_points.add(1)
    p0, p1 = sp.bezier_points
    p0.co = (0.0285, 0, z0 + 0.0345); p0.handle_left = (0.02, 0, z0 + 0.034); p0.handle_right = (0.056, 0, z0 + 0.044)
    p1.co = (0.0225, 0, z0 + 0.0135); p1.handle_left = (0.052, 0, z0 + 0.000); p1.handle_right = (0.015, 0, z0 + 0.015)
    h = bpy.data.objects.new('handle', cu); scene.collection.objects.link(h); cu.materials.append(CREAM)   # 손잡이는 몸통색: 갈색 테이블과 겹치지 않게
    bpy.context.view_layer.objects.active = h; h.select_set(True); bpy.ops.object.convert(target='MESH'); h.select_set(False)
    smooth(h, 60)
    # 꽃 장식: 컵 정면(-Y), 컵 벽 기울기에 맞춰 붙임
    parts = []
    fr, fz = 0.0294, z0 + 0.0240
    tilt = math.atan2(0.0306 - 0.0272, 0.0350 - 0.0230)   # 벽이 바깥으로 기운 각도
    M = Matrix.Translation((0, -fr, fz)) @ Matrix.Rotation(tilt, 4, 'X')
    def put(name, m, size, lx, lz, rot_y=0.0):
        ob = blob(name, m, size, (0, 0, 0), (0, rot_y, 0), subdiv=1)
        ob.matrix_world = M @ Matrix.Translation((lx, 0, lz)) @ Matrix.Rotation(rot_y, 4, 'Y')
        ob.data.transform(ob.matrix_world); ob.matrix_world = Matrix.Identity(4)
        parts.append(ob)
    for i in range(5):
        a = math.pi / 2 + 2 * math.pi * i / 5
        put(f'petal{i}', PETAL, (0.0062, 0.0014, 0.0050), 0.0072 * math.cos(a), 0.0072 * math.sin(a), -a + math.pi / 2)
    put('pollen', POLLEN, (0.0036, 0.0018, 0.0036), 0, 0)
    put('leaf', LEAF, (0.0068, 0.0012, 0.0032), 0.0125, 0.0088, -0.6)
    return join('teacup_saucer', [saucer, cup, h] + parts)

# ---------- 초코칩 쿠키 ----------
def cookie(name, R=0.0232, T=0.0085, seed=0):
    rnd = random.Random(seed)
    ph = [rnd.uniform(0, 6.28) for _ in range(3)]
    bumpy = lambda t: 1 + 0.035 * math.sin(3 * t + ph[0]) + 0.025 * math.sin(5 * t + ph[1]) + 0.015 * math.sin(9 * t + ph[2])
    P = [  # 전체 반죽색 한 가지 (테두리만 진하게 하지 않음)
        (0.0, 0.0, 0, 0), (0.84 * R, 0.0, 0, 0), (0.97 * R, 0.0015, 0, 0), (R, 0.0040, 0, 0),
        (0.97 * R, 0.0068, 0, 0), (0.88 * R, T * 0.98, 0, 0), (0.55 * R, T * 1.06, 0, 0), (0.0, T * 1.08, 0, 0),
    ]
    ob = lathe(name, P, [DOUGH], seg=28, radial=bumpy)
    smooth(ob, 50)
    chips = []
    pts = []
    while len(pts) < 4:   # 윗면 초코칩: 적게, 서로 떨어지게
        r, a = R * 0.75 * math.sqrt(rnd.random()), rnd.uniform(0, 6.28)
        p = (r * math.cos(a), r * math.sin(a))
        if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 > (0.012) ** 2 for q in pts): pts.append(p)
    for i, (x, y) in enumerate(pts):
        s = rnd.uniform(0.0033, 0.0046)
        chips.append(blob(f'{name}_chip{i}', CHOC, (s, s * rnd.uniform(0.8, 1.0), s * 0.75), (x, y, T * 1.02),
                          (rnd.uniform(-.3, .3), rnd.uniform(-.3, .3), rnd.uniform(0, 3)), subdiv=1))
    for i in range(1):    # 옆면에 박힌 칩
        a = rnd.uniform(0, 6.28) + i * 2.1; s = rnd.uniform(0.0030, 0.0038)
        chips.append(blob(f'{name}_side{i}', CHOC, (s, s, s * 0.8), (R * bumpy(a) * 0.97 * math.cos(a), R * bumpy(a) * 0.97 * math.sin(a), 0.0045),
                          (0, 0, a), subdiv=1))
    return join(name, [ob] + chips)

def cookie_plate():
    pl = plate('plate', 0.062, 0.0085)
    top = 0.0065 * min(0.062 / 0.055, 1.15)   # 접시 안쪽 바닥 높이
    cs = []
    for i in range(3):
        a = math.radians(90 + 120 * i)
        c = cookie(f'cookie{i}', seed=i + 1)
        c.rotation_euler = (0, 0, random.uniform(0, 6.28)); c.location = (0.0265 * math.cos(a), 0.0265 * math.sin(a), top)
        cs.append(c)
    c = cookie('cookie3', seed=9)                   # 위에 하나 얹음
    c.rotation_euler = (math.radians(5), math.radians(-3), 1.0); c.location = (0.002, -0.001, top + 0.0088)
    cs.append(c)
    for o in cs:
        bpy.context.view_layer.update(); o.data.transform(o.matrix_world); o.matrix_world = Matrix.Identity(4)
    return join('chocochip_cookie_plate', [pl] + cs)

# ---------- 만들고 내보내기 ----------
def export(objs, path):
    for o in bpy.context.selected_objects: o.select_set(False)
    for o in objs: o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True,
                              export_yup=True, export_texcoords=True, export_normals=True)
    print('EXPORTED', os.path.abspath(path), os.path.getsize(path))

cup = teacup()
plt = cookie_plate()
export([cup], os.path.join(PROPS, 'teacup_saucer.glb'))
export([plt], os.path.join(PROPS, 'chocochip_cookie_plate.glb'))

# 테이블 세트에 올리기. 할머니 의자 = +Y, 손님 의자 = -Y (glTF로 나가면 +Y → -Z, 게임에서 할머니 쪽)
before = set(scene.objects)
bpy.ops.import_scene.gltf(filepath=TABLE_SRC)
table_objs = [o for o in scene.objects if o not in before]
table = next(o for o in table_objs if o.name.startswith('grandma_tea_set'))
ws = [table.matrix_world @ v.co for v in table.data.vertices]
TOP = max(w.z for w in ws if math.hypot(w.x, w.y) < 0.18)
print('TABLE TOP', TOP)
_rim = {}
for w in ws:
    if w.z > TOP - 0.01:
        b = int((math.degrees(math.atan2(w.y, w.x)) + 180) // 10); _rim[b] = max(_rim.get(b, 0), math.hypot(w.x, w.y))
print('TABLE RIM MIN', min(_rim.values()))

ON_TABLE = 1.55  # 게임 캐릭터가 과장된 비율이라 테이블 위 소품은 조금 크게
def placed(src, name, x, y, rz):
    ob = src.copy(); ob.data = src.data.copy(); ob.name = name; scene.collection.objects.link(ob)
    ob.location = (x, y, TOP); ob.rotation_euler = (0, 0, rz); ob.scale = (ON_TABLE,) * 3
    return ob

# 꽃은 컵의 -Y 면, 손잡이는 +X. 할머니(+Y에 앉아 -Y를 봄): 꽃이 할머니 쪽(+Y)으로, 손잡이는 할머니 오른손(-X) 쪽
cup_g = placed(cup, 'teacup_grandma', -0.065, 0.1, math.pi)
cup_v = placed(cup, 'teacup_guest', -0.065, -0.1, 0.0)
plate_t = placed(plt, 'cookie_plate', 0.09, 0.0, 0.4)
items = [cup_g, cup_v, plate_t]
export(table_objs + items, TABLE_OUT)

for o in [cup, plt]: o.hide_render = True
if PREVIEW:
    import importlib.util
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); scene.collection.objects.link(cam); scene.camera = cam
    cam.data.lens = 60
    tgt = Vector((0.02, 0, TOP + 0.02)); d = Vector((0.75, -1.0, 0.95)).normalized() * 0.75
    cam.location = tgt + d; cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sun = bpy.data.objects.new('sun', bpy.data.lights.new('sun', 'SUN')); scene.collection.objects.link(sun)
    sun.data.energy = 3; sun.rotation_euler = (math.radians(40), math.radians(10), math.radians(30))
    w = bpy.data.worlds.new('w'); scene.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs[0].default_value = (1, 1, 1, 1)
    scene.render.engine = 'BLENDER_EEVEE'; scene.render.resolution_x = scene.render.resolution_y = 1000
    scene.view_settings.view_transform = 'Standard'; scene.render.filepath = PREVIEW
    bpy.ops.render.render(write_still=True)
