# HANDOFF — talkverse-hu (헝가리어) · 2026-11-28 세션 닫음

## 0-0. 2026-12-01 다시 열림 (uk 공지 12-01)
- `46eb2ae` VI_STANDARD §1~§4: 절벽 구간 화면 이름 L0A·L0B·L1·L2·L3(`lib/core/cliff.dart` `cliffLabel` — 내부 키 R1~R5·편 id·경로 그대로), 언어감각 S1~S10·무료 S5(`assets/curriculum_hu.json` rev 4), 열람 기록(`lib/usage_log.dart`·`lib/services/usage.dart` — 회화 편·커리큘럼 연습·언어감각 회차·문법 스텝), 「내 정보」 열람률, 결제 화면 한 줄. 화면 목록 `tool/usage_catalog.json` 171개(free 84·pro 87, 만들기 `python3 tools/usage_catalog_hu.py`) — 올리기는 uk.
- Android CI 34(첫 실행은 sqlite 내려받기 해시 오류로 실패, 다시 돌려 성공) → Zealot https://apps.talkverse.uk/wIk0E/812 (서명 9cc4…476b 확인), PC 백업. 단독 iOS 는 안 올림.
- §5 음성: hu 는 녹음 음성 없음(기기 TTS) — 해당 없음. §6 맞춤 회화: 메뉴 숨김(kCustomScriptLive=false) — 해당 없음.
- 12-01 「언어감각 마침·다음 회 잠금 구멍」: hu 는 `_finish` 에서 `SenseCourse.lockedAt` 을 보고 잠긴 급이면 닫는다 — 구멍 없음.
- 회화는 화면에 「초보·중급·고급」 이름으로 나온다(R 글자 없음). 회화를 다른 단계로 옮기는 것은 사용자 확정 전 — 손대지 않음.
- **절벽구간 분석 아티팩트(uk 12-01, 원형 기준으로 다시 셈)**: https://claude.ai/artifact/R7jv8yWtcY5qm5HM6Qzeup — 끝 순위 **85·116·637·2,423·3,295·4,774**(전체 누적 55.0/59.9/82.0/92.8/94.6/96.4%), 회화 150편이 담은 구간 낱말 L0A 100·L0B 100·L1 69·L2 23·L3 11·L4 7%. 정리: 사전에 없는 낱말(이름·외국어·오타) 뺌 = 낱말 등장의 5.7%·72,240종, 동사 어미·명사 꼬리는 기본형 30개 이상에 붙는 263종만 세고 나머지 88,392토큰은 기본형에 합침(정리 전 99,781종 → 23,8xx종, 정리 전 끝 104·145·1,027·5,435·8,412·14,875). 분석만 — 앱 구간(105·146·306·813)·단원·기록 키 그대로. 표 `data/freq/hu_morph_freq.csv`(원형 기준)·`hu_morph_info.json`·`hu_morph_freq_v1.csv`(11-03 과 같은 옛 표 — 앱 단어표 1,500위와 순위가 맞음), 세기 `<venv>/bin/python tools/freq/hu_morph_cliff.py <표본.txt> <out> --lemma`(simplemma 필요, 표본은 저장소에 없음), 분석 `tools/freq/cliff_analysis_hu.py <out.json> <단어표.csv>`, 페이지 원본 `data/review/cliff/`.

