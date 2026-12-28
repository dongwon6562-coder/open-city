class_name Plot
## 미션의 내용: 자리, 사람, 대사, 할 일의 순서. 진행은 story.gd가 한다. all()이 []를 돌려주면 게임에서 미션이 모두 빠진다.
## 할 일(k): talk 마주 보고 대화, call 전화, cast 사람 세우기, gone 사람 보내기, car 차에 타기, go 가기, fight 싸움, men 서 있는 무리, tail 뒤따르며 엿듣기, chase 쫓아가 세우기,
## stars 별, lose 따돌리기, hunt 뒤쫓는 차 떨쳐 내기(after 미터를 간 뒤), cut 화면이 어두워진 사이 배를 타고 옮겨 가기, hour 시각, give 무기, watch 경비, grab 챙기기, leave 벗어나기, roof 옥상, guns 옥상의 총잡이, choose 고르기, set 물건 놓기
## cp가 있으면 실패했을 때 거기서 다시 한다. on이 있으면 그 답을 골랐을 때만 한다

## 이름, 말할 때 손짓이 없을 때의 표정, 생김새
const WHO := {
	me = {n = "라이언"},
	back = {n = "월트", top = "#5b4636", legs = "#2b2f36", hair = "#9a9a98", skin = "#d8a87e", style = "part", beard = .55, old = true, size = 1.04, jacket = true, inner = "#d8d4c8", seed = .31},
	yuna = {n = "엘라", fem = true, top = "#1f6f63", legs = "#23262c", hair = "#4a2c20", skin = "#eec7a4", style = "bob", size = .97, jacket = true, inner = "#efece4", seed = .72},
	min = {n = "카터", top = "#4a5160", legs = "#2b2f36", hair = "#1c1816", skin = "#e8bd98", style = "part", specs = true, job = "suit", size = .98, seed = .55},
	driver = {n = "기사", top = "#23262c", legs = "#1c1e23", hair = "#1c1816", skin = "#dcae86", style = "buzz", job = "suit", size = 1.0, seed = .18},
	ma = {n = "크로퍼드", top = "#e6e1d6", legs = "#e6e1d6", hair = "#c9c7c2", skin = "#e8bd98", style = "part", inner = "#7a1c22", job = "suit", old = true, size = 1.08, seed = .9},
	dh = {n = "대니얼", top = "#7d8894", legs = "#3b4450", hair = "#1c1816", skin = "#dcae86", style = "hair", beard = .3, size = 1.02, seed = .44},
}

## 늘 같은 자리. 건물 앞은 도시에서 찾아 온다
static func places(game) -> Dictionary:
	var P := {}
	for q in Town.seat([{id = "back0", near = Vector2(62, 74)}, {id = "shop", near = Vector2(700, 520), kinds = ["fact"]}, {id = "cafe", near = Vector2(-60, 250)}, {id = "alley", near = Vector2(-190, 520)}]): P[q.id] = q.at; P[q.id + "_out"] = q.out
	P.yard = Vector2(743, 455); P.gate = Vector2(700, 455); P.desk = Vector2(756, 447); P.pier = Vector2(383, 90); P.dock = Vector2(374, 98)
	for q in game.shops.places: if q.k == "boat" and q.at.distance_to(P.pier) < 20: P.berth = q.berth[0]; P.berth_yaw = q.berth[1]
	P.river = Relics.WRECKS[RIVER].at
	return P
const RIVER := 5 ## 대니얼의 차가 가라앉은 곳
const ROOFS: Array[Vector2] = [Vector2(-212, 500), Vector2(-221, 492), Vector2(-230, 484), Vector2(-240, 475)] ## 나란한 옥상 네 채의 사다리 자리

static func all() -> Array: return [_first(), _tail(), _yard(), _roof(), _river()]

