# API 설계와 멱등성

> **한 줄 요약**: 네트워크에서는 같은 요청이 두 번 올 수 있다. 두 번 와도 결과가 한 번과 같도록(멱등하게) API를 설계한다.

## 왜 필요한가
클라이언트가 결제 요청을 보냈는데 응답이 오지 않았다. 이때 클라이언트는 둘 중 무엇인지 알 수 없다.

- 요청이 서버에 닿지 않았다. → 다시 보내야 한다.
- 처리는 끝났고 응답만 사라졌다. → 다시 보내면 **두 번 결제**된다.

클라이언트는 다시 보낼 수밖에 없으므로, 중복을 막는 책임은 서버에 있다.

## 핵심 개념

### HTTP 메서드의 약속
- **안전(safe)**: 서버 상태를 바꾸려는 요청이 아니다.
- **멱등(idempotent)**: 여러 번 보내도 서버에 의도한 효과가 한 번 보낸 것과 같다.

| 메서드 | 주 용도 | 안전 | 멱등 |
|---|---|---|---|
| GET | 조회 | O | O |
| PUT | 전체 교체 | X | O |
| DELETE | 삭제 | X | O |
| POST | 생성, 처리 | X | **X** |
| PATCH | 일부 수정 | X | **X** (멱등하게 만들 수는 있음) |

멱등은 **응답이 같다**는 뜻이 아니다. DELETE를 두 번 보내면 처음은 204, 다음은 404일 수 있지만 "지워진 상태"는 같으므로 멱등이다.

### 멱등 키(Idempotency Key)
POST를 안전하게 다시 보내는 방법이다. 클라이언트가 작업마다 고유한 값(UUID 등)을 만들어 보내고, **다시 보낼 때는 같은 값을 쓴다.**

```http
POST /orders HTTP/1.1
Idempotency-Key: "8e03978e-40d5-43e8-bc93-6894a57f9324"
Content-Type: application/json

{"productId": 10, "quantity": 1}
```

```mermaid
sequenceDiagram
    participant C as 클라이언트
    participant S as 서버
    C->>S: POST /orders (키 A)
    S->>S: 키 A와 주문을 함께 저장
    S--xC: 응답이 사라짐
    C->>S: POST /orders (키 A) 다시 보냄
    S->>S: 키 A가 이미 있음
    S-->>C: 저장해 둔 첫 응답
```

서버는 키의 **유니크 제약**으로 중복을 막는다. "조회해 보고 없으면 저장"은 두 요청이 동시에 오면 둘 다 "없음"을 보므로 안전하지 않다.

```sql
CREATE TABLE idempotency_keys (
    user_id       BIGINT       NOT NULL,
    idem_key      VARCHAR(255) NOT NULL,
    request_hash  CHAR(64)     NOT NULL,  -- 같은 키로 다른 내용을 보냈는지 확인
    response_body TEXT,
    created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (user_id, idem_key)
);

-- 주문 생성과 같은 트랜잭션에서 실행한다 (PostgreSQL 문법)
INSERT INTO idempotency_keys (user_id, idem_key, request_hash)
VALUES (1, '8e03978e-40d5-43e8-bc93-6894a57f9324', '요청 본문의 SHA-256')
ON CONFLICT DO NOTHING;
-- 1행 추가: 처음 온 요청 → 처리하고 응답을 저장
-- 0행 추가: 이미 온 요청 → request_hash가 같으면 저장된 응답을 반환, 다르면 422
```

`Idempotency-Key` 헤더는 널리 쓰이지만 **아직 정식 표준이 아니라 IETF 초안**이다(초안 09, 2026-12-26 확인). 초안은 같은 키로 다른 내용을 보내면 `422`, 첫 요청을 아직 처리 중이면 `409`를 권한다.

### 오류 응답 형식 통일
오류 모양이 API마다 다르면 클라이언트가 매번 따로 처리해야 한다. 표준 형식인 **Problem Details(RFC 9457)** 를 쓰면 된다.