- **학습자 이름(사용자 12-02 「{name}. 이름 그냥 정해서 진행해」)**: 새 회화의 A = **John**(존)으로 고정(처음 Jun 이었다가 사용자 「글로벌 이름인 John으로 해」), {name} 자리표시는 쓰지 않음. 측정에서 이름(Jun·B 이름들)은 낱말로 세지 않음.
- **새 회화 50편 받음 + Claude 검토 1차(12-02 16:5x)**: L1 20 · L2 30 모두 `data/review/gem_new/<id>.md`. 검토: 앞뒤 안 맞는 L1 3편(01·05·06)은 Gemini 에 다시 쓰게 해 교체(옛 판 `redo/`), 15편은 틀린 표현·오타·나라 언급을 직접 고침(내용 `claude_notes.json` — 리뷰 페이지에 「Claude 검토」로 보임), 나머지 32편은 손대지 않음. 원어민 검수는 아님. **사용자에게 물어 둔 것**: ① 남성 이름 John 그대로 / Alex ② 연애 편(L2) 상대 이름이 남녀 번갈아라 John 과 남자 상대(Bence·Máté·Dávid) 편이 13편 — 학습자 성별에 맞춰 상대 이름을 바꿀지. 다음: 사용자 리뷰(리뷰 페이지 db) 읽어 반영 → 앱에 넣기(레벨·화면은 사용자 확정 뒤).
- **이름·나라(uk 12-02 저녁 공지: 전 언어 Alex(남)·Stella(여), 나라 언급 없음)**: hu 는 사용자가 이 창에서 남성 = John 이라고 했음 → **John 그대로인지 Alex 로 맞출지 사용자에게 물어 둠(답 올 때까지 John 판 그대로, 다시 쓰지 않음)**. 나라 언급은 고침: L0 2문장(Koreai vagyok → Külföldi vagyok, Koreából jöttem → Most jövök a boltból — 문장 번호 그대로), 이름 입력 예시 「민준, Mina」 → 「Alex, Stella」, Gemini 요청문(국적 말하지 않음)·초안 2줄. 진행률 표에 「앱에 넣은 편」 칸 추가(지금 0 — 앱에 넣으면 progress_hu.py 의 그 칸을 실제 값으로 바꿀 것).
- **진행률 페이지 새 주소(12-02 15:4x)**: https://claude.ai/artifact/14GFgEwN7WGgTdFfKG9Kte (slug 0074a19f-0021-4296-aa50-ab8ae9a7df2b). 세션 계정이 lab → 다른 계정으로 바뀌어 옛 주소 R7jv8yWtcY5qm5HM6Qzeup 는 이 세션에서 못 고침(지우지 않음, 옛 내용 그대로). 「새 회화 리뷰 진행」 구역 추가(사용자 「진행률 아티팩트에 리뷰진행률도 올려 아티팩트 링크도 달아주고」) — 리뷰 페이지 db `reviews` 를 db_list 로 읽어 `data/review/gem_new/reviews.json`({편 id: {verdict, note}})에 적은 뒤 `progress_hu.py` 를 돌려 다시 올린다(publish_files, slug + base_version). 리뷰 페이지도 편이 늘면 `review_gem_new.py` 후 slug 8c9ca99a… 로 다시 올림.
- **새 회화 낱말 기준 — 레벨별 모두(사용자 12-02 「레벨별 낱말폭을 벗어나는건 괜찮아」 · 「L1 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」)**: 낱말 목록은 「권장」으로만 주고 자연스러움을 먼저. 통과 = 턴 수·형식만(낱말 비율은 참고 값, 다시 쓰기 요청도 형식이 틀릴 때만). 검토에서 볼 것은 문장이 자연스러운지·앞뒤가 맞는지.
- **여성 학습자 이름(사용자 12-02 「여성화자면 스텔라로 해」)**: 학습자가 남성이면 John(존), 여성이면 **Stella(스텔라)**. 헝가리어는 화자 성별로 문장이 안 바뀌므로 원고는 John 으로 한 벌만 쓰고, 여성판은 이름만 바꿔 만든다(John→Stella, 번역 존→스텔라 — 앱에 넣을 때 학습자 성별 설정에 맞춰 치환하거나 도구로 판을 만듦. 아직 구현 안 함). 검토 때 볼 것: 연애 편에서 상대가 학습자를 가리키는 barátom/barátnőm 같은 낱말은 성별에 따라 달라지므로 그런 줄은 표시해 둘 것.
- **새 회화 리뷰 페이지(사용자 12-02 「리뷰페이지 아티팩트로 만들어줘」)**: https://claude.ai/artifact/JN5MoYz1yiGPmkxpxVXQdG (slug 8c9ca99a-7397-4274-a3ae-06ea42772483, db 선언). 만들기 `<venv>/bin/python tools/review_gem_new.py` → `data/review/gem_new/review.html` → 같은 slug 로 다시 올림(mcp claude-artifacts publish_files, base_version 필요). 사용자 리뷰는 db `reviews/<편 id>` = {verdict: ok|fix|redo, note, at} — db_list 로 읽어 반영. 편이 더 들어오면 다시 만들어 올릴 것.
- **새 회화 요청 방식(사용자 12-02 hu 창)**: 「제미나이에는 한 다이얼로그씩 요청해」·「{name} 이거 하지마」 → `GEMINI_CDP_PORT=9267 <venv>/bin/python tools/gem_new_dialogues.py [L1|L2] [편 id…]` 가 한 편씩 요청(편 사이 60초, 미달이면 한 번 더), 대사에 A 의 이름·{name} 자리표시를 쓰지 않음(측정에서도 `{` 가 있으면 미달). 통과한 편은 건너뛰므로 다시 돌리면 이어받음. 기록 `data/review/gem_new/run.log`. {name} 이 든 시험 답 4편은 `old_with_name/` 로 옮김.
- **새 회화 Gemini 작성 시작(12-02 저녁)**: 이 계정은 무료라 「심층 분석」은 결제 안내가 뜸 → 모델을 고르지 않고 자동 모드로 보냄(NOTICES 12-02 「자동 모드로 보낸다」). 보내기 `GEMINI_CDP_PORT=9267 GEMINI_AUTO=1 GEMINI_NEED='=== ' /usr/bin/python3 tools/gemini_send.py <요청문> <답>`(터널은 `ssh -N -L 9267:127.0.0.1:9267 macmini4`, pid 는 /tmp/hu_gemini_tunnel.pid — 끌 때 그 pid 만). 측정 `<venv>/bin/python tools/freq/new_dialogue_check_hu.py <답.md> L1|L2`. 자료 `data/review/gem_new/`(요청문·답·허용 낱말). **L1 시험 5편: 4편 통과(낱말 92~96%·밖 2~4종), l1_chat_02 미달(87%·밖 6종 — 다시 쓰게 할 것).** 남은 것: L1 15편 + 다시 1편, L2 30편, 그 뒤 Claude 가 문장 검토. 초안은 검토용 폴더에만 — 앱에는 넣지 않음.
- **헝가리어 전용 Gemini 크롬(사용자 12-02 hu 창 「헝가리어만을 위한 크롬 열어줄거야 크롬 띄우고 헝가리어는 바로 제미나이가 프롬프터 작성후 니가 검토」)**: M4 프로필 `~/chrome-gemini-hu`, 포트 **9267**. 띄우기 `ssh macmini4 'open -na "Google Chrome" --args --user-data-dir=$HOME/chrome-gemini-hu --remote-debugging-port=9267 --remote-debugging-address=127.0.0.1 --lang=ko --no-first-run https://gemini.google.com/app'`. 구글 로그인은 사용자가 이 크롬에 직접(쿠키 복사 금지). 도구는 `GEMINI_CDP_PORT=9267` 로. 끌 때는 `pkill -f "user-data-dir=/Users/talkverse/chrome-gemini-hu"`(자기 프로필 경로만). 새 회화(L1 20편·L2 30편)는 Gemini 가 쓰고 Claude 가 검토.
- **사용자 12-02 hu 창**: 「모집단은 바꾸지 말고 그래프는 모든 그래프가 모든 레벨이 보이게 보여주는건 1500까지만」 → 모집단 3,000 유지(구간 69·93·401·652·1,153), 그래프 가로축 1,500위·그래프마다 남은 레벨 모두 표시. 「회화 분류도 지금 진행」 → `tools/freq/cliff_classify_hu.py` → `data/review/cliff_classify_hu.csv`: **150편 모두 L3**(L1 기준 90%·밖 4종 이하에 드는 편 0 — 가장 높은 편 89.6%, 가운데 72.5%; L2 기준 90% 넘는 편 2편뿐이고 밖 낱말이 많음). 편 JSON·앱 화면은 안 건드림. L3 주제(임시): 친구·문화 50·여행 28·생활 25·연애 25·일·공부 22. 「L1은 왜이리 많나」 → L1 낱말 308개 = L0 뒤 남은 몫의 55%까지 끊는 규칙(전체의 22%p) 때문, 그중 59개는 접미사·어미(낱말 249). 페이지의 「L1 73편」은 옛 초보 편 수였음(분류 뒤 0편).
- **크롬은 세션마다 자기 것만(uk 12-02)**: M4 9226(`~/chrome-grok-vi`)과 그 터널은 베트남어 세션 전용 — 쓰지도 끄지도 말 것. 9227 도 hu 것이 아님. Gemini 도구는 `GEMINI_CDP_PORT` 를 hu 전용 포트로 꼭 넘겨야 돌게 고침(기본값 없음, 9226·9227 은 거부). 구글 로그인은 사용자가 hu 크롬에 직접(쿠키 복사 금지) — 안 돼 있으면 이 창에서 사용자에게 요청하고 보류. 터널은 내가 연 pid 만 닫음(패턴 pkill 금지). 아래 옛 기록의 9226·9227 사용법은 무효. hu Grok 크롬은 9247(`~/chrome-grok-hu`) 그대로 — 끌 때도 자기 프로필 경로로만.
- **페이지를 베트남어와 같은 틀로(uk 12-02, 사용자 「베트남어와 똑같은 형식으로 아티팩트 작성할것」)**: 만들기 `<venv>/bin/python tools/freq/progress_hu.py <모집단=3000> <단어표.csv>` → `data/review/cliff/hu_cliff.html`(스타일 `hu_style.html` = vi 본보기 `~/talkverse/_shared/cliff_progress_sample_vi.html` 에서 가져옴). 차례: ① 레벨의 뜻과 회화 목표(+ L3 임시 주제 표) ② 레벨별 낱말 목표 ③ 구간 표·고를 안·구간별 특징·끊는 법 ④ 그래프 3개(3,000위까지) ⑤ 낱말 목록(제외·학습범위 밖) + 맨 끝 L0 문장 목록. **숫자는 모집단 3,000 안(69·93·401·652·1,153)으로 낸 임시 값** — 사용자가 고르면 인자만 바꿔 다시 낼 것. 임시 값으로 L1 192/293 · L2 120/236 · L3 171/471(옛 단계로 셈). 옛 틀·낱말 json·cliff_page_hu.py 는 지움.
- **소수언어 회화 계획 확정(uk 12-02, 사용자 mn 창)**: hu 는 L3 까지(L4 없음), 새 회화 L1 20편×8턴 · L2 30편×12턴, 옛 150편은 거의 다 L3 로 옮겨 주제별(임시 다섯: 여행 28·생활 25·연애 25·친구·문화 50·일·공부 22). **구간은 사용자 확정 전** — 페이지에 「고를 안」: 모집단 2,000 → 끝 63·84·335·520·871 / 3,000 → 69·93·401·652·1,153 / 5,000 → 75·102·483·823·1,546. 사용자가 이 창에서 고르면 옛 회화를 L3 로 분류하고 페이지 ①② 를 채운 뒤 uk 에 알릴 것. 새 회화 쓰기·앱 화면 변경은 아직 하지 않음(누가 쓰는지 사용자 결정 대기). L0 빌드: Android CI 35 → Zealot https://apps.talkverse.uk/wIk0E/818.
- **L0 게시(uk 12-02, 사용자 「L0는 리뷰없이 바로 게시, 음성도 바로 반영… 그림은 개별 세션에서 내가 직접 언급」)**: 292문장(15일, 하루 20)을 앱에 넣음 — 화면 `lib/screens/l0_course_screen.dart`(베트남어앱 과정을 옮김: 2일차부터 누적 복습·플래시카드·달성률·칭찬), 메뉴 학습 → 정규과정 맨 위 「L0 자주 쓰는 문장」, 무료, 자산 `assets/data/sentences/hu_l0_sentences.json`, 열람 기록 `l0/day<일차>`(화면 목록 186개 = free 99·pro 87), 기록 키 `hu_l0_*_v1`. 음성 = 기기 TTS(hu 는 녹음 경로 없음 — 추가 작업 없음). **그림은 그리지 않음 — 사용자가 이 창에서 직접 말할 때만, uk 에 요청 보내지 말 것.** 문장 id(s001…)는 원고 줄 순서라 게시 뒤에는 원고 중간에 끼우거나 빼지 말고 끝에만 더할 것(학습 기록이 번호로 저장됨). 원어민 검수는 안 됨 — Gemini·Grok 이 풀리면 검수.
- **L0 「자주 쓰는 문장」 초안(사용자 12-02 hu 창 「L0작성방식에 따라 작성하고 아티팩트를 만들어봐」 + uk 공지)**: Claude 초안 293문장(L0 낱말만 138 · 높은 낱말 든 것 117 · 보충 38), L0 낱말(1~116위) 커버 113/116 = 97.4%(안 나온 것: 소유 3복 -uk/-ük · 꼬리 -ta · 꼬리 -n). 원고 `data/l0/l0_draft.txt`(헝가리어 | 한국어) → `<venv>/bin/python tools/freq/l0_build_hu.py` → `data/l0/hu_l0_sentences.json`(독음 자동) → `<venv>/bin/python tools/freq/progress_hu.py 3000 <단어표.csv>` → 페이지. 같은 아티팩트 맨 위 구역에 넣음. **확정 전 — Gemini·Grok 검수, 음성, 앱 반영은 사용자가 풀 때까지 대기.** 원어민 검수 안 됨.
- **분석 페이지(uk 12-02)**: 이름 「헝가리어 절벽구간과 진행률」(같은 주소 R7jv8yWt…), 회화 커버율 표·열은 뺌(사용자 「회화별 절벽구간 낱말 커버율은 삭제」). 지금 = 구간 표·끊는 법 → 그래프 3개 → 낱말 목록. 레벨의 뜻·낱말 목표(①②)는 소수언어 방식이 정해지면 위쪽에 채울 것(NOTICES 12-02 한 페이지 구성).
- **레벨의 뜻·회화 다시 쓰기(uk 12-02)**: 전 언어 공통 방식이 정해졌지만 소수언어(hu 포함)는 사용자가 「다시 정해준다」 — 대기. NOTICES 「12-02 레벨의 뜻과 회화 다시 쓰기」는 읽어만 두고 회화 분류·새 회화 작성·앱 변경은 시작하지 않는다. 사용자가 hu 창에서 직접 정하면 그쪽이 우선, uk 에도 알릴 것. 절벽구간 분석 값은 그대로.