static func _first() -> Dictionary: return {id = "first", name = "돌아온 동생", giver = "back", at = "back0", pay = 800, about = "월트의 밴을 부두 정비소로 옮기기",
	ring = [["yuna", "라이언, 나 엘라야. 도착했구나."], ["yuna", "월트가 근처에서 기다리고 있어. 지도에 노란 표시로 가 봐."]],
	bonus = [["dent", "밴을 절반 넘게 멀쩡하게 지키기"], ["time", "5분 안에 끝내기", 300]], beats = [
	{k = "talk", with = "back", lines = [
		["back", "네가 라이언이구나. 대니얼 동생.", "smile", "open"], ["me", "형은요? 전화는 꺼져 있고 집도 비었던데요.", "doubt", "one"],
		["back", "석 달째 안 보여. 여기서는 말 못 한다. 저 밴을 부두 정비소로 몰아라. 어서.", "fear", "point"]]},
	{k = "car", key = "van", type = "van", col = "#d9a03a", at = "back0", text = "노란 밴에 타세요", cp = true},
	{k = "hunt", n = 2, car = "van", at = "shop", after = 70, sec = 70, text = "검은 차들을 따돌리거나 부수세요", from = "back", say = ["뒤에 검은 차 보이지? 하버라인 놈들이다.", "세우면 끝이야. 밟아!"], cp = true, tip = "옆에서 밀면 상대 차를 돌려세울 수 있어요"},
	{k = "call", from = "yuna", lines = ["형이 다니던 회사 알지? 하버라인 개발.", "요즘 부두 땅을 다 사들이고 있어. 안 판 가게는 꼭 불이 났고.", "월트 정비소가 마지막으로 남았대. 조심해."]},
	{k = "go", at = "shop", car = "van", r = 11, text = "밴을 부두 정비소로 옮기세요", intact = "dent"},
	{k = "fight", at = "shop", off = 7, n = 3, o = {hp = 36.0, skill = .75}, text = "행패 부리는 일당을 쓰러뜨리세요", say = "여기 오늘부터 하버라인 땅이야. 꺼져!", cp = true},
	{k = "cast", who = [["back", "shop"]]},
	{k = "talk", with = "back", text = "월트와 이야기하세요", lines = [
		["back", "제법이구나. 형보다 낫다.", "laugh", "wide"], ["me", "저 사람들 누구예요?", "doubt", "open"],
		["back", "하버라인이 보낸 애들이야. 크로퍼드가 이 부두를 통째로 원하거든.", "angry", "chop"], ["back", "대니얼이 그 회사 장부를 맡고 있었다. 사라지기 전날 나한테 그러더라.", "calm", "close"],
		["back", "“월트, 저 이제 못 하겠어요.”", "sad", "rest"], ["me", "형이 뭔가를 본 거네요.", "shock", "rest"]]}]}

static func _tail() -> Dictionary: return {id = "tail", name = "꼬리 밟기", giver = "yuna", at = "cafe", pay = 1500, about = "검은 세단을 뒤따르며 통화 엿듣기",
	ring = [["yuna", "하버라인 사람 하나를 찾았어. 날마다 검은 세단을 몰고 부두를 돌아."], ["yuna", "얼굴 보고 얘기하자. 지도에 찍어 둘게."]],
	bonus = [["hid", "들키지 않고 끝까지 듣기"], ["clean", "경찰에게 쫓기지 않기"]], beats = [
	{k = "talk", with = "yuna", lines = [
		["yuna", "저 차 운전하는 사람이 크로퍼드 심부름을 다 해.", "calm", "point"], ["me", "잡아서 물어보면 되잖아.", "angry", "chop"],
		["yuna", "먼저 들어 보자. 내 차에 수신기를 달아 놨어. 가까이 있으면 통화가 들려.", "smile", "one"], ["yuna", "대신 너무 바짝 붙지 마. 눈치채면 끝이야.", "doubt", "open"]]},
	{k = "car", key = "car", type = "sport", col = "#1f6f63", at = "cafe", text = "엘라의 차에 타세요", cp = true},
	{k = "tail", key = "sedan", type = "sedan", col = "#101216", car = "car", text = "검은 세단을 뒤따르세요", cp = true, lines = [[.15, "장부는 아직 못 찾았습니다."], [.42, "그 녀석이 어디 숨긴 게 분명합니다. 네, 창고 쪽도 다시 뒤지겠습니다."], [.72, "대니얼은 입을 안 엽니다. 네, 대표님."]]},
	{k = "call", from = "driver", lines = ["잠깐, 뒤에 저 차 아까부터 따라오는데?"]},
	{k = "chase", key = "sedan", car = "car", text = "세단을 들이받아 세우세요", cp = true, who = "driver"},
	{k = "talk", with = "driver", text = "운전하던 사람에게 가세요", foot = true, lines = [
		["driver", "때리지 마! 난 운전만 해!", "fear", "wide"], ["me", "대니얼. 지금 어디 있어?", "angry", "point"],
		["driver", "몰라, 정말이야! 부두 창고 마당에 서류함이 있어. 거기 다 적혀 있을 거야.", "fear", "open"], ["driver", "밤에는 경비가 다섯이야. 나한테 들었다고 하지 마.", "sad", "close"], ["me", "오늘 나 못 본 거야. 알지?", "calm", "one"]]},
	{k = "gone", who = ["driver"]},
	{k = "call", from = "yuna", lines = ["다 들었어. 형이 살아 있는 거야, 라이언.", "부두 창고는 밤에 가자. 월트한테 말해 둘게."]}]}

