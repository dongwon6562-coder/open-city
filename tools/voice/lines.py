# 말소리의 글: 자막(한국어) → 목소리(영어). 만드는 법은 speak.py
# STORY: 누가|자막|영어. plot.gd의 자막과 한 글자도 다르지 않아야 한다(speak.py가 확인한다)
STORY = """
ella|라이언, 나 엘라야. 도착했구나.|Ryan, it's Ella. So, you made it.
ella|월트가 근처에서 기다리고 있어. 지도에 노란 표시로 가 봐.|Walt's waiting for you nearby. Head for the yellow mark on your map.
walt|네가 라이언이구나. 대니얼 동생.|So you're Ryan. Daniel's little brother.
ryan|형은요? 전화는 꺼져 있고 집도 비었던데요.|Where is he? His phone's off, and his place is empty.
walt|석 달째 안 보여. 여기서는 말 못 한다. 저 밴을 부두 정비소로 몰아라. 어서.|Nobody's seen him in three months. Not here, kid. Take that van down to my shop on the docks. Go, now.
walt|뒤에 검은 차 보이지? 하버라인 놈들이다.|See those black trucks behind you? That's Harborline.
walt|세우면 끝이야. 밟아!|If you stop, you're done. Step on it!
walt|잘했다! 이제 정비소로 와라.|Ha! You lost 'em! Now get to the shop.
ella|형이 다니던 회사 알지? 하버라인 개발.|You know the company he worked for? Harborline Development.
ella|요즘 부두 땅을 다 사들이고 있어. 안 판 가게는 꼭 불이 났고.|They're buying up the whole waterfront. And the shops that won't sell? They always seem to burn down.
ella|월트 정비소가 마지막으로 남았대. 조심해.|Walt's garage is the last one left. Be careful.
thug|여기 오늘부터 하버라인 땅이야. 꺼져!|This is Harborline property now. Get lost!
walt|제법이구나. 형보다 낫다.|Ha! Not bad, kid. Better than your brother.
ryan|저 사람들 누구예요?|Who were those guys?
walt|하버라인이 보낸 애들이야. 크로퍼드가 이 부두를 통째로 원하거든.|Harborline sent them. Crawford wants this whole waterfront for himself.
walt|대니얼이 그 회사 장부를 맡고 있었다. 사라지기 전날 나한테 그러더라.|Daniel kept their books. The day before he vanished, he came to see me. You know what he said?
walt|“월트, 저 이제 못 하겠어요.”|Walt... I can't do this anymore.
ryan|형이 뭔가를 본 거네요.|He saw something, didn't he?
ella|하버라인 사람 하나를 찾았어. 날마다 검은 세단을 몰고 부두를 돌아.|I found one of Harborline's people. He drives a black sedan around the docks every day.
ella|얼굴 보고 얘기하자. 지도에 찍어 둘게.|Let's talk in person. I'll put it on your map.
ella|저 차 운전하는 사람이 크로퍼드 심부름을 다 해.|The man driving that car runs all of Crawford's errands.
ryan|잡아서 물어보면 되잖아.|So let's grab him and ask.
ella|먼저 들어 보자. 내 차에 수신기를 달아 놨어. 가까이 있으면 통화가 들려.|Let's listen first. I put a receiver in my car. Stay close, and we'll hear his calls.
ella|대신 너무 바짝 붙지 마. 눈치채면 끝이야.|Just don't get too close. If he spots us, it's over.
driver|장부는 아직 못 찾았습니다.|No sir, we still haven't found the ledger.
driver|그 녀석이 어디 숨긴 게 분명합니다. 네, 창고 쪽도 다시 뒤지겠습니다.|He hid it somewhere, I'm sure of it. Yes sir, we'll search the warehouse again.
driver|대니얼은 입을 안 엽니다. 네, 대표님.|Daniel's not talking. Yes, Mister Crawford.
driver|잠깐, 뒤에 저 차 아까부터 따라오는데?|Hold on. That car's been behind me for a while now.
driver|때리지 마! 난 운전만 해!|Don't hit me! I just drive the car!
ryan|대니얼. 지금 어디 있어?|Daniel. Where is he?
driver|몰라, 정말이야! 부두 창고 마당에 서류함이 있어. 거기 다 적혀 있을 거야.|I don't know, I swear! There's a file cabinet in the warehouse yard. It's all written down in there!
driver|밤에는 경비가 다섯이야. 나한테 들었다고 하지 마.|There's five guards at night. You didn't hear that from me, okay?
ryan|오늘 나 못 본 거야. 알지?|You never saw me today. Got it?
ella|다 들었어. 형이 살아 있는 거야, 라이언.|I heard everything. He's alive, Ryan. Your brother's alive.
ella|부두 창고는 밤에 가자. 월트한테 말해 둘게.|We should hit that warehouse at night. I'll let Walt know.
walt|엘라한테 들었다. 창고라면 내가 좀 알지.|Ella filled me in. I know a thing or two about that warehouse.
walt|정비소로 와라. 빈손으로 보낼 수는 없으니까.|Come by the shop. I'm not sending you in there empty handed.
walt|경비는 다섯. 둘은 총을 찼다.|Five guards. Two of them carry guns.
ryan|조용히 들어갔다 나올게요.|I'll be in and out. They won't even know.
walt|천천히 걸으면 발소리가 안 난다. 불빛 아래는 피하고.|Walk slow, and they won't hear you. And stay out of the light.
walt|이거 가져가라. 안 쓰는 게 제일 좋다.|Here, take this. Best thing you can do is never use it.
ella|사진 잘 받았어. 불난 가게 이름이 전부 여기 있네. 날짜는 불나기 전날이고.|Got your photos. Every shop that burned is on this list. And the dates? The day before each fire.
ella|형 서명은 없어. 대신 “카터”라는 이름이 계속 나와.|Your brother never signed any of it. But one name keeps coming up. Carter.
ella|내가 연락해 볼게. 넌 눈 좀 붙여.|I'll try to reach him. You get some sleep.
ella|카터가 만나재. 그런데 장소가 옥상이야.|Carter wants to meet. But get this. On a rooftop.
ella|근처에서 기다릴게. 올라가기 전에 잠깐 봐.|I'll be waiting close by. See me before you go up.
ella|보는 눈이 없는 데가 좋대. 난 마음에 안 들어.|He said he wants somewhere nobody's watching. I don't like it.
ryan|함정일 수도 있지. 그래도 형 얘기를 들어야 해.|Yeah, it could be a trap. But I have to hear about my brother.
ella|이상하면 바로 나와. 옥상끼리 가까우니까 뛰어서 건널 수 있을 거야.|If anything feels wrong, get out. Those roofs are close together. You can jump across.
carter|대니얼 동생이죠? 많이 닮았네요.|You're Daniel's brother, right? You look just like him.
ryan|형은 어디 있어요?|Where is he?
carter|살아 있어요. 크로퍼드가 붙잡고 있어요. 장부를 못 찾아서 손을 못 대는 거예요.|He's alive. Crawford's got him. He can't touch him, not until he finds that ledger.
ryan|그 장부는요?|So where's the ledger?
carter|대니얼 차 트렁크요. 그날 밤 북쪽 강에 차를 밀어 넣었대요. 버려진 차들 사이에.|In the trunk of his car. He pushed it into the north river that night. It's down there, with all the other wrecks.
carter|미안해요. 저도 가족이 있어서요. 여기서 만난다고 말해 버렸어요.|I'm sorry. I have a family too. I... I told them we were meeting here.
ryan|뭐라고요?|You did what?
ella|너를 강도라고 신고했대! 경찰이 그리로 가!|They called you in as a robber! The cops are heading your way!
ella|차 한 대 세워 뒀어. 어서 따돌려!|I left a car for you. Go! Lose them!
ryan|엘라. 장부가 어디 있는지 알았어.|Ella. I know where the ledger is.
ryan|북쪽 강바닥이야. 배가 필요해.|It's at the bottom of the north river. I'm gonna need a boat.
walt|배를 구해 놨다. 기름도 가득 채웠고.|I got you a boat. Filled her up, too.
walt|하버 선착장이다. 오늘 끝내자.|Harbor pier. Let's finish this today.
walt|북쪽 강, 버려진 차들이 가라앉은 데다. 가까우면 표시가 보일 거야.|North river, where all the junked cars went down. You'll see the mark once you're close.
ryan|장부만 찾으면 끝나는 거죠?|So we find the ledger, and it's over, right?
walt|아니. 크로퍼드가 그걸 그냥 둘 리가 없지. 이것도 가져가라.|No. Crawford won't just let that go. You'd better take this too.
crawford|장부를 찾았다면서? 형제가 똑같이 부지런하군.|I hear you found my ledger. You brothers are such hard workers.
crawford|형을 보고 싶으면 하버 선착장으로 가져와. 경찰은 빼고.|If you want to see your brother, bring it to the harbor pier. And leave the police out of it.
crawford|형제가 고집까지 똑같군.|You're just as stubborn as he is.
daniel|라이언, 주지 마! 그거면 저 사람이 한 짓을 다 밝힐 수 있어!|Ryan, don't give it to him! That book proves everything he's done!
crawford|이만 달러. 그리고 네 형. 장부만 내려놓으면 둘 다 걸어서 나간다.|Twenty thousand dollars. And your brother. Put the ledger down, and you both walk away.
ryan|형부터 놔줘.|Let him go first.
crawford|현명하군. 오늘 일은 없었던 거다.|Wise choice. Today never happened.
daniel|살았다. 고마워, 라이언.|I'm alive. Thank you, Ryan.
daniel|그런데 마음이 편하지는 않네. 그 사람은 또 누군가의 가게에 불을 낼 거야.|It doesn't feel right, though. He's just gonna burn down somebody else's shop.
ryan|형이 살아 있으면 됐어. 나머지는 나중에 생각하자.|You're alive. That's enough for now. We'll figure out the rest later.
crawford|말이 안 통하는군. 처리해!|You just won't listen. Take care of him!
daniel|진짜 왔네, 너.|You really came for me.
ryan|전화 좀 받지 그랬어.|You could've picked up your phone.
daniel|이 장부는 엘라한테 보내자. 내일이면 온 도시가 알게 될 거야.|Let's send this ledger to Ella. By tomorrow, the whole city's gonna know.
daniel|이제 집에 가자, 라이언.|Come on, Ryan. Let's go home.
ella|형 목소리 들으니까 눈물 나더라. 잘했어.|I cried when I heard his voice. You did good.
ella|그런데 하버라인이 또 땅을 샀대. 이대로 둬도 될까?|But Harborline just bought more land. Are we really gonna let that go?
ella|뉴스 봤어? 크로퍼드가 체포됐어. 온 도시가 그 얘기야.|Did you see the news? They arrested Crawford! The whole city's talking about it.
ella|월트가 가게 문 앞에서 울었대. 고마워, 라이언.|Walt was crying right outside his shop. Thank you, Ryan.
"""
# 거리: 자막|영어. 남자 셋, 여자 셋의 목소리로 하나씩 만든다
STREET = """
세차 좀 하세요!|Wash your car, man!
저 차, 원래 무슨 색이야?|What color is that car supposed to be?
진흙밭에서 경주라도 했어요?|Were you racing in a mud pit or something?
오랜만이다! 잘 지냈어?|Hey, long time! How've you been?
응, 요즘 일이 좀 많았어.|Yeah, just been busy with work.
그래도 얼굴은 좋아 보이네.|Well, you look great.
주말에 커피 한잔하자.|Let's get coffee this weekend.
새로 생긴 가게 가 봤어?|Have you tried that new place?
아직. 어때?|Not yet. Is it good?
줄이 길긴 한데 맛있어.|Long line, but it's worth it.
그럼 다음에 같이 가자.|Let's go together next time.
버스가 왜 이렇게 안 와?|Where is this bus?
길이 막히나 봐.|Must be the traffic.
그냥 걸어갈까?|Should we just walk?
조금만 더 기다려 보자.|Let's give it a few more minutes.
이사는 잘 끝났어?|How'd the move go?
겨우. 상자가 아직 산더미야.|Barely made it. There's boxes everywhere.
도와줄까?|You need a hand?
정말? 점심 살게!|Really? Lunch is on me!
그래서 내가 문을 열었는데…|So I open the door, and...
설마 또 그 고양이야?|Don't tell me. The cat again?
응, 내 의자에 앉아 있더라!|Yeah, sitting right in my chair!
하하, 이제 네 집이 아니네.|Ha, it's not your place anymore.
사장님이 회의 중에 졸았어.|My boss fell asleep in the meeting.
진짜로?|Seriously?
코까지 골았다니까!|He was snoring, too!
아, 나도 봤어야 했는데!|Aw man, I wish I'd seen that!
어제 농구하다가 넘어졌어.|I fell playing ball yesterday.
또? 몇 번째야?|Again? What's that, five times?
이번엔 심판 위로 넘어졌어.|This time I landed on the ref.
하하하, 그만 웃겨!|Ha ha, stop, you're killing me!
너 그 얘기 들었어?|Hey, did you hear?
무슨 얘기?|Hear what?
3층 사는 사람, 복권 됐대!|The guy on the third floor won the lottery!
말도 안 돼. 진짜야?|No way. Are you serious?
어젯밤에 사이렌 소리 들었지?|You hear those sirens last night?
응, 한참 울리던데.|Yeah, they went on forever.
바로 옆 골목이었대.|It was right around the corner.
요즘 밤에는 무섭다니까.|It's getting scary out here at night.
둘이 헤어졌대.|They broke up.
누구한테 들었어?|Who told you that?
다들 알고 있던데?|Everybody knows.
난 전혀 몰랐어.|I had no idea.
돈은 언제 갚을 건데?|When are you gonna pay me back?
다음 주에 준다고 했잖아!|I told you, next week!
그 말만 벌써 세 번째야.|That's the third time you've said that.
이번엔 진짜라니까!|I mean it this time!
왜 전화를 안 받아?|Why don't you pick up your phone?
회의 중이었다고!|I was in a meeting!
세 시간 동안?|For three hours?
그만 좀 해, 사람들 보잖아.|Stop it, people are staring.
거긴 내가 먼저 섰어.|I was here first.
무슨 소리야, 내가 먼저지.|What are you talking about? I was first.
아까부터 있었거든?|I've been standing here the whole time.
됐어, 마음대로 해.|Fine. Whatever.
결국 가게 문을 닫기로 했어.|We're closing the shop. For good.
아… 많이 힘들었겠다.|Oh... that must've been so hard.
십 년이나 했는데.|Ten years, you know?
오늘은 내가 저녁 살게.|Dinner's on me tonight.
강아지가 아직 안 돌아왔어.|My dog still hasn't come home.
전단지는 붙였어?|Did you put up flyers?
응, 동네마다 다.|Yeah, all over the neighborhood.
같이 찾아보자. 걱정 마.|We'll find him together. Don't worry.
아, 미안해요.|Oh, sorry about that.
죄송해요, 못 봤어요.|Sorry, I didn't see you there.
아이고, 조심해요.|Oh my! Watch yourself.
…괜찮아요.|It's fine. It's fine.
방금 총소리였어?|Was that a gunshot?
다들 엎드려요!|Everybody, get down!
어떡해, 어떡해…|Oh my God, oh my God.
어, 조심 좀 해요!|Hey, careful!
앞 좀 보고 다녀요!|Watch where you're going!
아야! 뭐예요?|Ow! What was that for?
지금 밀었어요?|Did you just push me?
또 그러면 가만 안 있어요!|Do that again and see what happens!
정말 왜 이래요?|What is your problem?
그만하라고요!|I said stop it!
…무슨 일이에요?|Uh... can I help you?
우리한테 볼일 있어요?|You need something from us?
저기, 뭘 그렇게 봐요?|Hey, what are you looking at?
초, 총이다!|He's... he's got a gun!
쏘지 마세요!|Don't shoot!
뛰어!|Run!
한번 해보자는 거야?|Oh, you wanna go?
여기서 총을 쐈다면서요? 무서워서 못 살겠어요.|I heard you were shooting around here. I don't feel safe anymore.
사람을 때렸다는 얘기 들었어요.|I heard you beat somebody up.
강도 짓을 했다는 소문이 있던데요.|People say you robbed a place.
차로 사람을 쳤다면서요?|I heard you ran somebody over.
남의 차를 훔쳤다는 얘기가 돌아요.|Word is, you steal cars.
경찰을 때렸다는 게 정말이에요?|Did you really hit a cop?
가게에 든 강도를 막아 줬다면서요!|You're the one who stopped that robbery!
가방 도둑을 잡아 줬다는 분이죠?|You caught that purse snatcher, right?
쓰러진 사람을 일으켜 줬다면서요. 좋은 분이네요.|I heard you helped somebody up off the street. That was kind.
농구장에서 봤어요. 잘하던데요!|I saw you on the court. You've got game!
술집에서 한 잔씩 돌렸다면서요?|I heard you bought a round for the whole bar!
이 동네에 가게를 열었다면서요? 잘되길 빌게요.|You opened a place around here, right? Good luck!
잘못을 물어 줬다면서요. 다시 봤어요.|I heard you made things right. Good for you.
교회에 헌금하셨다면서요. 고마운 분이네요.|You gave to the church. That was generous of you.
어, 또 만났네요!|Hey, we meet again!
안녕하세요! 잘 지냈어요?|Hi there! How've you been?
반가워요, 오늘은 어디 가요?|Good to see you! Where are you off to?
아, 우리 동네 친구!|Hey, it's my favorite neighbor!
그때 정말 고마웠어요!|Thanks again for the other day!
당신 덕분에 살았어요.|You saved my life.
언제든 커피 한잔 살게요!|Coffee's on me, anytime!
저, 저 사람이야!|That's... that's him!
또 때리려고요? 오지 마요!|You gonna hit me again? Stay back!
내 돈 뺏어 간 사람이다!|That's the guy who took my money!
이제 돈 없어요!|I don't have any money left!
나를 차로 친 사람이야!|That's the guy who ran me over!
저 차 조심해요!|Watch out for that car!
우리 식구를 다치게 한 사람이죠?|You're the one who hurt my family, aren't you?
당신 얘기 다 들었어요.|I've heard all about you.
어, 그분 맞죠? 얘기 많이 들었어요!|Hey, it's you! I've heard so much about you!
우리 동네 자랑이에요!|This neighborhood's proud of you!
덕분에 동네가 살기 좋아졌어요.|It's a better place because of you.
저 사람이야… 피하자.|That's him... let's go the other way.
눈 마주치지 마.|Don't make eye contact.
이 동네에서 나가 줬으면…|I wish he'd just leave...
경찰은 저쪽으로 보낼게요. 빨리 가요!|I'll send the cops the other way. Go, quick!
나 때린 거 기억하지? 오늘 갚아 준다!|Remember hitting me? It's payback time!
아까 들었어요. 생각할 시간을 줘요.|I heard you. Just give me some time.
사과로 될 일이 아니에요!|Sorry doesn't cut it!
…알았어요. 다신 그러지 마요.|...All right. Just don't do it again.
미안하면 다예요? …그래도 듣긴 들었어요.|You think sorry fixes it? ...Fine. I heard you.
내 친구 건드리지 마!|Hands off my friend!
뒤는 내가 맡을게요!|I've got your back!
괜찮아요? 큰일 날 뻔했어요.|You okay? That was close.
우리 꽤 잘 싸우는데요?|Hey, we make a pretty good team!
제 가방! 정말 고마워요!|My bag! Thank you so much!
…사과는 받아 줄게요.|...Okay. Apology accepted.
고마워요. 정말 고마워요!|Thank you. Thank you so much!
도둑이야! 내 가방!|Thief! He took my bag!
잘하네요! 다음엔 안 져요.|You're good! I'll get you next time.
와, 어디서 배웠어요?|Wow, where'd you learn that?
좋은 경기였어요!|Good game!
한 판 더 할래요?|Wanna run it back?
좋아, 11점 먼저야!|All right, first to eleven!
안녕하세요!|Hi there!
오늘 바람이 좋네요.|Nice breeze today.
어, 반가워요.|Oh, hey. Good to see you.
로지스 다이너 가 봤어요? 끝내줘요.|You been to Rosie's Diner? It's amazing.
조심히 다녀요.|Take care now.
그 배낭 멋진데요?|Cool backpack!
비 온다던데 우산 챙겼어요?|They're calling for rain. Got an umbrella?
비가 많이 오네요.|It's really coming down.
우산도 없이 다녀요?|No umbrella? In this?
길 미끄러워요, 조심해요.|Careful, it's slippery out.
가, 가져가요!|T... take it!
제발 때리지 마요!|Please don't hurt me!
다 드릴게요!|I'll give you everything!
신고 안 할게요, 정말요!|I won't call the cops, I swear!
뭐래, 비켜요.|Yeah, okay. Move.
장난하지 마요.|Quit messing around.
바쁜 사람 붙잡고 왜 이래.|I don't have time for this.
히익…!|Oh my God!
어서 오세요!|Hi, welcome in!
시, 신고 안 했어요!|I... I didn't call anybody!
이제 아무것도 없어요!|I've got nothing left!
사장님 오셨어요! 장사가 잘돼요.|Hey, boss! Business is good.
사장님, 어서 오세요!|Welcome back, boss!
당신… 지난번 그 강도잖아! 지금 신고할 거예요!|Wait... you're the one who robbed us! I'm calling the cops!
어서 와요, 우리 단골!|Hey, there's my favorite customer!
왔어요? 오늘도 싸게 드릴게요.|Back again? I'll give you a good price.
당신이 한 짓 알아요. 안 팔아요.|I know what you did. You're not welcome here.
사, 사장님? 놀랐잖아요!|B... boss? You scared me!
장난치지 마세요, 손님.|Very funny. Please don't do that.
사, 살려 주세요!|Please, don't kill me!
빨리 할게요!|I'm going as fast as I can!
…좋아요. 이번 한 번만 넘어갈게요.|...Fine. I'll let it go. Just this once.
잘 마실게요!|Thanks for the drink!
건배!|Cheers!
오늘 최고네요!|Best night ever!
엄호해! 옆으로 돈다!|Cover me! I'm going around!
내가 돌아갈게!|I'm flanking!
왼쪽 막아, 돌아간다!|Watch the left, I'm moving!
숨어!|Get down!
엄폐해!|Take cover!
장전!|Reloading!
탄창 간다!|Changing mags!
금방 나와요!|Coming right up!
고맙습니다!|Thank you!
살았다! 정말 고마워요.|You saved me! Thank you so much.
경찰이다! 멈춰라!|Police! Stop right there!
당장 멈추고 손 들어!|Stop, and put your hands up!
위에서 다 보인다!|We can see you from up here!
거기 누구야?|Who's there?
야, 왜 그래? 누구야!|Hey, what happened? Who did this?
차로 치고 달아나더니, 여기 있었네!|You hit me and drove off! There you are!
내 돈 내놔!|Give me my money back!
잠깐, 어디서 본 얼굴인데… 당신한테는 안 팔아요.|Hold on, I know that face... I'm not selling to you.
내 집에서 나가!|Get out of my house!
당신 누구야! 어떻게 들어왔어?|Who are you?! How did you get in here?
지금 경찰에 전화할 거예요!|I'm calling the police right now!
여기 도둑이 들었어요! 빨리 와 주세요!|Someone broke in! Please, hurry!
제발 해치지 마요! 돈은 옷장 안에 있어요!|Please, don't hurt me! The money's in the closet!
다, 다 가져가요! 옷장 안에 돈이 있어요!|T-take it all! There's cash in the closet!
저기요, 그거 제 자리인데요?|Excuse me, that's my desk.
잠깐, 직원 맞아요? 보안 부를게요!|Wait, do you even work here? I'm calling security!
마, 말씀하시는 대로 할게요!|O-okay! Whatever you say!
거기 누구야! 꼼짝 마!|Who's there? Don't move!
…거기 누구야?|...Who's there?
누구 왔어?|Is somebody there?
무슨 소리지?|What was that?
지금 뭐 하는 거예요? 나가 주세요!|What are you doing? Please leave!
알았어요, 전화 끊을게요!|Okay, okay! I'm hanging up!
찾았다! 손 들어!|Got you! Hands up!
여긴 없어.|Nothing here.
집주인 말이 맞네. 가자.|Looks like they were right. Let's go.
보안입니다! 멈추세요!|Security! Stop right there!
안녕하세요. 약속하고 오셨어요?|Hi there. Do you have an appointment?
편하게 있어요. 배고프면 냉장고 열어 봐요.|Make yourself at home. Check the fridge if you're hungry.
어서 와요. 앉아요!|Come on in. Have a seat!
난 나갈래! 경찰 불러!|I'm out of here! Call the cops!
제발 쏘지 마요…|Please don't shoot...
알았어요! 안 나갈게요!|Okay! I'm not going anywhere!
어머, 왔니? 문 열어 놓길 잘했네. 앉아라, 차 줄게.|Oh, there you are! Good thing I left the door open. Sit down, I'll make you some tea.
우리 강아지 왔구나! 배고프지? 냉장고 열어 봐라.|There's my sweetheart! You must be hungry. Go look in the fridge.
가져갈 것도 없을걸. 조용히 보고 나가.|There's nothing worth taking. Look around quietly and get out.
도둑이야? 운도 없네. 나도 못 찾는 걸 찾겠다고?|A burglar? Tough luck. I can't find anything in here myself.
우리 아이 물건엔 손대지 마! 당장 나가!|Don't you touch my kid's things! Get out, now!
아이가 할머니 댁에 가 있어서 다행이지. 나가!|Thank God my kid's at Grandma's. Get out!
한 발짝만 더 와 봐. 총 들었어!|Take one more step. I've got a gun!
남의 집을 잘못 골랐군!|You picked the wrong house!
너… 우리 손주가 아니구나!|Wait... you're not my grandchild!
덤벼 봐!|Come on, then!
겨우 그 정도야?|Is that all you got?
여기 네가 올 데 아니야.|You don't belong around here.
그만! 내가 졌어!|Stop! You win!
알았어, 갈게! 간다고!|Okay, I'm going! I'm going!
난 이 일 안 할래!|I'm not doing this!
한꺼번에 덤벼!|All at once, come on!
뒤로 돌아가!|Get around the back!
쏘지 마! 항복이야!|Don't shoot! I give up!
총 버렸어! 제발 쏘지 마!|I dropped it! Please don't shoot!
졌어! 손 들었잖아!|Okay, okay! My hands are up!
다리에 맞았어!|My leg! I'm hit!
팔에 맞았어!|My arm! I'm hit!
나 맞았어! 엄호해!|I'm hit! Cover me!
나 지금 가는 중이야. 십 분이면 돼.|I'm on my way right now. Ten minutes, tops.
아니, 그 얘기는 만나서 하자.|No, let's talk about that in person.
잠깐, 여기 시끄러워서 안 들려.|Hold on, it's loud out here, I can't hear you.
저녁에 뭐 먹을래?|So what do you want for dinner?
응, 주문 번호 불러 줄게.|Yeah, let me read you the order number.
그래서 사장님이 뭐래?|So what did your boss say?
와, 차 진짜 멋지다!|Whoa, that is a gorgeous car!
저 차 얼마나 할까?|How much do you think that thing costs?
부릉 한번 해 줘요!|Hey, give us a little rev!
저 차 굴러가긴 하는 거야?|Does that thing even run?
정비소부터 가 봐요!|You might wanna see a mechanic!
차에서 연기 나요!|Hey, your car's smoking!
저 헬기 왜 이렇게 낮게 날아?|Why is that thing flying so low?
머리 위로 날아간다!|It's going right over us!
저거 진짜 말이야?|Is that a real horse?
시내 한복판에 말이라니!|A horse, in the middle of downtown!
수영하고 왔어요?|Did you go for a swim or something?
옷이 다 젖었네요.|You're absolutely soaked.
괜찮아요? 피 나요!|Are you okay? You're bleeding!
병원부터 가 봐요.|You should really see a doctor.
저 사람 손 좀 봐…|Look at what he's holding...
눈 마주치지 말자.|Just don't make eye contact.
어디 불났어요?|Where's the fire?
천천히 좀 가요!|Hey, slow down, will you?
정장 멋있네요.|Sharp suit.
면접 보러 가요?|Got a job interview?
그 옷 어디서 샀어요?|Where'd you get that outfit?
옷 잘 입으시네요.|Looking good.
그렇게 입고 안 추워요?|Aren't you freezing in that?
운전 똑바로 해!|Learn how to drive!
사람 칠 뻔했잖아!|You almost hit me!
면허는 있어?|Do you even have a license?
방금 봤어? 완전히 박았어!|Did you see that? That was a wreck!
세상에, 차 좀 봐!|Oh my God, look at that car!
누가 구급차 좀 불러요!|Somebody call an ambulance!
숨은 쉬는 거야?|Are they even breathing?
불이야! 물러서요!|Fire! Everybody get back!
경찰이 쫓아간다!|The cops are chasing somebody!
이건 찍어야 해.|Oh, I have to film this.
아, 내 폰!|Ah! My phone!
화면 깨졌잖아!|You cracked my screen!
내 커피!|My coffee!
왜 그렇게 봐요?|Can I help you?
그거 피예요? 세상에.|Is that blood? Oh my God.
저 사람 피투성이야!|They're covered in blood!
그 피, 당신 거예요?|Is that blood yours?
신고해야 하는 거 아니야?|Shouldn't we call somebody?
진흙탕에서 굴렀어요?|Did you roll around in the mud?
옷 다 버렸네요.|Well, those clothes are ruined.
어디서 넘어졌어요?|Whoa, did you take a fall?
세탁기에 통째로 들어가야겠는데요.|You need to go through the wash, clothes and all.
온몸이 그을음투성이예요!|You've got soot all over you!
어디 불 끄다 왔어요?|Were you putting out a fire or something?
바닥 방금 닦았는데…|I just mopped that floor.
신발 좀 털고 들어오세요.|Wipe your feet before you come in, please.
저기, 구급차 불러 드릴까요?|Um, do you want me to call an ambulance?
피가 나잖아요! 무슨 일이에요?|You're bleeding! What happened?
거기, 그 피는 뭡니까?|Hey, you. What's with the blood?
다친 겁니까, 누굴 다치게 한 겁니까?|Are you hurt, or did you hurt somebody?"""
# 자막 없이 들리는 말: 지나가며 듣는 이야기와 통화, 화난 말
TALK = """I'm on my way, give me ten minutes.|Yeah, no, I totally get it.|So what did she say?|I'll pick it up after work.|Did you call your mom?|It's just around the corner.|Honestly, I'm so tired today.|Are you kidding? That's great!|I was thinking pizza tonight.|No, I left it at the office.|Okay, sounds good. See you then.|You would not believe my morning."""
MAD = """What is wrong with you?|Hey! Back off!|Get out of here!|You've got to be kidding me!|Are you crazy?|I'm warning you!"""
