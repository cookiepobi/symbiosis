class_name Params
extends RefCounted
## CAT_STAGE1_SPEC의 5등급·스킨 풀·전시 모드 파라미터.

const BREED_COOLDOWN_MS := 24.0 * 3600e3
const GROWTH_WINDOW_MS := 3600e3
const BODY_MUTATION_SIGMA := 0.08
const INCOME_PER_HOUR_BY_GRADE := [1, 2, 4, 8, 40]
const INCOME_SPECIAL_PER_HOUR := 40
const INCOME_CAP_HOURS := 24
const SELL_PRICE_BY_GRADE := [10, 25, 60, 150, 2500]
const SELL_SPECIAL := 2500
const CARRIER_BONUS_RATE := 0.15
const SHOP_BREED_MULT := 1.5
const DEX_REWARD_BY_GRADE := [5, 10, 20, 40, 500]
const DEX_REWARD_SPECIAL := 500
const DEX_MILESTONE_EVERY := 25
const DEX_MILESTONE_REWARD := 200
const SHOP_SIZE := 8
const SHOP_REFRESH_MS := 6.0 * 3600e3
const START_COINS := 999
const PLAYER_NAME := "아형"
const PEN_LEVELS := [
	{"capacity": 6, "cost": 0}, {"capacity": 7, "cost": 240}, {"capacity": 9, "cost": 650},
	{"capacity": 11, "cost": 1400}, {"capacity": 13, "cost": 2800}, {"capacity": 15, "cost": 5200},
	{"capacity": 17, "cost": 9000}, {"capacity": 19, "cost": 15000},
]

const GRADES := ["커먼", "언커먼", "레어", "에픽", "미시컬"]
const GRADE_COLORS := ["#a9a18f", "#7bbf6a", "#5aa9e6", "#b07be0", "#e7a342"]

## 창업(시작·샵·이웃) 개체군 대립유전자 빈도 (웹 FREQ에서 B의 b·bl을 b로 합침)
const FREQ := {
	"B": {"B": 0.70, "b": 0.30},
	"D": {"D": 0.70, "d": 0.30},
	"S": {"S": 0.28, "s": 0.72},
	"C": {"C": 0.90, "cs": 0.10},
	"O": {"O": 0.15, "o": 0.85},
}

const BONUS := [[0.03,0.14,0.03,0.01],[0.08,0.20,0.07,0.03],[0.20,0.28,0.12,0.08],[0.24,0.30,0.14,0.10],[0.30,0.32,0.16,0.12]]
static var MAP_THEME := "normal"
static var SKIN_POOL_MODE := "christmas_all"
static var exhibition := false

## 과제전 체험용(exhibition=1): 튜토리얼 뒤 시간 제한 없이 자유 플레이. 귀한 고양이(외계 선글라스냥·프린세스냥·산타냥)는 축하 카드만.
## 확률표는 이전 5분 타이머 기준으로 맞춘 값(odds=20 / odds=25). 시간 제한 없는 10분 체험 기준 재보정은 계획 단계 — docs/exhibition/HANDOFF_1209.md 참고.
## 스킨 칸은 [일반, 희귀, 산타] 순. 산타 칸은 크리스마스 맵에서만 의미가 있음(일반 맵은 풀이 비어 있음).
const EXHIBITION_ODDS := {
	# 튜토리얼(노션 기획) 이후 상태 + 이웃집까지 걷는 시간 + 시작 90초 목표 잠금을 넣은 시뮬레이션으로 맞춘 값 (docs/exhibition)
	"20": {"special": [0.027, 0.067, 0.174, 0.201, 0.254], "santa": [0.014, 0.036, 0.100, 0.124, 0.149]},
	"25": {"special": [0.034, 0.093, 0.232, 0.285, 0.344], "santa": [0.016, 0.048, 0.128, 0.154, 0.192]},
}
const EXHIBITION_SKIN_NORMAL := [0.20, 0.24, 0.28, 0.30, 0.32]
const EXHIBITION_SKIN_RARE := [0.09, 0.18, 0.30, 0.35, 0.35]
const EXHIBITION_COOLDOWN_MS := 30e3   # 재교배 30초 (시간 제한 없는 전시 플레이)
const EXHIBITION_GROWTH_MS := 30e3     # 성체까지 30초
const EXHIBITION_START_COINS := 3000
const EXHIBITION_PEN_CAPACITY := 30
static var exhibition_odds := "20"
## 과제전: 자유 플레이 시작 후 이 시간 전에는 외계 선글라스냥·산타냥이 나오지 않음. 규칙을 몇 번 써 본 뒤에 만나도록.
const EXHIBITION_GOAL_UNLOCK_SEC := 90
static var exhibition_goal_locked := false

static func growth_ms() -> float:
	return EXHIBITION_GROWTH_MS if exhibition else GROWTH_WINDOW_MS

static func cooldown_ms() -> float:
	return EXHIBITION_COOLDOWN_MS if exhibition else BREED_COOLDOWN_MS

static func growth_text() -> String:
	return "%d초" % int(growth_ms() / 1000) if exhibition else "1시간"

## 부모 등급(0~4)이 같을 때의 보너스 확률 [스페셜 털, 일반 스킨, 희귀 스킨, 산타 스킨]
static func bonus_row(grade: int) -> Array:
	grade = clampi(grade, 0, 4)
	if not exhibition: return BONUS[grade]
	var odds: Dictionary = EXHIBITION_ODDS.get(exhibition_odds, EXHIBITION_ODDS["20"])
	return [odds["special"][grade], EXHIBITION_SKIN_NORMAL[grade], EXHIBITION_SKIN_RARE[grade], odds["santa"][grade]]

static func start_coins() -> int:
	return EXHIBITION_START_COINS if exhibition else START_COINS

static func skin_pool(tier: int, theme := "", mode := "") -> Array:
	if theme == "": theme = MAP_THEME
	if mode == "": mode = SKIN_POOL_MODE
	var normal := [["chef","navy","detective","hanbok","monster","pinkmonster"],["wizard","crown","princess"],[]]   # 외계 선글라스는 외계 민트·라임 털에만 붙음 (CatEngine.roll_bonus)
	var christmas := [["rudolph","candycane","snowberry","snowman","festivefir"],["nutcracker","midnightrabbit","matchgirl","storybookwolf"],["santa"]]
	if mode == "all" or (mode == "christmas_all" and theme == "christmas"): return normal[tier]+christmas[tier]
	return christmas[tier].duplicate() if mode == "split" and theme == "christmas" else normal[tier].duplicate()