static func _yard() -> Dictionary: return {id = "yard", name = "불 꺼진 창고", giver = "back", at = "shop", pay = 2500, about = "밤에 창고 마당으로 숨어들어 서류 챙기기",
	ring = [["back", "엘라한테 들었다. 창고라면 내가 좀 알지."], ["back", "정비소로 와라. 빈손으로 보낼 수는 없으니까."]],
	bonus = [["hid", "들키지 않기"], ["mercy", "아무도 쓰러뜨리지 않기"]], beats = [
	{k = "talk", with = "back", lines = [
		["back", "경비는 다섯. 둘은 총을 찼다.", "calm", "one"], ["me", "조용히 들어갔다 나올게요.", "calm", "rest"],
		["back", "천천히 걸으면 발소리가 안 난다. 불빛 아래는 피하고.", "doubt", "chop"], ["back", "이거 가져가라. 안 쓰는 게 제일 좋다.", "sad", "open"]]},
	{k = "give", w = "pistol", n = 48}, {k = "hour", h = 22.4, text = "밤이 될 때까지 기다렸다"}, {k = "set", id = "yard"},
	{k = "watch", men = [["pistol", [Vector2(724, 452), Vector2(734.5, 448.5), Vector2(747, 438)]], ["bat", [Vector2(722, 462), Vector2(733, 473), Vector2(742, 474)]], ["bat", [Vector2(752, 452), Vector2(747, 447), Vector2(746, 459)]], ["bat", [Vector2(708, 462), Vector2(708, 449), Vector2(714, 456)]], ["pistol", [Vector2(757, 460), Vector2(748, 468)]]]},
	{k = "go", at = "gate", r = 9, foot = true, text = "창고 마당 앞까지 걸어가세요", cp = true, tip = "지도의 노란 시야를 피해 천천히 걸으세요. 뒤에서 다가가면 제압해요"},
	{k = "grab", at = "desk", h = 1.0, text = "서류함에서 서류를 챙기세요", label = "서류 챙기기", cp = true},
	{k = "leave", at = "yard", r = 62, text = "창고에서 멀리 벗어나세요", cp = true},
	{k = "call", from = "yuna", hold = true, text = "엘라의 전화를 받으세요", lines = ["사진 잘 받았어. 불난 가게 이름이 전부 여기 있네. 날짜는 불나기 전날이고.", "형 서명은 없어. 대신 “카터”라는 이름이 계속 나와.", "내가 연락해 볼게. 넌 눈 좀 붙여."]}]}

