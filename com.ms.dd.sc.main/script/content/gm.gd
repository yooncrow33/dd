class_name GM
extends RefCounted

# ==============================================================================
# [일반 모드] 최종 결과 판정 문구
# ==============================================================================
const NORMAL_MSG_WIN: Array[String] = [
	"🎉 정확히 10:00! 당첨!",
	"🎉 이걸 하네? 당첨!",
	"🎉 운 다 썼네 ㅋ 당첨!",
	"🎉 인간 스톱워치 인정.",
	"🎉 뽀록도 실력. 당첨!",
	"🎉 몇 판 만에 깬 거임?",
	"🎉 드디어 성공. 당첨!",
	"🎉 로또 운 여기다 쓰네",
	"🎉 소름 돋네 ㅋ 당첨!",
	"🎉 할 줄 아시긴 하네",
	"🎉 어캐 했냐? 당첨!",
	"🎉 오늘은 인정. 당첨!"
]

const NORMAL_MSG_HAIRLINE: Array[String] = [
	"못 맞춘 건 땡임 ㅋ",
	"거의 = 실패",
	"이걸 미끄러지네 ㅋ",
	"표정 안 봐도 뻔함",
	"그 오차가 님 실력임",
	"아깝다고 하지 마세요",
	"잠 다 잤죠? ㅋ",
	"굳이 여기서 틀리네",
	"눈 뜨고 틀리는 재능",
	"그래서 실패함 ㅋ",
	"잘못한 건 팩트임",
	"실력 문제 인정하시죠"
]

const NORMAL_MSG_NEAR_MISS: Array[String] = [
	"ㅋㅋㅋ 이걸 놓치네",
	"손가락 무거우신 듯",
	"끝에서 미끄러지네 ㅋ",
	"반사신경 이슈",
	"좀 치는 척하다 땡 ㅋ",
	"마무리가 안 되네",
	"손 떨림 다 보임 ㅋ",
	"그냥 못 한 겁니다",
	"자기위안 금지 ㅋ",
	"보고도 못 맞추네",
	"딱 여기까지인 듯",
	"실패는 실패임 ㅋ"
]

const NORMAL_MSG_CLOSE: Array[String] = [
	"어림도 없죠 ㅋ",
	"감 다 죽었네 ㅋ",
	"더 긁히죠? ㅋ",
	"손 따로 뇌 따로",
	"오차가 좀 큽니다",
	"집중력 유통기한 끝",
	"딱 그 실력이네요",
	"또 해도 비슷할 각",
	"헛웃음 나왔죠? ㅋ",
	"자신감만 넘침 ㅋ",
	"숫자 보고도 땡",
	"어설프게 틀리네 ㅋ"
]

const NORMAL_MSG_OFF_BEAT: Array[String] = [
	"박자 감각 실종",
	"숫자 대충 셌죠?",
	"리듬 게임 금지",
	"그냥 운에 맡긴 수준",
	"애매하게 틀리는 재능",
	"체감 시간 고장남",
	"진심으로 한 거 맞음?",
	"1초가 뭔지 잊으심?",
	"시계가 눈앞에 있는데",
	"리듬 박살 났네 ㅋ",
	"감 잡는 척하다 땡",
	"박치 인증 완료"
]

const NORMAL_MSG_MID_FAIL: Array[String] = [
	"10초 까먹으셨음?",
	"숫자 건너뛰었죠 ㅋ",
	"눈 감고 찍어도 낫겠다",
	"9초 10초 구분 못 함?",
	"연습 좀 하고 오세요",
	"타이머는 장식 아님",
	"대충 누른 티 남",
	"스톱워치 처음 봄?",
	"생각보다 더 못 하네",
	"손이 제멋대로 ㅋ",
	"체감 시간 점검 요망",
	"어설픈 감 ㅋ"
]