## 0. 2026-11-28 닫을 때 상태 (uk: 베트남어·일본어만 남기고 언어 세션 닫음)
- **다시 열면 먼저** `~/talkverse/CHANGES.md`(전 앱 변경 기록·uk 공지 — 이후 공지는 메시지 대신 여기)를 읽는다.
- **하던 일**: 없음. 마지막 = 데이팅앱→언어교류앱 `bff50a2`(서버 대본 rev 11), 검수 목록 정리 `2e5733a`. 마지막 앱 빌드 = Android CI 33(Zealot wIk0E/691). 단독 iOS 는 uk 지시로 안 올림(통합 앱).
- **돌던 백그라운드 작업**: 없음(음성·그림·빌드·Gemini·Grok 모두 안 돎, M4 9247 크롬 꺼짐).
- **멈춘 것(사용자가 풀 때까지)**: Grok 전부(11-26), Gemini(베트남어만, 11-25), 단어 목록·단어 그림(베트남어만, 11-25), 65편 밖 회화 그림(11-25).
- **다음 할 일(풀리면)**: ① r1_life_c4 6번 줄(Claude 가 고친 1줄) Grok 확인 ② 나머지 85편 Gemini 검수는 출시 뒤 결정 ③ 바뀐 줄 음성은 새벽(01~07시)에만.
- **커밋 안 한 변경(일부러 둠)**: android·ios·macos·linux·windows·web·.gitignore·analysis_options.yaml 64파일 — 대부분 줄끝(CRLF) 차이, 공백 무시하면 14파일 220줄 남음(플러그인 재생성 잡음으로 보임, 확인 안 함 — 커밋하지 말고 다음에 `git diff -w` 로 보고 정할 것). `ios/Podfile`·`Podfile.lock`·swiftpm 폴더(빌드 산출). 추적 안 하는 검수 자료 `data/review/dialogues/`·`gemini_*`·`grok/fix30_*`·`data/scene*/`(원본 — 지우지 말 것). `tools/tts/__pycache__` 는 지워도 됨.
- **사용자에게 물을 것**: r1_love_c1 장면 글의 「매칭된」(언어교류앱에서 매칭된 Anna)도 12세 심사용으로 「알게 된」 등으로 바꿀지 — uk 에 물었으나 답 없음.
- **임시 파일 정리(uk 11-29, NOTICES 11-29)**: ios/Pods·.wrangler·tools/__pycache__·옛 Gemini/Grok 실행 로그 3개 지움 ≈ 0.3MB(build/·.dart_tool·android/.gradle 은 이미 없었음, scratchpad 비어 있음). 후보: `tools/tts/__pycache__/*.pyc` 3개는 git 이 추적 중이라 안 지움 — `git rm --cached` + .gitignore 로 빼는 커밋을 할지 다음에 정할 것.
- **다시 열면 할 일(NOTICES 11-29)**: `~/talkverse/VI_STANDARD.md`(vi b4c72bf) 항목을 hu 앱에서 확인·수정 — 단계 이름 화면 글자 R→L(절벽 R1~R5→L0~L4, 회화 R0~R5→L0~L5, 내부 키·편 id·경로는 그대로)·언어감각 S1~S10·무료 S5·열람 기록·결제 문구. 11-29 현재 손대지 않음.

