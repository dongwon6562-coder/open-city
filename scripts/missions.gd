class_name Missions
## 이야기 미션 데이터. 자리는 도로 번호(0~8)로 적는다.
## 단계: car 차에 타기, goto 이동, wreck 차량 파괴, stars 수배 발생, lose 수배 따돌리기, say 대사

static func r(i: float) -> float: return i * City.P - City.HALF

static func all() -> Array:
	return [
		{name = "첫 시동", giver = "백 사장", at = Vector2(r(5) + 10.5, r(6) + 30), pay = 300, steps = [
			{t = "say", who = "백 사장", lines = ["도하, 왔구나. 네 형이 빚만 남기고 사라졌다며.", "운전은 할 줄 알지? 저기 노란 밴부터 옮겨봐."]},
			{t = "car", type = "van", col = "#e0a43a", at = Vector2(r(5) + 5.7, r(6) + 52), yaw = PI, text = "노란 밴에 타세요"},
			{t = "goto", at = Vector2(r(7) - 5, r(6) + 40), car = true, text = "밴을 이스트 피어 창고로 옮기세요"},
			{t = "say", who = "백 사장", lines = ["흠집 하나 없네. 마음에 들어.", "일거리는 지도에 노란 표시로 뜰 거다."]}]},
		{name = "야식 배달", giver = "유나", at = Vector2(r(2) + 40, r(5) + 10.5), pay = 500, steps = [
			{t = "say", who = "유나", lines = ["버거는 식으면 끝이야. 세 군데, 시간 안에!", "신호? 그건 네가 알아서 하고."]},
			{t = "car", type = "hatch", col = "#1f6f63", at = Vector2(r(2) + 60, r(5) + 5.7), yaw = PI / 2, text = "배달차에 타세요"},
			{t = "goto", at = Vector2(r(1) + 40, r(3) + 5), car = true, time = 75, text = "첫 배달: 벨포드"},
			{t = "goto", at = Vector2(r(3) + 5, r(1) + 40), car = true, time = 65, text = "둘째 배달: 메이플 힐 아파트"},
			{t = "goto", at = Vector2(r(6) + 40, r(2) + 5), car = true, time = 65, text = "마지막 배달: 동쪽 언덕길"},
			{t = "say", who = "유나", lines = ["아직 뜨겁대! 너 진짜 물건이다.", "근데 배달지 앞에 서 있던 검은 차, 봤어?"]}]},
		{name = "해안 한 바퀴", giver = "백 사장", at = Vector2(r(0) + 10.5, r(4) + 30), pay = 800, steps = [
			{t = "say", who = "백 사장", lines = ["해안길 한 바퀴. 이 GT로 기록을 깨면 차 솜씨는 인정하지.", "오른쪽 드리프트 버튼, 코너에서 아끼지 마라."]},
			{t = "car", type = "sport", col = "#c9302c", at = Vector2(r(0) + 5.7, r(4) + 52), yaw = PI, text = "제트 GT에 타세요"},
			{t = "goto", at = Vector2(r(0), r(0) + 6), car = true, time = 34, race = true, text = "체크포인트 1/6"},
			{t = "goto", at = Vector2(r(4), r(0)), car = true, time = 20, add = true, race = true, text = "체크포인트 2/6"},
			{t = "goto", at = Vector2(r(8) - 6, r(0)), car = true, time = 20, add = true, race = true, text = "체크포인트 3/6"},
			{t = "goto", at = Vector2(r(8), r(4)), car = true, time = 21, add = true, race = true, text = "체크포인트 4/6"},
			{t = "goto", at = Vector2(r(8) - 6, r(8)), car = true, time = 21, add = true, race = true, text = "체크포인트 5/6"},
			{t = "goto", at = Vector2(r(0) + 6, r(8)), car = true, time = 33, add = true, race = true, text = "결승선까지 달리세요"},
			{t = "say", who = "백 사장", lines = ["네 형도 여기서 기록을 세웠지. 방금 네가 깼다."]}]},
		{name = "검은 세단", giver = "유나", at = Vector2(r(3) + 40, r(2) + 10.5), pay = 1000, steps = [
			{t = "say", who = "유나", lines = ["찾았어! 네 형을 미행하던 그 검은 세단.", "파란 GT를 써. 들이받아서라도 멈춰 세워."]},
			{t = "car", type = "sport", col = "#2f5d8a", at = Vector2(r(3) + 60, r(2) + 5.7), yaw = PI / 2, text = "파란 GT에 타세요"},
			{t = "wreck", type = "sedan", col = "#101216", text = "검은 세단을 들이받아 멈추세요"},
			{t = "say", who = "유나", lines = ["트렁크에 장부가 있었어. 네 형, 도망친 게 아니야.", "증거를 들고 숨은 거야."]}]},
		{name = "빌린 순찰차", giver = "백 사장", at = Vector2(r(6) + 10.5, r(4) + 30), pay = 1500, steps = [
			{t = "say", who = "백 사장", lines = ["경찰 무전을 들어야 형을 찾는다.", "순찰차를 한 대 빌려 와. 물론 허락은 없이."]},
			{t = "car", type = "police", col = "", at = Vector2(r(6) - 5.7, r(3) + 40), yaw = 0.0, text = "세워진 순찰차를 훔치세요"},
			{t = "stars", n = 2},
			{t = "lose", text = "경찰을 따돌리세요"},
			{t = "goto", at = Vector2(r(7) - 5, r(6) + 40), car = true, text = "순찰차를 이스트 피어 창고로 가져가세요"},
			{t = "say", who = "백 사장", lines = ["잡혔다! 형은 등대에 있어. 오늘 밤 배가 뜬다."]}]},
		{name = "등대로", giver = "유나", at = Vector2(r(4) + 40, r(5) + 10.5), pay = 5000, steps = [
			{t = "say", who = "유나", lines = ["장부 원본은 항구 끝 컨테이너에 있어.", "챙기는 순간 도시 전체가 널 쫓을 거야."]},
			{t = "goto", at = Vector2(r(8) - 5, r(7) + 40), text = "항구에서 장부를 챙기세요"},
			{t = "stars", n = 4},
			{t = "goto", at = Vector2(-City.HALF - 22, City.HALF + 34), text = "경찰을 뚫고 등대로 가세요"},
			{t = "stars", n = 0},
			{t = "say", who = "도현", lines = ["…도하? 네가 여기까지 올 줄은 몰랐다.", "이 장부면 끝낼 수 있어. 고맙다, 동생.", "이제 이 도시는 네 거야. 마음껏 달려."]}]},
	]