const NORMAL_MSG_TOO_FAST: Array[String] = [
	"성격 급한 티 남 ㅋ",
	"10초 안 됐는데 왜 누름?",
	"어딜 그렇게 감 ㅋ",
	"조급함의 최후 ㅋ",
	"누가 쫓아옴?",
	"참을성 부족 ㅋ",
	"빨리 눌러도 0원",
	"인내심 바로 탈락",
	"아쉽지도 않네 ㅋ",
	"급발진 실화냐",
	"기다리는 게 어려움?",
	"벌써 누르면 어떡함"
]

const NORMAL_MSG_TOO_SLOW: Array[String] = [
	"누르는 거 까먹음?",
	"방금 딴생각했지?",
	"10초 한참 지남",
	"반응속도 실화냐",
	"손가락 동상 걸림?",
	"슬로모션으로 봄?",
	"핑 1000ms인가?",
	"결단력 부족 ㅋ",
	"다 지나고 누르네",
	"세월아 네월아 ㅋ",
	"언제 누르시려고?",
	"늦장 부리다 땡"
]

const NORMAL_MSG_DIFF_2S: Array[String] = [
	"2초 차이. 안 아깝죠?",
	"아쉽다는 말도 사치",
	"8초 맞춘 듯 ㅋ",
	"감으로만 찍었네",
	"본인 딴엔 잘했죠?",
	"민망한 기록 ㅋ",
	"2초면 라면 물 붓겠다",
	"룰 덜 읽으신 듯",
	"시계 안 보셨죠?",
	"어디가 아깝다는 거임",
	"진심으로 누른 거?",
	"오차가 좀 심함"
]

const NORMAL_MSG_DIFF_3S: Array[String] = [
	"3초 차이면 딴 게임",
	"세다가 까먹었죠?",
	"7초 맞추기인 줄?",
	"감각 완전 외출",
	"일부러 틀린 거죠?",
	"시계 볼 줄 아심?",
	"3초 동안 딴짓함?",
	"그냥 찍으셨네 ㅋ",
	"타이머가 아깝다",
	"7초 룰 아니에요",
	"연습 더 필요함",
	"심각한 오차 ㅋ"
]

const NORMAL_MSG_DIFF_4S: Array[String] = [
	"4초 오차는 양심 없음",
	"딴짓했죠? 티 남",
	"초시계 장식임?",
	"반올림해도 어림없음",
	"진심이면 심각함 ㅋ",
	"숫자 구경만 하셨나",
	"손가락 미끄러진 거죠?",
	"6초 게임 하시네",
	"대충 누른 정성 ㅋ",
	"집중 안 하셨죠?",
	"이건 실드 불가",
	"시계 볼 생각 없죠?"
]

const NORMAL_MSG_DIFF_5S: Array[String] = [
	"딱 절반! 5초 게임",
	"10초 반토막 ㅋ",
	"반타작 만족하심?",
	"5초 룰로 착각함?",
	"목표치 50% 달성",
	"성실하게 반만 채움",
	"5초면 신호등 바뀜",
	"중도 포기하신 듯",
	"나머지 5초는 어디 감?",
	"절반만 잘하시네요",
	"5초 맞추기 성공(?)",
	"절반의 실패 ㅋ"
]

const NORMAL_MSG_DIFF_6S: Array[String] = [
	"6초면 막 누른 거",
	"타이머 고장 난 줄",
	"숫자 세기 포기함?",
	"저점 실험 중이심?",
	"예술적인 오차 ㅋ",
	"4초 만에 왜 끔?",
	"아무 생각 없었죠?",
	"게임 룰 아시는지?",
	"이것도 재능이긴 함",
	"10초가 4초로 느껴짐?",
	"기록 세우긴 싫은 듯",
	"포기하신 거 다 보임"
]

const NORMAL_MSG_DIFF_7S: Array[String] = [
	"버튼 테스트 중?",
	"3초 만에 누름 ㅋ",
	"고양이도 이것보단",
	"뒤로가기가 빠를 듯",
	"터치 잘 되시네요",
	"7초나 남았는데 왜 끔?",
	"인내심 3초 컷",
	"성질 급한 거 인증",
	"그냥 끄고 싶었죠?",
	"룰 설명 필요함?",
	"시작하고 바로 포기",
	"바쁜 현대인 ㅋ"
]