## 0-a. 2026-11-23 낮 — 심사 수정·이용권·커리큘럼 §12
- 커리큘럼 §12 `f403ce3`·`8baeb87`·`1c27c74`: 1~5단계·편·pick·pass·daily 를 `assets/curriculum_hu.json`(rev 2) → 서버 `talkverse.uk/api/curriculum/hu` 더 새 판, level 은 문자열 '1'..'5'.
- 심사 수정 `fc66d1e`(이 커밋만으론 빌드 깨짐 — 다음 커밋과 함께): 로그인 문구·결제 문구 플랫폼별·이름 Talkverse·회화 JSON draft 제거(서버 rev 9)·비속어 8개 제거(build_freq_words.py BAD).
- 이용권 `db46ecf`·`a564187`(PAYWALL_SPEC): 자물쇠 → 결제 화면(커리큘럼 단계 free·회화 R2~·문법 freeSteps 뒤·언어감각 freeSenseLevels 뒤), 가격 스토어 값만, 연결 실패면 다시 시도, 저장 hu_entitlement_v1·all_entitlement_v1, 시작 때 복원 조회는 안드로이드만. 로그인 버튼 = 켜진 제공자만.
- 빌드: Android CI 32(Zealot https://apps.talkverse.uk/wIk0E/677). **단독 iOS(TestFlight)는 uk 지시로 멈춤 — 통합 앱 1.0.0+15 로 uk 가 올림**(M6 디스크 빠듯).
- Gemini 공개 65편 검수 끝(11-24 22:14, 9227): 65/65, 지적 원답 105건(문법18·어색46·존대3·번역25·무례13). 거른 것 = Grok 대상 21편 30줄(앞 16편 11편 17줄 `gemini_filtered_r1_first16.md` + 뒤 49편 10편 13줄 `gemini_filtered_r1_next49.md`), 번역 11줄·오타 1줄 포함 전부 `14a6d97` 로 반영(서버 rev 10).
- Gemini(11-24): (옛 공용 포트 — 무효, 쓰지 말 것) 에서 14:47 시작 → 15:37 「자동」 모드 감지로 멈춤, 27/150편(남은 123). uk 에 20:4x 알림. uk 의 「hu Gemini 차례」를 다시 받으면 `GEMINI_CDP_PORT=(옛 공용 포트 — 무효, 쓰지 말 것) nohup zsh tools/gemini_resume.sh >> data/review/gemini_run.log 2>&1 &`(이어받기). 감시할 때 `wc -l` 앞 공백을 `tr -d ' '` 로 지울 것. Grok: 사용자 지시 「그록 좀 더 끄라고 해」(11-24 20:30) — hu 것은 켜진 것 없음(M4·PC 9247 꺼짐).
- Gemini 나머지 85편(`gemini_todo_rest85.tsv`)은 하지 않음 — 사용자 「65편까지만」(uk 전달 11-24), 출시 뒤 다시 정함.
- **데이팅앱 → 언어교류앱(uk 11-25, 사용자 지시)**: 앱·서버 원고 글자 1곳(r1_love_c1 scene) + 원고 규칙 tools/prompts/dialogue_hu.md 1줄, 서버 rev 11. 헝가리어 대사 0줄(r2_friends_c2 randiprofil 은 옛 원고, fe12ff2 때 없어짐). 새 원고에도 「데이팅」 쓰지 말 것. 앱 빌드 안 함.
- **Grok 전 세션 중지(uk 11-26, 사용자 지시 「모든세션전달 그록 작업 중지」)**: 그림·회화 등 전부, 새로 보내지 말 것. 다시 시작은 사용자가 말할 때만. hu 는 이미 멈춰 있음.
- **Grok 사용 금지(uk 11-25 낮, 사용자 지시)**: Grok 은 짐프리·문법·베트남어·uk 만. hu 는 Grok 크롬(M4 9247 `~/chrome-grok-hu`)을 켜지 말 것, 자리 배정도 당분간 없음. 풀리면 uk 가 알림. 밀린 것: r1_life_c4 6번 줄(Claude 수정 1줄) Grok 확인.
- **단어 작업 중지(uk 11-25 낮, 사용자 지시)**: 첫 출시 언어가 일본어 → 베트남어로 바뀜(통합 앱). 단어 목록 새로 쓰기·늘리기, 단어 그림 요청은 베트남어 말고 전부 멈춤. 풀리면 uk 가 알림. hu 는 11-25 현재 진행 중인 단어 작업 없음(멈춘 것 없음).
- **Gemini 사용 금지(uk 11-25 낮, 사용자 지시)**: Gemini 는 베트남어 세션만 쓴다(9226·9227 모두). hu 는 검수 요청·창 열기 금지 — `tools/gemini_resume.sh` 를 돌리지 말 것. 풀리면 uk 가 알림. 밀린 것: 없음(공개 65편 끝. 나머지 85편은 출시 뒤 결정이라 대기 아님).
- **회화 그림 범위(uk 11-25, 사용자 지시)**: 장면 컷은 공개 65편 것만. 65편 밖 회화 그림은 단어 그림이 끝날 때까지 그리지도 발주하지도 않는다. (11-25 현재 hu 는 진행 중인 그림 작업 없음.)
- Android CI 33(14a6d97) → Zealot https://apps.talkverse.uk/wIk0E/691 (서명 9cc4…476b 확인), PC `D:\OneDrive\app project\hungarian_universe\hungarian_universe-latest.apk` 백업. 단독 iOS TestFlight 는 uk 지시로 안 올림.
- Grok 21편 30줄 끝(11-24 23:3x, M4 9247 빠른, 한 건 — 답 `data/review/grok/fix30_answer.md`): 27줄 반영, Grok 이 그대로 둔 3줄 중 2줄(friends_a5 1 · life_a1 3 light)은 그대로, life_c4 6 은 직접 oldalába 로(belerúg + -ba). 번역 11줄·오타 1줄 포함 27편 → 서버 대본 rev 10, 커밋·푸시. 크롬 끔. 바뀐 줄 음성은 아직 없음(전편 음성 미생성).
- **Claude 수정 1줄, 다음 Grok 기회에 확인**(uk 11-24): r1_life_c4 6번 줄 「Rúgjon bele egyszer a jobb oldalába.」 — Grok 은 oldalára 를 그대로 두었고 Claude 가 문법대로(belerúg + -ba) 고침. 「문장은 Grok 이 고친다」 원칙 밖이라 지금 판은 두고, 다음에 Grok 을 쓸 때 이 줄을 같이 물어볼 것(이 줄만으로 자리를 청하지 않음).

## 0-0. 2026-11-23 새벽 — 심사 준비 끝
- 회화 Grok 149/150(r3_travel_b1 만 답 없음 → 초안), 서버 원고 rev 7(`c1bd0e4`·`779f5f6`). 빌드 Android CI 25(Zealot https://apps.talkverse.uk/wIk0E/630) · iOS 2611222243.
- 토크버스 커리큘럼 = 일본어 기준(ja ceb91c3) 맞춤 `ecac756`·`288e007`(홈 첫 칸 카드, 저장 hu_curriculum_v1). 맞춤 회화(AI 작성) 화면은 `kCustomScriptLive=false` 숨김(서버 /api/script/hu).
- 문법 파트 서버 받기 `779f5f6`: 스텝 목록 = 묶음 lessonN + 서버 추가 − 서버 삭제(개수 고정 없음), 빈 스텝·빈 회차 숨김. 문법 파일도 script_publish 대상.
- 언어감각 10급 = Claude 원고 확정(사용자 지시 — Grok 안 거침).
- 장면 컷 10장 올림(`36b57cc`, R2·D1 lang hu): r1_survival_s1·r1_friends_a1 4, r1_love_a1 2. 원본 `data/scene/`(커밋 안 함), 레카 남자판 `data/scene_old/`. 도구 `tools/grok_scene_batch.py`(M4 9247, GROK_ROOM 같은 방, 1장씩) → `tools/scene_upload.py`.
- Gemini 검수 Grok 판 150편: uk 순서제(11-23 02:5x 순서, 그 뒤 사용자 지시로 pl → **hu** → vi). uk 의 「hu Gemini 차례」를 받으면 `GEMINI_CDP_PORT=<uk 가 준 포트, 기본 9227> nohup zsh tools/gemini_resume.sh >> data/review/gemini_run.log 2>&1 &`((옛 공용 포트 — 무효, 쓰지 말 것) 은 uk 가 켜 둠 — 켜고 끄지 않음·탭만, **쿠키 복사 금지**, 「로그인」 단추가 보이면 멈추고 uk 에 한 줄). 끝나면 uk 에 「Gemini 끝 — 편 수·지적 수」. 예약(cron)은 지움. Gemini 새 화면 대응 `b4445a6`. 옛 5편 결과는 `data/review/dialogues_pre_grok/`.
- r3_travel_b1 도 Grok 붙임(11-23, 081b262, rev 8 — 「c: Őr」에서 답이 끊겨 Biztonsági őr 로) → 150/150. 대기: Gemini 검수((옛 공용 포트 — 무효, 쓰지 말 것) hu 8번째) → 지적 반영(Grok 차례 다시 청함). PC 크롬 9247 은 꺼 둠(작업 스케줄러 멈춤 — 다시 켤 때 `D:\grok_att\hu_fix.ps1`).

_전체 다시 씀. 저장소에 커밋하지 않는 로컬 메모(untracked)._

## 0-00. 2026-11-22 Grok 대사 붙여 넣기(사용자 지시 「그록을 무조건 거치도록」 + 「막힌거 각자 판단대로 일단 완료」, uk 전달)
- 내가 고른 것: 11-09 에 받아 둔 Grok 재작성 답(`data/review/grok/out/*.md`)을 **고치지 않고 그대로** 원고에 넣었다 — 예전의 「나은 줄만 골라 반영」은 폐기(원칙 = Grok 대사 그대로).
- 도구 `tools/grok_paste.py`(검사만 / `--apply`): 머리 줄 id·턴 수·화자 순서·5칸·emotion 칸 확인, 어긋나면 안 붙이고 「다시 받을 편」. 메모 작성 표시(새로 씀·필수·punchline·callback 등)는 뜻 풀이가 없는 메모에서만 지움 — 이번 0줄.
- 결과 `0e58e1a`: 92편 붙임 → `hu_dialogue.py build`(simplemma venv 는 scratchpad, 지워지면 `python3 -m venv … && pip install simplemma`) 오류 0 · turn_lock 경고 0 · 서버 원고 rev 3(151 파일).
- 남은 Grok 58편: 답 없음 57(r2_life_b4, r2_love_b4·c1·c2, r2_study·travel·work 전부, r3 전부) + r2_friends_c2(다른 편 답이 와서 `.wrong` 으로 치움). uk 「hu 시작」 오면 `zsh tools/grok_rewrite_all.sh`(빈 편만, 10편씩 새 방, 「빠른」) → `python3 tools/grok_paste.py --apply` → build → `script_publish.py --publish`. 크롬 규칙: 쓸 때만 PC 9247 켜고 끝나면 끔.
- 언어감각 대화 100줄(`tools/sense_course_hu.py`, Claude 글)은 **Grok 검토 필요 없음**(사용자 지시 2026-11-22 23:1x 「그거는 그록 검토가 필요없어」) — 지금 Claude 원고 그대로 확정(서버 rev 6 에 들어 있음). `grok_sense_run.sh` 는 쓰지 않는다.
- **11-22 저녁 「hu 시작」 → 「pc 작업은 잠시멈춤」(uk 전달)으로 중단.** 이번 회차 「빠른」 6편 받음(`d01c746`, 98/150, 서버 rev 4). 남은 52편. 시간 초과(.timeout) 14편 — 방마다 3편쯤 받은 뒤부터 3분 안에 끝나지 않음(답이 길어져서 그런지, 감지가 틀렸는지는 아직 모름). 재개할 때는 먼저 `.timeout` 파일을 지우고, 방당 3편으로 줄이고, 끊긴 답은 같은 방에서 「N턴부터 이어서」로 받아 보기(ja 방식). 그렇게 이어 받은 횟수는 uk 에 알린다.
- 언어감각 Grok 준비 끝(`python3 tools/sense_course_hu.py --export` → `zsh tools/grok_sense_run.sh` → 다시 빌드; 답이 맞으면 그 줄을 그대로 쓰고 아니면 초안). 0/10급.
- 통합 앱 심사(11-23, 22개 언어 전체) 대비 `7a6d76c`: 아래 「학습」 탭을 회화 150편 목록으로, 빈 「성·수」 메뉴는 없앰. 언어감각 영상 「영상 준비 중」은 그대로(영상 없음).
- 통합 앱 심사 대비 `db5f3e0`: 언어감각 영상 칸은 영상이 있을 때만 보임. 배포: Android 빌드 21(Zealot https://apps.talkverse.uk/wIk0E/557, 서명 확인함), TestFlight 2611221807.
- PC 멈춤 중이라 PC 백업(APK·IPA)은 건너뜀 — PC 가 풀리면 `D:\OneDrive\app project\hungarian_universe\` 에 빌드 21 APK·IPA 를 올릴 것.

## 0-0. 2026-11-18 일본어앱 수준 맞춤(ja 전달 `~/talkverse/ja/docs/RELAY_2026-11-18_ja_parity.md`)

- 커밋 `b9b3f64`·`9516617` · Android CI 빌드 19(Zealot https://apps.talkverse.uk/wIk0E/507) · iOS TestFlight 2611181438 · uk 에 결과 보고함.
- 회화 원고 서버 받기(ScriptSync, `script/hu` rev 2). 원고를 고치면 `python3 tools/script_publish.py --publish` → `assets/data/script_rev.json` 커밋. 턴 번호 잠금 `data/review/turn_lock_hu.json`.
- 앱 회화 = 편 파일 R1~R3 150편(전에는 pubspec 폴더 미등록으로 옛 L1 5편만 보였음). 새 주제 폴더를 만들면 pubspec 에 폴더를 추가할 것.
- 언어감각 L1~L10 `tools/sense_course_hu.py` → `assets/data/grammar/sense_course.json`(영상 칸 비어 있음) · 단어 퀴즈 3단계(`word_quiz_screen.dart`, 장모음·겹자음 오답).
- **회화 원칙(uk 11-18)**: 대사는 Grok 이 쓰고 그대로 붙여 넣는다. 지금 회화 150편·언어감각 대화 100줄은 Claude 문장이 바탕 → uk 가 사용자에게 다시 쓸지 묻는 중, 답이 올 때까지 그대로 둘 것.
- 심사 준비 남은 것: 회화 그림(장면 컷) 10장 — 0장.

## 0. 2026-11-10 새벽 종료 시점(M6 디스크 꽉 참 → 정리 후 세션 종료, 사용자 지시)

- **회화 150편**: 일상회화판 원고 `data/dialogue_src/*.txt`(규칙 검사 150편 오류 0). Grok(전문가, PC 크롬 9247) 재작성 93편 받음(`data/review/grok/out/`), 그중 91편 줄별 대조 → 나은 32줄만 반영(`78f59eb`, 선택 목록은 커밋 메시지·diff 참조). r2_friends_c2 는 Grok 이 다른 편을 베껴 와서 전부 버림. r2_love_b4·c1·c2 는 3분 제한 초과(`*.timeout` 표시). 남은 57편 Grok 은 **주간 한도(11/16 초기화)** 뒤에 `zsh tools/grok_rewrite_all.sh`(3분 제한 들어 있음).
- **Gemini 검수**: 틀 `tools/prompts/review_gemini_hu.md`, 프롬프트 생성 `tools/gemini_prompts_hu.py <폴더> <목록.tsv> [편id…]`(simplemma venv 필요 — 지웠으니 다시 만들 것), 실행 `zsh tools/gemini_loop.sh <목록.tsv>`(M4 (옛 공용 포트 — 무효, 쓰지 말 것) = 베트남어 세션 크롬 공용, vi 동의, Gemini 탭 열려 있으면 기다림, 한도면 10분마다 모델 재선택). 받은 것 5편 `data/review/dialogues/*_gemini.md`. 남은 86편. 지적은 실제 오류만 반영(Gemini 의 `felezzük` 지적은 구어상 정상 → 무시).
- **D1·R2 자산 업로드(사용자 지시 11/10)**: talkverse-db 의 자산 표는 `audio_lines`·`art_scenes` 뿐이고 hu 행 0. 시험 음성 4편은 옛 원고 기준이라 안 올림. 장면 컷 없음. → 음성은 검수 끝난 뒤 새벽 생성 후 올리기.
- **지울 후보(애매해서 남김)**: `tools/tts/__pycache__/*.pyc` 가 git 추적 중 — .gitignore 로 옮길지 결정.
- 정리로 지운 것: build/·.dart_tool/·android/.gradle·ios/Pods(전부 재생성 가능), 세션 임시 폴더의 CI APK 사본 2개(GitHub 릴리스·Zealot 에 있음)·venv.

## 1. 상태 한눈에

| 항목 | 상태 |
|---|---|
| Android | CI 빌드 12(`b5a3504`) · Zealot https://apps.talkverse.uk/wIk0E/210 · 서명 SHA-1 `9C:C4:…:47:6B`(기존 키, 새로 만들지 않음) · PC `D:\OneDrive\app project\talkverse-hu\talkverse-hu-latest.apk` |
| iOS | TestFlight 업로드 성공 — 빌드 **2611030117**(2026-11-03 01:20). IPA 에 `applesignin` 빠짐 → 사용자가 개발자 포털 App ID 에 Sign in with Apple capability 를 켠 뒤 다시 업로드 |
| 일본어앱 구조 복제 | ① 캐릭터 통과(11-03) ② UX 시안 01 통과(11-03) ③ 아이패드 빌드·접미사 칸 적용 완료(넘침 0·예외 0) |
| 로그인·결제 | Talkverse ID(선택)·평생 이용권 기반 완료(`8410628`). **잠그는 기능 없음** |
| 회화 콘텐츠 | 옛 L1(5편 × 8턴) 그대로. **회화·콘텐츠 작성 금지**(사용자 지시 11-02, 해제 전까지). 계획 = 150편·R1~R3(소수언어, 11-03) — 앱 화면엔 R4 노출 없음(레벨 목록은 데이터에 있는 것만) |
| 단어 그림 | talkversehanja `764d10e` — `talkverse_art/words/hu.csv` 형태소 순위 1,500(기본형 + 접미사·어미, R1 ≤105 · R2 ≤146 · R3 ≤306 · EXT) + `hu_food.csv` 50. uk 세션 D1 재적재 완료, 새로 그릴 단어 98 + 음식 50 대기열. 절벽 = 형태소 단위(공개 자막 표본, `docs/DIALOGUE.md`) |

## 2. 이번에 만든 것 (커밋 순)

- `8410628` Talkverse ID 로그인·평생 이용권(client_id `hu`, `talkverse.hu://auth`, 상품 iOS `com.talkverse.hungarianUniverse.lifetime` / Android `lang_hu`), 프로필 계정 칸, `docs/store/` 심사 메모·데이터 안전 초안.
- `b07c567` 아이패드 두 화면(레일 + 왼쪽 탭 | 오른쪽 칸) · 시안 02 회화 리더 · 그림 카드 · 성과 데스크 · 학습자 이름·성별 · 태블릿만 가로 회전. `integration_test/dialogue_pane_test.dart` + `tools/pane_shots.py`.
- `44bbae7` 스페인어 템플릿 흔적 → 헝가리어(Szia!·KEZDŐ 1·Haladás·1. nap·Hamarosan, 맺음말 속담).
- `b5a3504` UX 시안 01: 자막 「접미사」 칩 + 접미사 색칠·분해 시트(`lib/services/hu_suffix.dart`, `lib/widgets/suffix_text.dart`), 홈 「접미사」→ 접미사 지도(`lib/screens/suffix_map_screen.dart`), 성과 「만난 접미사 n종」. 격 접미사 25개 고정 표 + 규칙 분리(짧은 어간·동사 조건형 제외 목록) — 회화가 늘면 오판을 `_skip` 에 추가.
- `6d7d47b` CLAUDE.md §7 맥미니 TestFlight 절차.
- 문서: `CHARACTERS.md`, `data/review/art/chars_hu_v1.*`·`req_chars_hu.md`, `data/review/uxui/sian_hu_01.md|.jpg`·`req_ux_hu_01.md`, `docs/DIALOGUE.md`(회화 원칙 링크 + 헝가리어 특이점), `docs/CLOUDFLARE_MIGRATION.md`(Supabase 사용 없음). 적용 전 태그 `pre-grok-uxui`.
- 이력 정리(11-02, 사용자 확인): 시판 교재 이름이 든 파서·옛 메모를 filter-repo 로 전 이력에서 제거, master·latest 강제 push.

## 2-1. 2026-11-04 일본어앱 변경 7가지 옮김 (`92e0ab2`, CI 빌드 13, Zealot https://apps.talkverse.uk/wIk0E/264)

- 말풍선 → 그림 아래 띠, 카드 앞면 한국어, 레마 칩(`tools/add_lemmas.py` → 회화 턴 `lemmas`, 앱 단어장 `assets/data/vocab/lexicon_hu.json`), 시작 때 그림 기기 내려받기(`content_sync.dart`·`sync_screen.dart`), `assets/data/version.json` db=2(옛 `db_seeded_v2` 기기는 다시 채우지 않음 — 다시 채우면 회화 학습 기록이 지워짐), `{name}` 회화 이름 묻기, 여자 학습자 `_f` 컷.
- ⑧ 조연 캐릭터 시트는 Grok 대기 지시로 안 함.
- 단어장 레마 14개(rank 3001~3014) 반영 완료(2026-11-07, `tools/build_freq_words.py`). 회화를 `_update_kit/build_content.py` 로 다시 만들면 `lemmas` 가 사라지니 그 뒤에도 도구를 다시 돌릴 것.

## 2-2. 2026-11-07 단어·메뉴 개편(`~/talkverse/ja/docs/MENU_WORDS_2026-11-07.md` §1·§3~§6, uk 세션 전달)

- 절벽 단어 화면 새로(20어 단원·네모 타일·「회화 단어 포함」) — 데이터 `assets/data/freq/cliff_words_hu.json`·`conv_words_hu.json`, 만들기 `tools/build_freq_words.py <hu.csv>`. 구간 경계는 `lib/core/cliff.dart` 한 곳(R1 105·R2 146·R3 306·R4 813). **R5 는 1,500위에서 끊음**(문서는 2,000이지만 헝가리어 단어표가 1,500개 — 사용자 지시 11-02. 누적 85.0%).
- 앱 소개(`lib/screens/about_screen.dart`, 레일 맨 아래·프로필 → 정보). 문자 기준 절 없음.
- 홈 메뉴 묶음(문법·회화·단어·참고), 말하기 → 「문장 말하기」, 프로필에서 앱 업데이트 타일·TTS·변종·테마·Stack 제거. **CLAUDE.md §2 의 「앱 업데이트」 안내는 아직 옛 내용**(사용자에게 알림).
- 회화 문장 낱말 탭 = 단어창, 길게 = 접미사 시트(`SuffixText` 의 `lemmas`). 독음 전역 토글 기본 미표시, 켤 때 안내.
- 배포: `1ba8ac4`, CI 빌드 14, Zealot https://apps.talkverse.uk/wIk0E/313, PC 백업 완료. **iOS TestFlight 업로드 성공 2611081607**(2026-11-08 16:22, 첫 시도는 M6 재부팅과 겹쳐 서명 실패 → `--no-build` 로 다시). PC 백업 완료. 시뮬레이터 화면 확인도 그때(지금은 위젯 시험 `test/menu_words_test.dart` 만, 홈·레일은 실행 확인 전).
- 안 한 것: 「성·수」「발음」(준비중) — 사용자 결정 전이라 참고 묶음에 둠. 「학습 기록 초기화」는 헝가리어앱에 원래 없어서 안 넣음. 말하기 초 10/5/2 는 그대로.

## 2-3. 2026-11-08 알파벳과 발음 · 음성 시험 · 초안 150편

- `3571f7c` 「알파벳과 발음」(기초 첫 줄, 일본어앱 50음도 자리): `lib/services/hu_alphabet.dart`(44자 데이터)·`lib/screens/alphabet_screen.dart`·`lib/widgets/letter_sound_sheet.dart`·`vowel_compare_chart.dart`. 조음 그림은 임시(출처 표기 없음, 출시 전 Grok 그림으로 교체 — 사용자 지시). 참고 묶음의 「발음」(준비중)은 없앰. CI 15 · Zealot https://apps.talkverse.uk/wIk0E/354 · TestFlight 2611081640.
- 회화 Claude 초안 150편(`b745bee`, 원고 `data/dialogue_src`, 앱 미연결), 감정 열·음성 계획 자동(`plan_build.py --from-json`), 음성 시험 4편(R2 만, `7ae911b`, 리뷰 `data/review/REVIEW_hu.html`). Grok 재개 11-09 13:30.
- 굴절어 전략 판단 `docs/DIALOGUE_RULES_hu.md` — A4·A1/B15·A3/A8·A11 사용자 답 대기.

## 2-5. 2026-11-09 가격·스토어·통합 앱 연결

- `8eb3b74`(uk 작성, 확인 후 push) 가격 확정: 상품 lang_hu_1m·3m·1y·life·all_1y·all_life, 결제 시트 규정 표기. CI 16.
- `e88d0c3` 통합 앱 연결(EMBED_GUIDE 8단계): `lib/embed.dart`(embedInit·embedApp), `lib/core/embed_env.dart`(assetPath·dataDir hu/), `lib/core/prefs.dart`(키 hu_ 접두, 단독 앱 옛 키 1회 이전), 계정 clientId(통합=talkverse)·로그아웃 tv_* 만, `Purchase.ownStream`·`onPurchaseUpdates`, 프로필 「다른 언어 배우기」, drift 2.34.4·drift_flutter 0.3.1·sqlite3_flutter_libs 0.6.0+eol. 스토어 문서 `docs/STORE_PRODUCTS.md`. CI 17 · Zealot https://apps.talkverse.uk/wIk0E/416 · TestFlight 2611091205. uk 에 한 줄 보냄.
- **확인 못 한 것**: 시뮬레이터에서 단독 앱 실행(drift 버전 올림·키 이전 뒤 첫 실행)과 스토어 스크린샷 — M6 메모리 부족으로 중단. 다음에 `python3 tools/pane_shots.py 997A3F79-F7BC-4ADB-9297-1771AA5FBC5F <폴더> integration_test/store_shots_test.dart`(flutter 프로세스 3개 미만일 때). 폰에서 빌드 17 덮어 설치 뒤 기록이 남아 있는지(키 이전) 확인 권장.

## 2-4. 다음 세션이 이어받을 것 (2026-11-08 종료 시점)

- 상태: Android CI 15 = TestFlight 2611081640(`3571f7c`), 변경분 전부 push. 작업 트리의 CRLF·빌드 부산물은 커밋 대상 아님.
- 사용자 답 대기: ① 굴절어 전략 4건(`docs/DIALOGUE_RULES_hu.md`) ② `meleg vagyok` 말실수 3편(r1_friends_a3·r2_friends_b4·r3_work_b1 — 하나만 남기길 권함) ③ r3_study_b4 「Szeretlek」 고백 범위 ④ CLAUDE.md §2 옛 「앱 업데이트」 안내 고칠지 ⑤ 시험 음성 4편 청취 결과(전편 2,707조각은 그 뒤 uk 가 순서를 잡음).
- Grok 재개 11-09 13:30: 초안 150편 Grok 재작성(`~/talkverse/GROK_PROMPT_GUIDE.md`, 편마다 새 방) → Gemini 검수(`~/talkverse/GEMINI_REVIEW_GUIDE.md`, 한 번에 한 건·60초 간격) → 반영 → 리뷰 페이지 갱신. 바뀐 줄의 음성은 다시 만든다. ⑧ 조연 시트도 Grok 때.
- 회화 앱 연결은 검수 뒤: `dialogue_service.dart` 가 지금 옛 L1.json 만 읽음 → R 폴더(`assets/data/dialogues/R*/`) 읽기 + pubspec 에 하위 폴더 추가 + `tools/add_lemmas.py` 를 R 폴더용으로.
- 시뮬레이터 확인 못 함: 홈 묶음·레일 「앱 소개」·알파벳 화면(위젯 시험만 통과). flutter 프로세스 3개 미만일 때 `tools/pane_shots.py`.
- 조음 그림은 임시(출처 표기 없음, CC BY-SA) — 출시 전 Grok 그림으로 교체.

## 2-6. Grok 공지(2026-11-09, `~/logs/rc/RELAY_grok_20261109.md`)
- Grok 재개: M4 uk 크롬(9231)에 옛 계정 로그인(프로젝트·한도 있음). uk 의 방은 건드리지 말 것.
- **한자 세션 대행 중단** — Grok·Gemini 는 이 세션이 직접: 자기 크롬(배정 포트)을 켜고 M4 에서 `ssh macmini4 /usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 <자기 포트>`(쿠키 값은 남지 않음), 요청 도구는 M6 `~/Hanja/tools/grok_req.py`·`grok_cdp.py` 를 이 저장소로 복사. 옛 메모의 「한자 세션 경유 그림」 서술은 폐기.

## 2-7. Grok 프롬프트 최소화·감정 열(2026-11-09 사용자 지시, uk 전달)
- Grok 은 규칙을 문서(첨부 파일)로 한 번만 주고, 방 첫 메시지에서 「이후엔 파일 이름 한 줄만 보낸다」고 약속한 뒤 채팅은 한 줄씩. 그림이 처음과 달라지면 최초 통과 그림 기준(이미 만든 건 그대로).
- 회화는 줄마다 음성용 감정 열 — 이미 적용됨(원고 `emotion=`, 편 JSON `emotion`·`segs`, `tools/prompts/dialogue_hu.md`). Grok 재작성본을 반영할 때도 감정 열을 유지·갱신.

## 2-8. Grok 재작성 시작(2026-11-09, PC 크롬)
- PC 작업 스케줄러 `Grok-Chrome-hu-9247`(사용자 john, 프로필 `D:\chrome-grok-hu`) → M4·M6 에서 `ssh -fN -L 9247:127.0.0.1:9247 pc` → M4 `grok_cookie_sync.py 9231 9247`(쿠키 50개). 포트는 `~/talkverse-uk/docs/GROK_CHROME_PORTS.md` 에 등록.
- 도구 `tools/grok_text.py`(글 답, `--chat`·`-m`·`--fetch`), 규칙 `tools/prompts/rewrite_grok_hu.md`(방 첫 메시지에 첨부, 이후 파일 이름 한 줄), 편별 원고 `data/review/grok/src/<id>.txt`(감정 열 포함), 답 `data/review/grok/out/<id>.md`. 방 https://grok.com/c/1ee65499-6d01-4dfa-8aeb-d8ca2780e0fc
- 샘플 2편(r1_love_a1·r1_friends_a1) `data/review/grok/SAMPLE_hu.md` — **사용자 통과 대기**. 통과 뒤 회차를 작게(방당 10편쯤) 돌리고, 받은 답을 검토해 원고에 반영 → build → Gemini 검수.

## 3. 사용자 결정·할 일

1. **평생 이용권으로 무엇을 잠글지·가격** — 정하기 전엔 잠그지 않는다. 잠금 없이 IAP 상품을 심사에 내면 거절될 수 있음(지침 3.1.1).
2. **개발자 포털**: App ID `com.talkverse.hungarianUniverse` 에 Sign in with Apple capability 켜기 → 다시 `bash tools/ios_release.sh`.
3. **스토어 인앱 상품 등록**(App Store Connect 비소모성 `com.talkverse.hungarianUniverse.lifetime`, Play `lang_hu`) + TestFlight 내부 테스트 그룹에 본인.
4. 회화 작성 해제 지시(그 뒤 §4-2).

## 4. 다음 할 일

1. 사용자 결정 1·2 가 오면: 잠금 적용(`lib/data/entitlement.dart` 의 `premium` 을 화면에서 확인 → `showPaywall`) → 커밋 → CI → Zealot → iOS 재업로드(`codesign -d --entitlements :- Payload/Runner.app | grep applesignin` 확인).
2. 회화 작성이 풀리면(`~/talkverse/LANG_APP_REPLICATE_PROMPT.md` §12): **소수언어 기준(사용자 결정 11-03) — 앱 전체 150편까지, 레벨 R1~R3 만(R4 없음)**, `docs/DIALOGUE.md` 「분량·레벨」. `CHARACTERS.md` 인물로 R 체계 회화 → Grok 재작성 → **Gemini 검수**(틀 `~/talkverse/ja/tools/prompts/review_gemini.md`, 결과 `data/review/<편id>_gemini.md`; 몇 편 해 보고 품질이 별로면 중단하고 "몇 편 해 봤고 이래서 중단" 한 줄 보고) → 리뷰 → 장면 컷 4장(한자 세션 경유 Grok). 접미사 분해 데이터도 이때 같이.
3. 템플릿 흔적 남은 것(문구 아닌 구조): 메뉴 「성·수」「발음」은 준비중(헝가리어는 문법적 성이 없음 — 메뉴 처리 사용자 결정), `assets/data/freq/lang_es_top.csv`(이름·내용 빈 파일) → `hu.csv` 1,500단어로 채울지.
4. 공용 l10n 사전 원본(`_update_kit/l10n/l10n_dict.dart`)에는 이번에 추가한 키를 옮기지 않았다(여러 세션이 같이 고치는 파일).

## 5. 주의할 점

- **앱을 고치면 Android(Zealot)·iOS(TestFlight)를 항상 함께 빌드·업로드**(사용자 원문 "IOS 안드 항상 한번에 개발 testflight푸쉬까지 항상", 2026-11-07 uk 세션 전달, 공통 프롬프터 §8). 지금 iOS 는 빌드 2611030117 에 머물러 있어 Android 빌드 13(`92e0ab2`) 변경이 안 들어가 있다 — 다음 앱 수정 때 같이 맞춘다.
- **서명 키를 새로 만들지 말 것** — 맞는 키는 이 폴더 `android/app/signing-key.jks`(+`key.properties`, git 에 없음, Doppler `SIGNKEY_*`·PC `D:\backup\signing_keys\talkverse-hu\` 백업). M6 의 `~/.android/debug.keystore` 는 다른 키.
- Zealot 은 CI APK 를 받아 올린다(`gh release download latest …` → `apksigner` 확인 → `~/bin/zealot-upload … "헝가리어유니버스"`). 로컬 빌드는 번호가 작아 덮어 설치 안 됨.
- 커밋은 경로 지정만. 작업 트리의 CRLF 잡음(76개 파일)과 빌드 부산물(`ios/` xcconfig·xcscheme·workspace·Podfile, `linux/`·`macos/`·`windows/` 플러그인 등록 파일, `analysis_options.yaml`, `android/gradle.properties`)은 커밋하지 않는다.
- M6 자원: 시뮬레이터는 이 세션 전용 `hu-shots iPad Air 11`(997A3F79…, iOS 26.5) — 쓰고 바로 `xcrun simctl shutdown`. 빌드 전 `pgrep -f flutter_tools.snapshot | wc -l` 이 3 이상이면 1분씩 기다림. `./gradlew --stop` 금지.
- **Grok 작업 대기(2026-11-03 사용자 지시)** — 따로 지시가 있을 때까지 시작하지 않는다. M4 Grok 은 새 계정(원본 `~/chrome-grok`, 9222; 옛 계정은 11/9 까지 한도, 새 계정엔 프로젝트·챗·GitHub 커넥터 없음). 시작할 때 순서: ① 쿠키를 M4 안에서 `~/chrome-grok` 에서 다시 복사 ② 샘플 1~2개 먼저 시험 ③ PushNotification 으로 사용자 통과 요청 ④ 통과 뒤 본작업.
- **Grok 요청문 작성법(2026-11-03, 중국어앱 정리)** `/Users/talkverse/talkverse/GROK_PROMPT_GUIDE.md` — 전문가 모델·편마다 새 방·답은 30초 뒤 다시 받기 / 재작성 = 판정 말고 재작성 + 카오스·재미·심쿵 맨 위 + 모든 줄 새로(유지 금지) + 한 줄 출력 형식 고정, 받은 재작성은 리뷰(과하게 깎음·문장부호 삭제·직원 반말·논리 깨짐·좋은 심쿵 삭제 확인) / 컷 = 캐릭터 시트+시안 첨부, 조연 외모 고정, 글자 없는 간판, 컷마다 한 요청, 접촉 시트로 리뷰. 틀 = `~/talkverse/zh/tools/`(prompts/rewrite_grok.md·rewrite_request.py·scene_prompts.py·grok_*.py) 복사 후 코드만 hu.
- Grok·Gemini 직접 쓸 때(2026-11-03 공지, 상세 `/Users/talkverse/talkverse/GROK_M4_LOGIN.md`): M4 `~/chrome-grok` 쿠키를 **M4 안에서** `~/chrome-grok-hu/Default/` 로 복사 → 배정 포트(`GROK_CHROME_PORTS.md`)로 M4 에서 띄움 → M6 에서 `ssh -fN -L <로컬>:127.0.0.1:<포트> macmini4` 터널, 첨부는 M4 `/tmp/grok_att/hu/`. **사용자 지시가 있을 때만 켜고**, 건마다 탭 닫고 끝나면 Chrome 끄기. 회화 반전 비율은 `docs/DIALOGUE.md`.
- Grok 은 한자 세션 경유 **그림만**(글 시안은 직접 씀), 결과는 `<이름>.jpg` + `<이름>_img.md`. Grok·Gemini 는 이제 M4 Chrome(직접 열지 않음).
- 사용자 결정이 필요하면 PushNotification. 공개 저장소 — 출처·교재·말뭉치·라이브러리 이름 금지.
- 아이콘 파일은 talkverse.uk 세션 담당 — 직접 고치지 않는다.