static func _roof() -> Dictionary: return {id = "roof", name = "지붕 위로", giver = "yuna", at = "alley", pay = 3500, about = "옥상에서 카터를 만나고 빠져나오기",
	ring = [["yuna", "카터가 만나재. 그런데 장소가 옥상이야."], ["yuna", "근처에서 기다릴게. 올라가기 전에 잠깐 봐."]],
	bonus = [["fit", "체력을 절반 넘게 남기기"], ["swift", "50초 안에 옥상에서 달아나기"]], beats = [
	{k = "talk", with = "yuna", lines = [
		["yuna", "보는 눈이 없는 데가 좋대. 난 마음에 안 들어.", "doubt", "arms"], ["me", "함정일 수도 있지. 그래도 형 얘기를 들어야 해.", "calm", "one"],
		["yuna", "이상하면 바로 나와. 옥상끼리 가까우니까 뛰어서 건널 수 있을 거야.", "sad", "point"]]},
	{k = "go", at = "roof0", r = 5, foot = true, text = "비상계단 아래로 가세요", cp = true},
	{k = "cast", who = [["min", "top0"]]},
	{k = "roof", i = 0, text = "사다리를 타고 옥상으로 올라가세요"},
	{k = "talk", with = "min", text = "카터와 이야기하세요", lines = [
		["min", "대니얼 동생이죠? 많이 닮았네요.", "sad", "rest"], ["me", "형은 어디 있어요?", "angry", "one"],
		["min", "살아 있어요. 크로퍼드가 붙잡고 있어요. 장부를 못 찾아서 손을 못 대는 거예요.", "fear", "close"], ["me", "그 장부는요?", "doubt", "open"],
		["min", "대니얼 차 트렁크요. 그날 밤 북쪽 강에 차를 밀어 넣었대요. 버려진 차들 사이에.", "calm", "point"],
		["min", "미안해요. 저도 가족이 있어서요. 여기서 만난다고 말해 버렸어요.", "sad", "chest"], ["me", "뭐라고요?", "shock", "wide"]]},
	{k = "guns", n = 4, cp = true}, {k = "gone", who = ["min"]},
	{k = "roof", i = 1, out = true, text = "옆 옥상으로 뛰어 건너세요", tip = "난간 쪽으로 달리다가 점프를 누르세요", watch = "swift", sec = 50},
	{k = "roof", i = 2, out = true, text = "계속 달아나세요"}, {k = "roof", i = 3, out = true, text = "마지막 옥상으로 건너가세요"},
	{k = "down", text = "사다리로 내려가세요", i = 3}, {k = "set", id = "ride"},
	{k = "stars", n = 3, cp = true},
	{k = "call", from = "yuna", lines = ["너를 강도라고 신고했대! 경찰이 그리로 가!", "차 한 대 세워 뒀어. 어서 따돌려!"]},
	{k = "lose", text = "경찰을 따돌리세요", fit = "fit"},
	{k = "call", from = "me", hold = true, text = "엘라에게 전화하세요", lines = ["엘라. 장부가 어디 있는지 알았어.", "북쪽 강바닥이야. 배가 필요해."]}]}