const NORMAL_MSG_DIFF_8S: Array[String] = [
	"8초 차이 ㅋ 성질 급함",
	"누르자마자 껐네",
	"일부러 틀리네 ㅋ",
	"최대 오차 노리심?",
	"놀러 오신 듯 ㅋ",
	"10초 뜻 모르시죠?",
	"클릭 연습 앱 아님",
	"2초 만에 끝내네",
	"버튼 고장 테스트?",
	"그냥 실수라고 해요",
	"시간이 아깝다",
	"어디까지 내려가시려고"
]

const NORMAL_MSG_DIFF_9S: Array[String] = [
	"광클 연습하심?",
	"시작/정지 헷갈림?",
	"잠들었다 깼음?",
	"저점 갱신 축하",
	"0초대 기록 도전 중?",
	"실수래도 안 믿음",
	"개발자도 당황함",
	"룰 다시 읽어보세요",
	"1초도 못 버팀 ㅋ",
	"타이머 끄는 게 빠름",
	"역대급 성급함",
	"왜 누르신 거임?"
]

# ==============================================================================
# [하드 모드] 최종 결과 판정 문구 (7초 가림 기준)
# ==============================================================================
const HARD_MSG_WIN: Array[String] = [
	"🎉 하드 10:00! 전설!",
	"🎉 안 보이는데 이걸?",
	"🎉 원자시계 심었음?",
	"🎉 미쳤다 ㅋ 당첨!",
	"🎉 인정하기 싫지만 굿",
	"🎉 몇 트 만에 깬 거임?",
	"🎉 3초 뽀록 인정 ㅋ",
	"🎉 하늘이 도왔네",
	"🎉 인간 스톱워치 맞네",
	"🎉 하드 클리어! 당첨!"
]

const HARD_MSG_HAIRLINE: Array[String] = [
	"제일 긁히는 구간 ㅋ",
	"풉ㅋㅋㅋㅋㅋㅋ",
	"그래도 실패는 실패",
	"하드도 안 봐줌. 땡",
	"밤 새울 예정? ㅋ",
	"한계 발견 ㅋ",
	"노카운트입니다",
	"끝에서 망하네 ㅋ",
	"결과는 0원",
	"한 끗? 아니, 땡임",
	"칭찬은 안 해드림",
	"제일 억울하죠? ㅋ"
]

const HARD_MSG_NEAR_MISS: Array[String] = [
	"고수인 척하다 땡",
	"끝에서 살짝 쫄았죠?",
	"잘 세고 틀리는 재능",
	"결국 평범한 실패",
	"안 보여도 땡은 땡",
	"심장 소리 들림 ㅋ",
	"착각하기 좋은 기록",
	"3초 벽 못 뚫음 ㅋ",
	"마무리가 아쉽네요",
	"눈 감고 해도 나을 듯",
	"잘하다가 꼭 이러네"
]

const HARD_MSG_CLOSE: Array[String] = [
	"가려지자마자 흔들림",
	"3초 세는 게 어려움?",
	"멘탈 살짝 나갔네",
	"일반부터 하고 오셈",
	"자신 있게 땡 ㅋ",
	"어설픈 감으론 무리",
	"본인 딴엔 잘 셌죠?",
	"결과 보고 긁혔죠?",
	"3초 동안 생각 많았네",
	"손 급해진 거 티 남",
	"하드 만만치 않죠?"
]

const HARD_MSG_OFF_BEAT: Array[String] = [
	"3초가 생각보다 길죠?",
	"사라지니 빨라짐 ㅋ",
	"하드 벽 높죠? ㅋ",
	"리듬 바로 박살남",
	"고무줄 3초 ㅋ",
	"건전지 다 닳은 듯",
	"막 세신 거 아님?",
	"초침 멈춘 듯 ㅋ",
	"일반이랑은 다르죠?",
	"박자 감각 실종"
]

const HARD_MSG_MID_FAIL: Array[String] = [
	"3초 너무 대충 셈",
	"멘붕 온 티 남 ㅋ",
	"하드는 감으로 안 됨",
	"포기하고 찍었죠?",
	"일반 모드 추천",
	"아직 무리입니다",
	"3초를 못 버티네",
	"체감 시간 자유분방",
	"눈 감고 연습하세요",
	"박자 완전히 나감"
]

