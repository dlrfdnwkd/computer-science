# REST, gRPC, GraphQL 고르기

> **한 줄 요약**: 특별한 이유가 없으면 REST로 시작한다. 서버끼리 빠르고 엄격하게 주고받아야 하면 gRPC, 화면마다 필요한 데이터가 많이 다르면 GraphQL을 생각한다. 무엇을 고르든 약속을 문서로 남기고 깨뜨리지 않는다.

## 왜 필요한가
API는 한번 공개하면 바꾸기 어렵다. 유행으로 고르면 팀이 익숙하지 않은 도구를 오래 돌봐야 한다. 셋의 차이는 "무엇이 더 좋은가"가 아니라 **"누가 부르고, 무엇이 자주 바뀌는가"**다.

## 핵심 개념

### 같은 일을 세 가지로
주문 42번의 상태와 회원 이름을 가져온다.

```http
GET /orders/42 HTTP/1.1
GET /members/7 HTTP/1.1
```

```protobuf
syntax = "proto3";

service OrderService {
  rpc GetOrder (GetOrderRequest) returns (Order);
}
message GetOrderRequest { int64 id = 1; }
message Order {
  int64 id = 1;
  string status = 2;
  string member_name = 3;
}
```

```graphql
query {
  order(id: 42) {
    status
    member { name }
  }
}
```

식당에 비유하면 REST는 메뉴판의 정해진 음식, GraphQL은 원하는 것만 담는 뷔페, gRPC는 주방끼리 쓰는 짧은 주문서다.

### 비교
| | REST | gRPC | GraphQL |
|---|---|---|---|
| 모양 | 주소와 HTTP 메서드 | 함수 부르기 | 필요한 항목을 적은 질문 |
| 주고받는 글 | 보통 JSON | 보통 Protocol Buffers (작고 빠른 이진 형식) | JSON |
| 약속 | OpenAPI로 따로 적는다 | `.proto` 파일이 곧 약속이다 | 스키마가 곧 약속이다 |
| 브라우저에서 | 바로 | gRPC-Web과 중간 프록시 등이 필요하다 | 바로 |
| HTTP 캐시 | 쉽다 (`GET`) | 어렵다 | 따로 설계해야 한다 |
| 계속 흘려보내기 | [SSE 등](../Network/실시간%20통신.md) | 양방향까지 기본으로 있다 | 구독 기능 |
| 눈으로 확인하기 | `curl`로 바로 | 전용 도구 | 전용 화면 |
| 알맞은 곳 | 공개 API, 대부분의 서비스 | 서버와 서버 사이 | 화면이 많고 자주 바뀌는 앱 |

### 고르는 순서
```mermaid
flowchart TD
    A{밖의 개발자나<br>여러 회사가 부르나?} -- 예 --> R[REST]
    A -- 아니요 --> B{우리 서버끼리이고<br>빠르기나 흐름이 중요한가?}
    B -- 예 --> G[gRPC]
    B -- 아니요 --> C{화면마다 필요한 것이<br>크게 다른가?}
    C -- 예 --> Q[GraphQL]
    C -- 아니요 --> R
```

섞어 써도 된다. 밖으로는 REST, 안에서는 gRPC를 쓰는 식이다. 다만 하나를 더할 때마다 **감시, 인증, 오류 처리를 한 벌씩 더** 만들게 된다.

### OpenAPI: REST의 약속을 파일로
```yaml
openapi: 3.1.0
info: { title: 주문 API, version: 1.0.0 }
paths:
  /orders/{id}:
    get:
      parameters:
        - { name: id, in: path, required: true, schema: { type: integer } }
      responses:
        '200':
          description: 주문
          content:
            application/json:
              schema:
                type: object
                required: [id, status]
                properties:
                  id: { type: integer }
                  status: { type: string, enum: [READY, PAID, CANCELED] }
        '404': { description: 없는 주문 }
```

이 파일 하나로 문서 화면, 부르는 코드, 가짜 서버를 만들고, 바뀐 곳이 약속을 깨는지 CI에서 검사한다. **AI에게 API를 쓰는 코드를 맡길 때도** 말로 설명하는 것보다 이 파일을 주는 편이 정확하다.

### 약속을 깨지 않고 바꾸기
| 바꾸는 것 | 괜찮은가 |
|---|---|
| 응답에 항목 더하기 | 대체로 괜찮다 |
| 요청에 선택 항목 더하기 | 괜찮다 |
| 요청에 **필수** 항목 더하기 | 깨진다 |
| 항목을 지우거나 이름 바꾸기 | 깨진다 |
| 종류(enum)에 값 더하기 | 받는 쪽이 모르는 값을 만난다. 미리 알린다 |

- 깨지는 변경은 새것을 **더하고 → 옮기고 → 아무도 안 쓰는지 보고 → 지운다.**
- 받는 쪽은 **모르는 항목이 와도 무시**하게 만든다.
- Protocol Buffers는 이름이 아니라 **번호**로 값을 찾는다. 지운 번호를 다시 쓰면 옛 프로그램이 엉뚱한 값으로 읽는다. `reserved`로 막아 둔다.

