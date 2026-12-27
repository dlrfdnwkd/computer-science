# HTTP 핵심: 메서드, 헤더, 캐시

> **한 줄 요약**: HTTP는 요청 하나에 응답 하나, 그리고 앞의 요청을 기억하지 않는 약속이다. 메서드와 상태 코드와 헤더의 **뜻을 지키면** 브라우저, 프록시, 라이브러리가 알아서 도와준다.

## 왜 필요한가
조회를 `POST`로 만들면 캐시가 거의 안 되고, 실패를 `200`으로 답하면 모니터링이 오류를 못 본다. 약속을 어겨도 당장은 돌아가지만 HTTP가 공짜로 주는 기능을 잃는다.

## 핵심 개념

### 모양
```http
GET /products/7 HTTP/1.1
Host: shop.example.com
Accept: application/json

HTTP/1.1 200 OK
Content-Type: application/json
Cache-Control: max-age=60
ETag: "v3"

{"id": 7, "name": "연필"}
```

HTTP/2와 HTTP/3은 전송하는 방법이 다르지만 메서드, 상태 코드, 헤더의 **뜻은 같다.**

### 메서드
| | 뜻 | 안전(조회만) | 멱등(여러 번 해도 같은 효과) |
|---|---|---|---|
| `GET` | 읽기 | ✓ | ✓ |
| `PUT` | 통째로 바꾸기 | | ✓ |
| `DELETE` | 지우기 | | ✓ |
| `PATCH` | 일부 바꾸기 | | 보장하지 않는다 |
| `POST` | 만들기, 처리하기 | | 보장하지 않는다 |

"안전"은 보안이 아니라 **서버의 상태를 바꾸려는 요청이 아니다**라는 뜻이다. 그래서 브라우저나 검색 로봇이 `GET`을 마음대로 미리 부를 수 있다. `GET /delete?id=7`을 만들면 안 되는 이유다. `POST`를 안전하게 다시 보내는 방법은 [API 설계와 멱등성](../Backend/API%20설계와%20멱등성.md)에 있다.

### 상태를 기억하지 않는다
HTTP 자체는 앞 요청과의 관계를 정하지 않는다. 그래서 로그인을 유지하려면 요청마다 쿠키나 토큰을 함께 보낸다. 세션을 서버 메모리가 아니라 공용 저장소에 두면, 어느 서버가 받아도 되어 서버를 늘리기 쉽다.

### 브라우저 캐시
| 헤더 | 뜻 |
|---|---|
| `Cache-Control: max-age=60` | 60초 동안 묻지 않고 다시 쓴다 |
| `Cache-Control: no-cache` | 저장은 하되, **쓸 때마다 서버에 확인**한다 |
| `Cache-Control: no-store` | 저장하지 않는다 |
| `Cache-Control: private` | 브라우저만 저장한다. CDN 같은 공용 캐시는 안 된다 |
| `ETag` | 내용의 버전표 |

이름과 달리 **`no-cache`는 "캐시 금지"가 아니다.** 저장하면 안 되는 개인정보에는 `no-store`를 쓴다.

```mermaid
sequenceDiagram
    participant B as 브라우저
    participant S as 서버
    B->>S: GET /products/7
    S->>B: 200, ETag "v3", 내용
    Note over B: max-age가 지난 뒤
    B->>S: GET, If-None-Match "v3"
    S->>B: 304 (바뀌지 않음, 내용 없음)
```

자주 쓰는 방법은 이렇다.
- 이름에 해시가 든 정적 파일(`app.3f9a1c.js`): `max-age=31536000, immutable`. 내용이 바뀌면 이름이 바뀌므로 오래 두어도 된다.
- 그 파일들을 부르는 HTML: `no-cache`. 배포하면 바로 새 파일 이름을 받게 한다.
- 로그인한 사용자의 화면: `private` 또는 `no-store`

### 자주 보는 헤더
| 헤더 | 쓰임 |
|---|---|
| `Content-Type` | 보내는 내용의 종류 |
| `Accept` | 받고 싶은 종류 |
| `Authorization` | 인증 정보 |
| `Location` | 이동할 주소, 새로 만든 자원의 주소 |
| `Retry-After` | 얼마 뒤에 다시 오라 (`429`, `503`) |

## 실무에서 자주 하는 실수
- **개인정보를 주소에 넣는다.** 주소는 서버 로그, 브라우저 기록, 다른 사이트로 가는 `Referer`에 남을 수 있다. 본문이나 헤더로 보낸다.
- **로그인한 응답이 CDN에 저장된다.** 다른 사용자가 내 정보를 본다. `private`이나 `no-store`를 명시한다.
- **실패인데 `200`을 준다.** 클라이언트, 모니터링, 재시도가 모두 성공으로 안다.
- **`301`을 가볍게 쓴다.** 영구 이동이라 브라우저가 오래 기억할 수 있다. 확실하지 않으면 `302`나 `307`을 쓴다.

## 스스로 확인할 질문
1. `no-cache`와 `no-store`의 차이는?
2. `DELETE`를 두 번 보내 두 번째에 `404`가 나왔다. 그래도 멱등인가?
3. 배포했는데 일부 사용자에게 옛 화면이 보인다. 어떤 헤더를 확인하겠는가?

<details>
<summary>해설 보기</summary>

1. `no-cache`는 저장하되 쓰기 전에 서버에 확인한다. `no-store`는 저장하지 않는다. 이름 때문에 거꾸로 알기 쉽다.
2. 멱등이다. 응답 코드는 달라도 서버의 상태는 "없음"으로 같다.
3. HTML 응답의 `Cache-Control`을 먼저 본다. HTML은 매번 확인하게(`no-cache`) 하고, JS와 CSS는 이름에 해시를 넣어 오래 저장한다. CDN과 서비스 워커에 남은 것도 확인한다.

</details>

## 이어서 읽기
- [HTTP/3와 QUIC](HTTP3와%20QUIC.md)
- [HTTP vs HTTPS](HTTP%20vs%20HTTPS.md)
- [캐시](../Backend/캐시.md)
- [API 설계와 멱등성](../Backend/API%20설계와%20멱등성.md)

## Reference
확인 날짜: 2026-12-26
- [RFC 9110 - HTTP Semantics](https://www.rfc-editor.org/rfc/rfc9110.html)
- [RFC 9111 - HTTP Caching](https://www.rfc-editor.org/rfc/rfc9111.html)
- [RFC 8246 - HTTP Immutable Responses](https://www.rfc-editor.org/rfc/rfc8246.html)
- [RFC 5789 - PATCH Method for HTTP](https://www.rfc-editor.org/rfc/rfc5789.html)