const HARD_MSG_TOO_FAST: Array[String] = [
	"무서워서 눌렀죠?",
	"안 보이니 급발진 ㅋ",
	"3초를 0.5초로 셈?",
	"도망치듯 누르네",
	"겁나면 일반 하세요",
	"어둠을 못 버티네",
	"조급함 폭발 ㅋ",
	"사라지자마자 쫄았죠?",
	"10초 한참 남았음",
	"기다리는 게 겁남?"
]

const HARD_MSG_TOO_SLOW: Array[String] = [
	"11초까지 세셨죠?",
	"3초가 5초 됐나 봄",
	"시간 감각 정지 ㅋ",
	"너무 여유 부렸네",
	"12초 맞추시는 중?",
	"생각이 너무 많음",
	"늦장 부리다 땡",
	"7초 이후로 멈춤?",
	"언제 누르시려고?",
	"타이밍 다 놓침 ㅋ"
]

const HARD_MSG_DIFF_2S: Array[String] = [
	"하드여도 2초는 큼",
	"압박에 완패 ㅋ",
	"비싼 실패네요",
	"7초 보고 바로 누름?",
	"블라인드 공포증?",
	"2초 오차는 쉴드 불가",
	"하드 맛만 보고 땡",
	"감으로 때우려다 망함",
	"3초 버티기가 힘듦?",
	"민망한 하드 기록"
]

const HARD_MSG_DIFF_3S: Array[String] = [
	"가려지자마자 누름?",
	"감각 완전 실종",
	"맛보기도 전에 탈락",
	"이펙트에 놀라셨나?",
	"하드 모드 실패",
	"3초를 아예 날림",
	"7초가 끝인 줄 앎?",
	"일반 모드로 가세요",
	"겁먹고 끄셨네 ㅋ",
	"오차가 너무 큽니다"
]

const HARD_MSG_DIFF_4S: Array[String] = [
	"가려지기 전에 끝냄",
	"하드 쉴드 불가",
	"하드 켠 의미 없음",
	"일반이랑 다를 게 없음",
	"시계 안 가려졌는데?",
	"6초 하드 모드 ㅋ",
	"성급하게 광탈",
	"기다릴 생각 없었죠?",
	"패기만 좋았네요",
	"왜 하드 누르셨음?"
]

const HARD_MSG_DIFF_5S: Array[String] = [
	"7초 못 보고 광탈",
	"5초 하드 모드 ㅋ",
	"구경은 하고 누르죠",
	"반타작도 못 했네",
	"하드 켠 이유 모름",
	"절반만 채우고 땡",
	"아직 멀었습니다",
	"블라인드 구경 실패",
	"5초 만에 항복?",
	"일반부터 연습하셈"
]

const HARD_MSG_DIFF_6S: Array[String] = [
	"하드 아니고 포기 모드",
	"이지 모드 드릴까요?",
	"하드에 대한 모독",
	"사라지는 것도 못 봄",
	"4초 만에 왜 끔?",
	"버튼 잘못 누르셨죠?",
	"도전 의미가 없음",
	"그냥 막 누르신 듯",
	"7초가 그렇게 멀던가?",
	"완전 광탈 ㅋ"
]

const HARD_MSG_DIFF_7S: Array[String] = [
	"3초 만에 항복?",
	"하드 자격 박탈",
	"기다리기 싫었음?",
	"시작하자마자 껐죠?",
	"겁먹고 도망치네",
	"버튼 테스트 중?",
	"7초 오차 실화냐",
	"하드 누른 손 탓",
	"일반 모드도 무릴 듯",
	"바쁘시면 끄셔도 됨"
]

const HARD_MSG_DIFF_8S: Array[String] = [
	"패기만 넘쳤네 ㅋ",
	"맛보기도 실패",
	"잘못 터치하셨죠?",
	"2초 만에 끝내네",
	"하드 켤 때만 고수",
	"클릭 연습하세요",
	"이건 좀 심하죠 ㅋ",
	"최대 오차 도전 중?",
	"기록 세울 생각 없음",
	"놀러 오신 듯 ㅋ"
]