static func _river() -> Dictionary: return {id = "river", name = "강바닥의 장부", giver = "back", at = "pier", pay = 5000, about = "강에 가라앉은 형의 차에서 장부를 찾아오기",
	ring = [["back", "배를 구해 놨다. 기름도 가득 채웠고."], ["back", "하버 선착장이다. 오늘 끝내자."]],
	bonus = [["breath", "숨을 삼분의 일 넘게 남기고 찾기"], ["time", "7분 안에 끝내기", 420]], beats = [
	{k = "talk", with = "back", lines = [
		["back", "북쪽 강, 버려진 차들이 가라앉은 데다. 가까우면 표시가 보일 거야.", "calm", "point"], ["me", "장부만 찾으면 끝나는 거죠?", "smile", "open"],
		["back", "아니. 크로퍼드가 그걸 그냥 둘 리가 없지. 이것도 가져가라.", "doubt", "chop"]]},
	{k = "give", w = "pistol", n = 60}, {k = "give", w = "shotgun", n = 16},
	{k = "car", key = "boat", type = "speed", col = "#e9e6df", at = "berth", text = "선착장 끝의 배에 타세요", cp = true},
	{k = "go", at = "river", car = "boat", r = 20, wet = true, text = "배를 몰고 북쪽 강으로 가세요"},
	{k = "grab", at = "trunk", h = .3, wet = true, text = "물에 뛰어들어 강바닥의 상자를 찾으세요", label = "장부 챙기기", box = true, cp = true, air = "breath", tip = "배에서 내리면 물로 뛰어들어요. 웅크리기를 누르면 잠수해요"},
	{k = "call", from = "ma", lines = ["장부를 찾았다면서? 형제가 똑같이 부지런하군.", "형을 보고 싶으면 하버 선착장으로 가져와. 경찰은 빼고."]},
	{k = "cut", at = Vector2(392, -70), yaw = PI, text = "강을 따라 선착장 가까이 내려왔다"},
	{k = "go", at = "pier", r = 13, foot = true, wet = true, text = "하버 선착장으로 돌아가세요", cp = true},
	{k = "set", id = "dock"},
	{k = "cast", who = [["ma", Vector2(373, 97)], ["dh", Vector2(371.4, 99.5)]]},
	{k = "men", list = [["pistol", Vector2(369.5, 94)], ["bat", Vector2(375.5, 101.5)], ["pistol", Vector2(370, 104)], ["shotgun", Vector2(368.6, 88.5)]]},
	{k = "talk", with = "ma", cp = true, text = "크로퍼드에게 가세요", lines = [
		["ma", "형제가 고집까지 똑같군.", "smile", "open"], ["dh", "라이언, 주지 마! 그거면 저 사람이 한 짓을 다 밝힐 수 있어!", "yell", "wide"],
		["ma", "이만 달러. 그리고 네 형. 장부만 내려놓으면 둘 다 걸어서 나간다.", "calm", "one"], ["me", "…", "angry", "rest"]]},
	{k = "choose", t = "장부를 어떻게 할까요?", o = [["deal", "장부를 넘긴다", "$20,000을 받고 형과 떠나요. 크로퍼드는 그대로 남아요"], ["war", "넘기지 않는다", "싸움이 벌어져요. 이기면 모두 밝혀져요"]]},
	{k = "talk", on = "deal", with = "ma", now = true, lines = [["me", "형부터 놔줘.", "angry", "point"], ["ma", "현명하군. 오늘 일은 없었던 거다.", "smile", "open"]]},
	{k = "pay", on = "deal", n = 20000}, {k = "gone", on = "deal", who = ["ma"], men = true},
	{k = "talk", on = "deal", with = "dh", text = "형과 이야기하세요", lines = [["dh", "살았다. 고마워, 라이언.", "sad", "chest"], ["dh", "그런데 마음이 편하지는 않네. 그 사람은 또 누군가의 가게에 불을 낼 거야.", "sad", "rest"], ["me", "형이 살아 있으면 됐어. 나머지는 나중에 생각하자.", "calm", "open"]]},
	{k = "fight", on = "war", turn = true, boss = "ma", text = "크로퍼드와 일당을 쓰러뜨리세요", say = "말이 안 통하는군. 처리해!", cp = true},
	{k = "talk", on = "war", with = "dh", text = "형과 이야기하세요", lines = [["dh", "진짜 왔네, 너.", "smile", "wide"], ["me", "전화 좀 받지 그랬어.", "smile", "open"], ["dh", "이 장부는 엘라한테 보내자. 내일이면 온 도시가 알게 될 거야.", "calm", "one"], ["dh", "이제 집에 가자, 라이언.", "smile", "chest"]]},
	{k = "own", on = "war", type = "sport", col = "#f0efe9", text = "크로퍼드의 흰 스포츠카가 내 차가 됐어요"}],
	after = {deal = [["yuna", "형 목소리 들으니까 눈물 나더라. 잘했어."], ["yuna", "그런데 하버라인이 또 땅을 샀대. 이대로 둬도 될까?"]], war = [["yuna", "뉴스 봤어? 크로퍼드가 체포됐어. 온 도시가 그 얘기야."], ["yuna", "월트가 가게 문 앞에서 울었대. 고마워, 라이언."]]}}
