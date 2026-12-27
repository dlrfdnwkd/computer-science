# AI 기능을 서비스에 넣기

> **한 줄 요약**: 시연과 서비스의 차이는 **틀렸을 때, 느릴 때, 멈췄을 때**에 있다. AI의 답은 제안으로 다루고, 확정은 사람이나 코드가 한다.

## 왜 필요한가
시연에서는 잘되던 기능이 출시하면 문제를 만난다. 30초 동안 빈 화면이 보이고, 답이 중간에 끊기고, 자신 있게 틀린 금액을 말한다. 모델을 바꿔도 이 문제들은 남는다. 화면과 서버의 설계로 풀어야 한다.

## 핵심 개념

### 어디까지 맡길까
틀렸을 때의 피해와 되돌리기 쉬운 정도로 정한다.

| 단계 | 예 | 확정하는 쪽 |
|---|---|---|
| 초안 | 답장 초안, 요약 | 사용자가 고쳐서 쓴다 |
| 제안 | 문의 분류, 태그 추천 | 사용자가 고르거나 넘긴다 |
| 승인 후 실행 | 환불, 메일 발송 | 사용자가 내용을 보고 누른다 |
| 자동 실행 | 스팸 표시 | 코드의 규칙. 쉽게 되돌릴 수 있어야 한다 |

처음에는 초안에서 시작하고, 기록으로 믿을 만하다는 것을 확인한 뒤 한 단계씩 올린다.

### 요청을 처리하는 방법
| 걸리는 시간 | 방법 |
|---|---|
| 짧고 답도 짧다 | 보통의 요청과 응답 |
| 사용자가 읽는 긴 글 | **스트리밍**. 나오는 대로 보여 준다 |
| 몇 분 이상, 여러 단계 | **작업으로 등록**하고 진행 상황을 보여 준다. 끝나면 알린다 |

```mermaid
sequenceDiagram
    participant U as 화면
    participant S as 우리 서버
    participant L as LLM API
    U->>S: 질문
    S->>S: 로그인·한도·입력 길이 확인
    S->>L: 요청 (키는 서버에만)
    loop 조각마다
        L-->>S: 글 조각
        S-->>U: 글 조각
    end
    L-->>S: 끝난 이유와 사용량
    S->>S: 저장, 기록
    S-->>U: 완료
```

**API 키는 화면(브라우저, 앱)에 두지 않는다.** 누구나 꺼내 쓸 수 있다. 반드시 우리 서버를 거친다.

### 스트리밍에서 놓치기 쉬운 것
- **시작한 뒤에도 실패한다.** 이미 `200`을 보낸 뒤라 상태 코드로 알릴 수 없다. 오류도 이벤트로 보내고, 화면은 받은 부분을 "완성되지 않음"으로 표시한다.
- **끝난 이유를 확인한다.** 정상 종료인지, 최대 길이에 걸려 잘렸는지, 모델이 거절했는지가 응답에 들어 있다. 잘린 답을 완성본으로 저장하지 않는다.
- **사용자가 떠나면 멈춘다.** 연결이 끊겼는데 계속 만들면 비용만 든다.
- **중간의 프록시가 모아서 보낼 수 있다.** 내 PC에서는 되는데 서버에서는 한꺼번에 나온다면 버퍼링 설정을 본다.
- 구조화된 출력은 조각만으로는 완전한 JSON이 아니다. 다 받은 뒤에 검증하고 쓴다.

### 사람의 승인은 서버가 지킨다
화면에 "환불할까요?"를 띄우는 것만으로는 부족하다. **승인한 내용과 실행하는 내용이 같아야 한다.** 그래서 제안을 서버에 저장하고, 화면은 번호만 보낸다. 화면에 보여 주는 내용도 모델의 문장이 아니라 **서버에 저장한 값**으로 만든다.

```java
import java.security.SecureRandom;
import java.util.*;

public class Approvals {
    record Pending(String owner, String action, Map<String, Integer> args) {}

    private final Map<String, Pending> pending = new HashMap<>();
    private final SecureRandom random = new SecureRandom();

    synchronized String propose(String user, String action, Map<String, Integer> args) {  // 모델이 제안하면 실행하지 않고 저장만 한다
        byte[] bytes = new byte[16];
        random.nextBytes(bytes);
        String key = Base64.getUrlEncoder().withoutPadding().encodeToString(bytes);
        pending.put(key, new Pending(user, action, Map.copyOf(args)));
        return key;
    }

    synchronized String approve(String user, String key) {   // 화면은 번호만 보낸다. 금액은 받지 않는다
        Pending p = pending.get(key);
        if (p == null || !p.owner().equals(user)) return "거절: 없거나 내 것이 아닌 요청";
        pending.remove(key);                                  // 한 번만 쓸 수 있다
        return p.action() + " 실행: " + new TreeMap<>(p.args());
    }

    public static void main(String[] args) {
        Approvals a = new Approvals();
        String key = a.propose("kim", "refund", Map.of("order", 1002, "amount", 5000));
        System.out.println(a.approve("lee", key));   // 거절: 없거나 내 것이 아닌 요청
        System.out.println(a.approve("kim", key));   // refund 실행: {amount=5000, order=1002}
        System.out.println(a.approve("kim", key));   // 거절: 없거나 내 것이 아닌 요청
    }
}
```