const HARD_MSG_DIFF_9S: Array[String] = [
	"룰 다시 읽으세요",
	"타이머를 끄세요",
	"도전 정신만 인정",
	"광클 연습하심?",
	"시작/정지 헷갈림?",
	"하드 왜 켜셨어요?",
	"역대급 광탈 축하",
	"1초도 못 버팀 ㅋ",
	"개발자도 웃고 감",
	"실수라고 해도 안 믿음"
]

# ==============================================================================
# [일반 모드] 바닥 팝업 텍스트 풀
# ==============================================================================
const NORMAL_POPUP_WIN: Array[String] = [
	"어캐했누?", "미쳤다!", "레전드", "핵 씀?",
	"찢었다!", "뽀록 인정", "성공!", "오?",
	"실화냐?", "인간이냐?", "운 다 씀", "굿!"
]

const NORMAL_POPUP_010: Array[String] = [
	"땡!", "실패임", "긁혔죠?", "어림없지",
	"표정 뻔함", "못 맞춤", "0원", "미끄러짐",
	"거의=실패", "손 떨림", "팩트임", "한계 ㅋ"
]

const NORMAL_POPUP_050: Array[String] = [
	"풉!", "감 죽음", "삐끗!", "긴장함?",
	"조급했네", "거기까지", "리듬 깨짐", "또 땡 각",
	"어설픔 ㅋ", "실력 이슈", "헛웃음", "못 치네"
]

const NORMAL_POPUP_100: Array[String] = [
	"ㅋ", "풉ㅋ", "고장남?", "연습하셈",
	"대충 누름?", "장식임?", "못 함 ㅋ", "심한데?",
	"박치 ㅋ", "눈 감음?", "오차 큼", "감 실종"
]

const NORMAL_POPUP_200: Array[String] = [
	"ㅋㅋㅋ", "뇌정지?", "딴생각함?", "급하네",
	"안 봄?", "핑 1000?", "8초 겜?", "민망함",
	"조급함", "사치임", "어림없음", "실화냐"
]

const NORMAL_POPUP_OVER: Array[String] = [
	"ㅋㅋㅋㅋ", "광클함?", "막 누름?", "잠듦?",
	"테스트 중?", "놀러 옴?", "포기함?", "저점 갱신",
	"룰 모름?", "딴 게임?", "양심 없음", "왜 누름?"
]

# ==============================================================================
# [하드 모드] 바닥 팝업 텍스트 풀
# ==============================================================================
const HARD_POPUP_WIN: Array[String] = [
	"클리어!", "신이냐?", "전설!", "찢었다!",
	"미친 감각", "진짜 했네", "원자시계", "소름!",
	"미쳤다!", "인정 ㅋ", "뽀록 굿", "역대급!"
]

const HARD_POPUP_010: Array[String] = [
	"풉ㅋㅋㅋ", "긁히죠?", "노카운트", "안 봐줌",
	"실패임", "0원", "한계 ㅋ", "한 판 더?",
	"끝에 망함", "억울함?", "그래도 땡", "밤 새셈"
]

const HARD_POPUP_050: Array[String] = [
	"떨림?", "3초의 벽", "멘탈 붕괴", "일반 가셈",
	"어설픔 ㅋ", "리듬 박살", "쫄았네", "완패",
	"착각 ㅋ", "흔들림", "급해짐", "감 죽음"
]

const HARD_POPUP_100: Array[String] = [
	"멘붕 옴?", "고무줄 3초", "감으로 찍음", "무리인 듯",
	"빨라짐 ㅋ", "연습하셈", "못 버팀", "실종 ㅋ",
	"포기함?", "막 셈 ㅋ", "건전지 끝", "박살 ㅋ"
]

const HARD_POPUP_200: Array[String] = [
	"쫄았음?", "급발진 ㅋ", "뇌정지?", "시간 증발",
	"도망침?", "겁먹음?", "망함 ㅋ", "완패 인정",
	"비싼 실패", "압박감?", "안 보임?", "늦장 ㅋ"
]