### GraphQL의 두 가지 함정
**첫째, N+1이다.** 주문 20개의 회원 이름을 달라고 하면 회원을 한 명씩 20번 조회하기 쉽다. 번호를 모아 한 번에 가져온다.

```java
import java.util.*;
import java.util.stream.Collectors;

public class BatchLoad {
    static int queries = 0;
    static final Map<Long, String> MEMBER = Map.of(7L, "kim", 8L, "lee");

    static String one(long id) { queries++; return MEMBER.get(id); }

    static Map<Long, String> many(Set<Long> ids) {               // SELECT ... WHERE id IN (...)
        queries++;
        return ids.stream().filter(MEMBER::containsKey)              // 없는 회원은 건너뛴다
                .collect(Collectors.toMap(id -> id, MEMBER::get));
    }

    public static void main(String[] args) {
        List<Long> memberIdsOfOrders = List.of(7L, 8L, 7L, 7L);
        System.out.println(memberIdsOfOrders.stream().map(BatchLoad::one).toList());   // [kim, lee, kim, kim]
        System.out.println(queries);                                                   // 4

        queries = 0;
        Map<Long, String> names = many(new HashSet<>(memberIdsOfOrders));
        System.out.println(memberIdsOfOrders.stream().map(names::get).toList());       // [kim, lee, kim, kim]
        System.out.println(queries);                                                   // 1
    }
}
```

**둘째, 부르는 쪽이 질문을 마음대로 정한다.** 회원 → 주문 → 회원 → 주문…처럼 깊이 물으면 서버가 힘들다. 깊이와 개수를 제한하고, 권한은 주소가 아니라 **항목마다** 확인한다.

### gRPC에서 꼭 할 것
**기한(deadline)을 정한다.** 정하지 않으면 답이 없는 서버를 오래 기다린다. 서버가 다시 다른 서버를 부르면 남은 시간도 함께 넘긴다. 연결 하나를 오래 쓰므로 연결만 나누는 [로드 밸런서](../Network/TCP와%20UDP.md) 뒤에서는 한 서버로 몰릴 수 있다는 점도 확인한다.

## 실무에서 자주 하는 실수
- **"빠르다"는 이유로 gRPC로 바꾼다.** 느린 원인은 대개 DB나 외부 호출이다. [먼저 잰다](성능%20측정과%20부하%20테스트.md).
- **화면이 하나뿐인데 GraphQL을 넣는다.** REST에 그 화면용 API 하나를 만드는 것이 더 쉽다.
- **DB 표를 그대로 API로 내보낸다.** 표를 바꿀 때마다 API가 깨지고, 보이면 안 되는 열까지 나간다.
- **문서를 손으로 따로 쓴다.** 며칠이면 코드와 달라진다. 코드에서 만들거나, 문서를 기준으로 검사한다.
- **GraphQL은 늘 200이니 정상이라고 본다.** 일부가 실패해도 200으로 오고 본문의 `errors`에 담기는 경우가 많다. 감시할 때 함께 센다.

## 스스로 확인할 질문
1. 협력사 다섯 곳이 우리 재고를 조회한다. 셋 중 무엇이 알맞은가?
2. 응답의 `status`에 `REFUNDED`를 더했더니 앱이 죽었다. 누구의 잘못이고 어떻게 막는가?
3. 모바일 첫 화면이 REST를 7번 부른다. GraphQL로 바꿔야 하는가?

<details>
<summary>해설 보기</summary>

1. REST다. 협력사마다 쓰는 언어와 도구가 달라 누구나 바로 부를 수 있는 것이 중요하다. OpenAPI 파일을 함께 주고, 협력사마다 키와 호출 한도를 둔다.
2. 양쪽 모두 고칠 것이 있다. 앱은 모르는 값을 "기타"처럼 다뤄야 한다. 서버는 값이 늘어날 수 있다고 문서에 적고 미리 알려야 한다. 이미 설치된 옛 앱은 바로 고칠 수 없으므로, 옛 버전에는 옛 값을 주는 방법도 생각한다.
3. 꼭 그렇지는 않다. 먼저 7번을 동시에 부를 수 있는지 본다. 그 화면에 필요한 것을 모아 주는 API 하나(BFF, 화면 전용 백엔드)로도 풀린다. 이런 화면이 수십 개이고 자주 바뀐다면 그때 GraphQL을 따져 본다.

</details>

## 이어서 읽기
- [API 설계와 멱등성](API%20설계와%20멱등성.md)
- [HTTP 핵심](../Network/HTTP%20핵심.md)
- [실시간 통신](../Network/실시간%20통신.md)
- [목록과 검색 API](목록과%20검색%20API.md)

## Reference
확인 날짜: 2026-12-27
- [OpenAPI Specification](https://spec.openapis.org/oas/latest.html)
- [gRPC - Core concepts](https://grpc.io/docs/what-is-grpc/core-concepts/)
- [gRPC-Web - Basics](https://grpc.io/docs/platforms/web/basics/)
- [Protocol Buffers - Language Guide (proto3)](https://protobuf.dev/programming-guides/proto3/)
- [GraphQL - Performance](https://graphql.org/learn/performance/)
- [GraphQL - Security](https://graphql.org/learn/security/)