실제 서비스에서는 DB에 저장하고, 만료 시간을 두고, 두 번 눌러도 한 번만 실행되게 한다. 승인하는 사이에 주문 상태가 바뀌었을 수 있으니 **실행 직전에 권한과 상태를 다시 확인**한다.

승인 창이 너무 잦으면 읽지 않고 누른다. 되돌리기 어려운 일에만 묻고, 무엇이 바뀌는지 한눈에 보이게 한다.

### 실패했을 때 보여 줄 것
| 상황 | 나쁜 처리 | 나은 처리 |
|---|---|---|
| API가 멈춤 | 끝없는 로딩 | 시간을 제한하고, AI 없이도 할 수 있는 길을 준다 |
| 한도 초과 | `Error 429` | 잠시 뒤 다시 하도록 안내하고 서버는 간격을 늘려 재시도한다 |
| 답을 모름 | 그럴듯한 추측 | "자료에서 찾지 못했다"고 말하고 담당자에게 잇는다 |
| 틀린 답 | 신고할 곳이 없다 | 쉽게 고치고 알릴 수 있게 한다 |

핵심 기능이 AI에 완전히 기대지 않게 한다. AI 검색이 멈춰도 일반 검색은 되어야 한다.

### 믿을 수 있게 보여 주기
- **AI가 만든 것임을 알린다.** 나라와 서비스에 따라 의무일 수 있다. 예를 들어 EU AI Act에는 챗봇과 대화하고 있음을 알리게 하는 투명성 규칙이 있다.
- 근거가 된 자료를 링크로 보여 준다. 링크가 실제로 있는지는 코드로 확인한다.
- 금액, 날짜, 재고처럼 정확해야 하는 값은 모델이 쓴 글이 아니라 **DB에서 읽어** 따로 표시한다.
- 답을 화면에 그릴 때는 사용자 입력처럼 다룬다. HTML을 그대로 넣으면 [XSS](../Web/웹%20보안.md)가 된다.

### 출시하고 나서
기능 플래그로 일부에게 먼저 연다. 바로 끌 수 있어야 한다. 그리고 다음을 본다.

- 제안을 **그대로 쓴 비율, 고쳐 쓴 비율, 버린 비율**. 좋아요 버튼보다 솔직하다.
- 실패와 잘림의 비율, 첫 글자까지 걸린 시간, 성공한 작업 하나당 비용.
- 실패 사례는 [시험지](LLM%20평가.md)에 더한다. 대화를 기록할 때는 [개인정보](../Backend/개인정보%20다루기.md)를 먼저 뺀다.

## 실무에서 자주 하는 실수
- **AI로 할 필요가 없는 일에 붙인다.** 규칙으로 되는 일은 규칙이 빠르고 정확하다.
- **빈 채팅창만 준다.** 무엇을 할 수 있는지 모른다. 화면의 맥락에 맞는 버튼과 예시를 둔다.
- **재시도로 같은 일을 두 번 한다.** 도구를 실행하는 요청은 [멱등하게](../Backend/API%20설계와%20멱등성.md) 만든다.
- **평균만 보고 출시한다.** 드물지만 크게 틀리는 경우가 신뢰를 무너뜨린다.

## 스스로 확인할 질문
1. 우리 기능은 초안, 제안, 승인 후 실행, 자동 실행 중 어디에 있어야 하는가?
2. 답이 절반 나온 뒤 연결이 끊기면 화면과 DB에는 무엇이 남는가?
3. LLM API가 하루 동안 멈추면 고객은 무엇을 할 수 있는가?

<details>
<summary>해설 보기</summary>

1. 틀렸을 때의 피해와 되돌리기 쉬운 정도로 정한다. 돈이 움직이거나 남에게 발송되는 일은 "승인 후 실행"보다 위로 올리지 않는다. 믿을 기록이 없다면 초안부터 시작한다.
2. 정해 두지 않으면 잘린 답이 완성본처럼 남는다. 화면에는 "완성되지 않음"과 다시 시도 버튼을 보이고, DB에는 상태를 `생성 중`이나 `중단됨`으로 남긴다.
3. AI 없이도 핵심 일을 끝낼 수 있어야 한다. 예: AI 검색 대신 일반 검색, 자동 답변 대신 문의 접수. 할 수 있는 일이 없다면 그 기능이 AI에 완전히 기대고 있는 것이다.

</details>

## 이어서 읽기
- [AI와 법](AI와%20법.md)
- [도구 호출과 에이전트](도구%20호출과%20에이전트.md)
- [실시간 통신](../Network/실시간%20통신.md)
- [확장과 장애 대비](../Backend/확장과%20장애%20대비.md)
- [이미지와 문서 읽히기](이미지와%20문서%20읽히기.md)

## Reference
확인 날짜: 2026-12-26
- [Claude Docs - Streaming messages](https://platform.claude.com/docs/en/build-with-claude/streaming)
- [Claude Docs - Handling stop reasons](https://platform.claude.com/docs/en/build-with-claude/handling-stop-reasons)
- [European Commission - AI Act](https://digital-strategy.ec.europa.eu/en/policies/regulatory-framework-ai)
- [MCP - Tools (사람이 거절할 수 있어야 한다는 권고)](https://modelcontextprotocol.io/specification/2026-07-28/server/tools)