const HARD_POPUP_OVER: Array[String] = [
	"포기함?", "7초 못 봄", "광클함?", "룰 모름?",
	"패기만 ㅋ", "자격 박탈", "일반 가셈", "타이머 끄셈",
	"이지 모드?", "광탈 ㅋ", "잘못 누름?", "왜 켬?"
]

# ==============================================================================
# 외부 호출용 헬퍼 함수
# ==============================================================================
static func get_popup_pool(abs_diff_cs: int, is_win: bool, is_hard: bool) -> Array[String]:
	if is_hard:
		if is_win:
			return HARD_POPUP_WIN.duplicate()
		elif abs_diff_cs <= 10:
			return HARD_POPUP_010.duplicate()
		elif abs_diff_cs <= 50:
			return HARD_POPUP_050.duplicate()
		elif abs_diff_cs <= 100:
			return HARD_POPUP_100.duplicate()
		elif abs_diff_cs <= 200:
			return HARD_POPUP_200.duplicate()
		return HARD_POPUP_OVER.duplicate()
	else:
		if is_win:
			return NORMAL_POPUP_WIN.duplicate()
		elif abs_diff_cs <= 10:
			return NORMAL_POPUP_010.duplicate()
		elif abs_diff_cs <= 50:
			return NORMAL_POPUP_050.duplicate()
		elif abs_diff_cs <= 100:
			return NORMAL_POPUP_100.duplicate()
		elif abs_diff_cs <= 200:
			return NORMAL_POPUP_200.duplicate()
		return NORMAL_POPUP_OVER.duplicate()
		
static func get_judgment_message(diff_cs: int, is_hard: bool) -> String:
	var abs_diff: int = abs(diff_cs)
	var pool: Array[String]

	if diff_cs == 0:
		pool = HARD_MSG_WIN if is_hard else NORMAL_MSG_WIN
	elif abs_diff <= 10:
		pool = HARD_MSG_HAIRLINE if is_hard else NORMAL_MSG_HAIRLINE
	elif abs_diff <= 30:
		pool = HARD_MSG_NEAR_MISS if is_hard else NORMAL_MSG_NEAR_MISS
	elif abs_diff <= 50:
		pool = HARD_MSG_CLOSE if is_hard else NORMAL_MSG_CLOSE
	elif abs_diff <= 80:
		pool = HARD_MSG_OFF_BEAT if is_hard else NORMAL_MSG_OFF_BEAT
	elif abs_diff <= 120:
		pool = HARD_MSG_MID_FAIL if is_hard else NORMAL_MSG_MID_FAIL
	elif abs_diff < 200:
		if diff_cs < 0:
			pool = HARD_MSG_TOO_FAST if is_hard else NORMAL_MSG_TOO_FAST
		else:
			pool = HARD_MSG_TOO_SLOW if is_hard else NORMAL_MSG_TOO_SLOW
	elif abs_diff < 300:
		pool = HARD_MSG_DIFF_2S if is_hard else NORMAL_MSG_DIFF_2S
	elif abs_diff < 400:
		pool = HARD_MSG_DIFF_3S if is_hard else NORMAL_MSG_DIFF_3S
	elif abs_diff < 500:
		pool = HARD_MSG_DIFF_4S if is_hard else NORMAL_MSG_DIFF_4S
	elif abs_diff < 600:
		pool = HARD_MSG_DIFF_5S if is_hard else NORMAL_MSG_DIFF_5S
	elif abs_diff < 700:
		pool = HARD_MSG_DIFF_6S if is_hard else NORMAL_MSG_DIFF_6S
	elif abs_diff < 800:
		pool = HARD_MSG_DIFF_7S if is_hard else NORMAL_MSG_DIFF_7S
	elif abs_diff < 900:
		pool = HARD_MSG_DIFF_8S if is_hard else NORMAL_MSG_DIFF_8S
	else:
		pool = HARD_MSG_DIFF_9S if is_hard else NORMAL_MSG_DIFF_9S

	return pool.pick_random()