```http
HTTP/1.1 409 Conflict
Content-Type: application/problem+json

{
  "type": "https://api.example.com/problems/out-of-stock",
  "title": "재고가 부족합니다",
  "status": 409,
  "detail": "상품 10의 남은 수량은 0개입니다"
}
```

### 다시 보내는 쪽의 규칙
- **시간 제한**을 꼭 둔다. 끝없이 기다리면 스레드와 커넥션이 묶인다.
- 간격을 점점 늘리고(exponential backoff) **무작위 시간(jitter)** 을 섞는다. 모두가 같은 순간에 다시 보내면 서버가 또 쓰러진다.
- 재시도는 **한 계층에서만** 한다. 5단계 호출에서 단계마다 3번씩 시도하면 맨 아래 DB는 최대 3⁵ = 243배의 요청을 받는다.
- 잘못된 요청(대부분의 4xx)은 다시 보내도 실패한다. 시간 초과, `429`, `503`처럼 잠시 뒤 나아질 수 있는 것만 다시 보낸다.

## 실무에서 자주 하는 실수
- **다시 보낼 때마다 새 키를 만든다.** 서버에는 전혀 다른 요청으로 보인다.
- **키 저장과 업무 처리를 다른 트랜잭션으로 나눈다.** 사이에서 멈추면 키만 남고 주문은 없다.
- **외부 결제까지 DB 트랜잭션이 되돌려 준다고 믿는다.** 외부 호출은 되돌아가지 않는다. 외부 API에도 멱등 키를 넘기고, 결과를 다시 조회해 맞춘다.
- **오류인데 `200 OK`를 준다.** 모니터링, 재시도, 캐시가 모두 성공으로 판단한다.

## 스스로 확인할 질문
1. DELETE를 두 번 보내 두 번째에 404가 왔다. 그래도 멱등인 이유는?
2. 멱등 키를 "조회 후 저장"으로 구현하면 어떤 순서에서 중복이 생기는가?
3. 우리 서비스에서 두 번 실행되면 가장 곤란한 API는 무엇이고, 지금 어떻게 막고 있는가?

<details>
<summary>해설 보기</summary>

1. 멱등은 **응답**이 같다는 뜻이 아니라 서버의 **상태**가 같다는 뜻이다. 한 번 지우나 두 번 지우나 "없는 상태"로 같다.
2. 두 요청이 동시에 조회해 둘 다 "없음"을 보고, 둘 다 저장하고 처리한다. 유니크 제약을 두고 먼저 저장에 성공한 쪽만 처리하게 한다.
3. 결제, 환불, 포인트 지급, 발송을 먼저 떠올린다. 버튼을 막는 것은 화면의 편의일 뿐이다. 서버에서 멱등 키나 유니크 제약으로 막고 있어야 한다.

</details>

## 이어서 읽기
- [외부 API 부르기](외부%20API%20부르기.md)
- [트랜잭션과 격리 수준](../Database/트랜잭션과%20격리%20수준.md)
- [메시지 큐와 이벤트](메시지%20큐와%20이벤트.md)
- [목록과 검색 API](목록과%20검색%20API.md)
- [예외 처리](../Design/예외%20처리.md)
- [REST, gRPC, GraphQL 고르기](REST,%20gRPC,%20GraphQL%20고르기.md)
- [백엔드 버그 잡기](../Practice/백엔드%20버그%20잡기.md)

## Reference
확인 날짜: 2026-12-26
- [RFC 9110 - HTTP Semantics, 9.2 메서드 속성](https://www.rfc-editor.org/rfc/rfc9110.html#section-9.2)
- [RFC 5789 - PATCH](https://www.rfc-editor.org/rfc/rfc5789.html)
- [RFC 9457 - Problem Details for HTTP APIs](https://www.rfc-editor.org/rfc/rfc9457.html)
- [IETF 초안 - The Idempotency-Key HTTP Header Field](https://datatracker.ietf.org/doc/draft-ietf-httpapi-idempotency-key-header/)
- [Stripe - Idempotent requests](https://docs.stripe.com/api/idempotent_requests)
- [Amazon - Timeouts, retries, and backoff with jitter](https://aws.amazon.com/builders-library/timeouts-retries-and-backoff-with-jitter/)
