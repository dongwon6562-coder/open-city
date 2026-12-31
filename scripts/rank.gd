class_name Rank
## 세기의 눈금. 내가 강해져도 상대는 따라 강해지지 않는다: 어디서 누구를 만나느냐로만 정해진다.
## 1 쉬움, 2 보통, 3 어려움, 4 최고

const NAME := ["", "쉬움", "보통", "어려움", "최고"]
const COL := ["", "#8fd46a", "#ffe14d", "#ff9a3a", "#e8502f"]
## 싸우는 상대. w 무기, hp 체력, skill 겨눔과 빠르기, top·legs 옷, who 부르는 이름
const FOE := [{},
	{w = ["fist", "bat", "fist"], hp = 34.0, skill = .75, top = ["#6a6f58", "#7a4a3a", "#4a5a6a"], who = "동네 불량배"},
	{w = ["bat", "pistol", "bat", "pistol"], hp = 48.0, skill = 1.0, who = "건달"},
	{w = ["pistol", "smg", "pistol", "shotgun"], hp = 68.0, skill = 1.2, top = ["#2c3a2e", "#3a3a30", "#2b2f3a"], who = "무장 강도"},
	{w = ["smg", "rifle", "shotgun", "pistol"], hp = 84.0, skill = 1.32, top = ["#15171b"], cap = true, who = "용병"}]
## 레이스 상대: 타는 차(포장길, 흙길), 엔진과 타이어, 운전 솜씨. mud는 흙길의 엔진과 타이어, 솜씨
const RACER := [{},
	{car = "hatch", dirt = "truck", eng = 0, tire = 0, skill = .86, mud = [0, .88]},
	{car = "sedan", dirt = "suv", eng = 1, tire = 0, skill = .92, mud = [1, .98]},
	{car = "sport", dirt = "suv", eng = 1, tire = 1, skill = .95, mud = [2, 1.0]},
	{car = "sport", dirt = "suv", eng = 3, tire = 3, skill = 1.0, mud = [3, 1.08]}]

static func stars(n: int) -> String: return "★".repeat(n) + "☆".repeat(4 - n)
static func label(n: int) -> String: return "난이도 %s %s" % [stars(n), NAME[n]]
static func foes(n: int, o := {}) -> Dictionary: var d: Dictionary = FOE[n].duplicate(); d.rank = n; d.merge(o, true); return d

## 지금 장비로 어디까지 해 볼 만한가 (총, 조끼, 체력)
static func mine(game) -> int:
	var F = game.fight; var n := 1; var guns := 0
	for w in ["smg", "shotgun", "rifle"]: if F.owned.has(w): guns += 1
	if F.owned.has("pistol") or guns: n = 2
	if guns and (F.armor >= 50 or game.shops.max_hp >= 130): n = 3
	if guns >= 2 and F.armor >= 50 and game.shops.max_hp >= 150: n = 4
	return n
static func advice(game, n: int) -> String:
	var m := mine(game)
	return "지금 장비로 해 볼 만해요" if m == n else "이제는 쉬운 상대예요" if m > n else ["", "", "권총이 있으면 해 볼 만해요", "더 센 총과 방탄조끼가 필요해요", "센 총 두 자루, 조끼, 체력 150이 필요해요"][n]
## 차의 힘을 한 숫자로 (모아 50쯤, 라온 세단 58, 제트 GT 87, 끝까지 손본 제트 GT 110쯤)
static func power(s: Dictionary) -> int: return roundi(s.max * .9 + s.acc * 1.2 + (s.gp * float(s.get("grip", 1.0))) * .52 - 5.0)
