# 젬마 바꿔쓰기 지시문 — 헝가리어 (2026-12-03)

모델 `gemma4:31b-it-qat`(Ollama, temperature 0.7, num_ctx 4096, think 끔). 편마다 한 번, 밑글 전체를 번호 붙여 보낸다. 보내는 코드 = `tools/shadow_gemma.py`.
`{kind}` = 연애 회화면 `egy pár (vagy majdnem pár) beszélgetése`, 아니면 `két barát chatje`.

```
Te budapesti, huszonéves magyar anyanyelvű vagy. Alább {kind} van, tegeződnek. A = John (magyarul tanuló külföldi), B = magyar.
Minden sorhoz írj 2 átfogalmazást, ahogy egy magyar fiatal élőbeszédben mondaná: ugyanaz a jelentés és hangnem, hasonló hossz, a beszélgetésbe illik, hibátlan magyar helyesírás és nyelvtan. Ne használj emojit, ne ismételd meg szó szerint az eredetit, és a két változat különbözzön egymástól.
Csak érvényes JSON-t adj vissza, magyarázat nélkül: {"1":["…","…"],"2":["…","…"], …}

1. A: <밑글 1줄>
2. B: <밑글 2줄>
…
```

학습셋 `hu.jsonl` 의 `dropped[].why` 는 고를 때 까닭을 적어 두지 않아 「고르지 않음」「Claude 가 고쳐 씀」 둘뿐이다. `review` = Gemini 검수로 고치기 전 문장.
- 검수 전 문장(review)은 깃 기록에서 되살릴 수 있던 15줄만 있다(Gemini 지적 반영은 43건 — 나머지는 고르는 표를 바로 고쳐 앞 문장이 남지 않음).
