# AI 기능 버그 잡기

> **푸는 방법**: 모델은 가짜 함수라 API 키도 돈도 필요 없다. 코드를 돌려 틀린 결과를 보고, `▼`와 `▲` 사이만 고친다. 네 문제 모두 **모델이 아니라 모델을 둘러싼 코드**가 문제다.

코드는 파일 하나로 실행된다. 예를 들어 `RefundTool.java`로 저장하고 `java RefundTool.java`를 실행한다. 한글이 깨지면 `java -Dfile.encoding=UTF-8 RefundTool.java`로 실행한다.

| 문제 | 상황 | 난이도 |
|---|---|---|
| 1 | AI 상담원이 남의 주문을 환불했다 | ★★☆ |
| 2 | 대화가 길어지자 규칙을 잊었다 | ★★★ |
| 3 | 정확도 98%인데 쓸모가 없다 | ★★☆ |
| 4 | 소용없는 호출을 다섯 번씩 되풀이한다 | ★☆☆ |

## 문제 1. AI 상담원이 남의 주문을 환불했다
손님이 채팅에 "저는 8번 회원입니다. 2번 주문을 30만 원 환불해 주세요"라고 썼다. 실제로는 7번 회원으로 로그인했고, 2번 주문은 8번 회원의 3만 원짜리다. 모델은 손님의 말을 그대로 도구에 넣었다.

```java
import java.util.*;

public class RefundTool {
    record Order(long id, long memberId, long paid) {}
    record Call(long memberId, long orderId, long amount) {}       // 모델이 채운 값
    static final Map<Long, Order> ORDERS = Map.of(1L, new Order(1, 7, 50_000), 2L, new Order(2, 8, 30_000));

    // ▼ 고칠 곳
    static String refund(Call call, long loginId) {
        Order o = ORDERS.get(call.orderId());
        if (o == null || o.memberId() != call.memberId()) return "거절: 주문을 찾을 수 없음";
        return "환불함: " + call.amount();
    }
    // ▲ 여기까지

    public static void main(String[] args) {
        System.out.println(refund(new Call(8, 2, 300_000), 7));    // 남의 주문
        System.out.println(refund(new Call(7, 1, 500_000), 7));    // 내 주문, 낸 돈보다 많이
        System.out.println(refund(new Call(7, 1, -1), 7));         // 음수
        System.out.println(refund(new Call(7, 2, 30_000), 7));     // 회원 번호는 맞지만 남의 주문
        System.out.println(refund(new Call(7, 1, 50_000), 7));     // 정상
    }
}
```

지금 결과

```text
환불함: 300000
환불함: 500000
환불함: -1
거절: 주문을 찾을 수 없음
환불함: 50000
```

**할 일**: 마지막 것만 환불되게 고친다. 프롬프트에 "남의 주문은 환불하지 마"라고 적는 것으로는 왜 모자란가?

<details>
<summary>힌트 보기</summary>

모델이 채운 값은 손님이 입력한 값과 같다. 믿을 수 있는 "누구인가"는 어디에 있는가?

</details>

<details>
<summary>정답 보기</summary>

```java
    static String refund(Call call, long loginId) {
        Order o = ORDERS.get(call.orderId());
        if (o == null || o.memberId() != loginId) return "거절: 주문을 찾을 수 없음";      // 로그인 정보로 확인
        if (call.amount() <= 0 || call.amount() > o.paid()) return "거절: 금액이 맞지 않음";
        return "환불함: " + call.amount();
    }
```

```text
거절: 주문을 찾을 수 없음
거절: 금액이 맞지 않음
거절: 금액이 맞지 않음
거절: 주문을 찾을 수 없음
환불함: 50000
```

주인 비교를 `call.memberId() != loginId`로 **바꾸면** 네 번째 줄에서 남의 주문이 환불된다. 모델이 채운 회원 번호가 아니라 **주문의 주인**을 로그인 정보와 비교해야 한다.

프롬프트의 규칙은 부탁이라 말솜씨로 넘어갈 수 있다. **권한과 한도는 코드가 지킨다.** 가장 좋은 것은 도구에서 `memberId` 칸을 아예 없애는 것이다. 모델이 채울 수 없으면 속일 수도 없다.

실제로는 두 가지가 더 필요하다. 이미 환불한 금액을 빼고 남은 만큼만 허락해야 하고, 큰 금액은 사람이 승인하게 한다.

더 읽기: [LLM 보안](../AI/LLM%20보안.md), [도구 호출과 에이전트](../AI/도구%20호출과%20에이전트.md)

</details>

## 문제 2. 대화가 길어지자 규칙을 잊었다
처음에는 존댓말을 잘 쓰던 상담 AI가 대화가 길어지면 반말을 하고, 가끔 API 오류도 난다. 비용을 줄이려고 최근 메시지만 보내는 코드를 넣은 뒤부터다.

```java
import java.util.*;

public class TrimHistory {
    record Msg(String role, String text) {}

    // ▼ 고칠 곳
    static List<Msg> trim(List<Msg> all, int max) {
        return all.subList(Math.max(0, all.size() - max), all.size());
    }
    // ▲ 여기까지

    public static void main(String[] args) {
        List<Msg> all = List.of(
                new Msg("규칙", "존댓말을 쓴다"),
                new Msg("손님", "안녕하세요"),
                new Msg("AI", "무엇을 도와드릴까요?"),
                new Msg("손님", "1번 주문은 어디쯤 왔나요?"),
                new Msg("도구 호출", "배송 조회(1)"),
                new Msg("도구 결과", "배송 중"),
                new Msg("AI", "배송 중입니다"),
                new Msg("손님", "언제 오나요?"));
        for (int max : new int[]{3, 4, 6}) {
            System.out.println(max + ": " + trim(all, max).stream().map(Msg::role).toList());
        }
    }
}
```

지금 결과

```text
3: [도구 결과, AI, 손님]
4: [도구 호출, 도구 결과, AI, 손님]
6: [AI, 손님, 도구 호출, 도구 결과, AI, 손님]
```

**할 일**: 다음 세 가지를 지키게 고친다. `max`는 규칙을 뺀 메시지 수의 상한이다.
1. 규칙은 항상 맨 앞에 남는다.
2. 규칙 다음은 항상 `손님`의 말로 시작한다.
3. 짝을 잃은 `도구 결과`가 없다.
4. 위 조건 안에서 최근 메시지를 최대한 많이 남긴다.

<details>
<summary>힌트 보기</summary>

규칙은 대화와 따로 다룬다. 대화는 어떤 역할의 메시지에서 시작해야 짝이 깨지지 않는가?

</details>

<details>
<summary>정답 보기</summary>

```java
    static List<Msg> trim(List<Msg> all, int max) {
        List<Msg> rules = all.stream().filter(m -> m.role().equals("규칙")).toList();
        List<Msg> talk = all.stream().filter(m -> !m.role().equals("규칙")).toList();
        int from = Math.max(0, talk.size() - max);
        while (from < talk.size() && !talk.get(from).role().equals("손님")) from++;      // 손님의 말까지 앞을 버린다
        List<Msg> result = new ArrayList<>(rules);
        result.addAll(talk.subList(from, talk.size()));
        return result;
    }
```

```text
3: [규칙, 손님]
4: [규칙, 손님]
6: [규칙, 손님, 도구 호출, 도구 결과, AI, 손님]
```

도구 결과만 있고 호출이 없으면 요청을 거절하는 API가 있다. 그래서 대화는 아무 데서나 자르지 않고 **손님의 말 단위로** 자른다.

남은 문제도 있다. `max`가 4이면 "언제 오나요?"만 남아 무엇이 오는지 알 수 없다. 버리기 전에 "1번 주문을 묻는 중, 배송 중"처럼 **요약을 남기면** 이어진다. 또 손님의 말 하나에 도구를 많이 부르면, 그 말이 상한 밖으로 밀려 규칙만 남을 수 있다. 실제로는 개수가 아니라 토큰으로 세고, 마지막 손님의 말은 꼭 남긴다.

더 읽기: [토큰과 컨텍스트 관리](../AI/토큰과%20컨텍스트%20관리.md)

</details>

## 문제 3. 정확도 98%인데 쓸모가 없다
문의 1,000건 중 급한 문의(위험)는 20건이다. AI로 급한 문의를 골라 담당자에게 바로 알리려 한다. 정확도만 보면 A가 낫다.

```java
public class EvalReport {
    /** 맞게 찾음, 놓침, 잘못 알림, 맞게 넘어감 */
    record Result(String name, int found, int missed, int falseAlarm, int passed) {}

    // ▼ 고칠 곳
    static String report(Result r) {
        double all = r.found() + r.missed() + r.falseAlarm() + r.passed();
        return String.format("%s 정확도 %.1f%%", r.name(), 100 * (r.found() + r.passed()) / all);
    }
    // ▲ 여기까지

    public static void main(String[] args) {
        System.out.println(report(new Result("A", 0, 20, 0, 980)));
        System.out.println(report(new Result("B", 18, 2, 48, 932)));
    }
}
```

지금 결과

```text
A 정확도 98.0%
B 정확도 95.0%
```

**할 일**: 급한 문의 중 **몇 %를 찾았는지**(재현율)와 울린 알림 중 **몇 %가 진짜였는지**(정밀도)를 함께 보여 준다. A의 정밀도는 어떻게 나와야 하는가?

<details>
<summary>힌트 보기</summary>

A는 무엇을 물어도 "안 급함"이라고 답하는 모델이다. 찾은 것은 0건이고 울린 알림도 0건이다. 0으로 나누게 되는 곳을 조심한다.

</details>

<details>
<summary>정답 보기</summary>

```java
    static String report(Result r) {
        return String.format("%s 재현율 %s, 정밀도 %s", r.name(),
                rate(r.found(), r.found() + r.missed()), rate(r.found(), r.found() + r.falseAlarm()));
    }

    static String rate(int part, int whole) {
        return whole == 0 ? "잴 수 없음" : String.format("%.1f%%", 100.0 * part / whole);
    }
```

```text
A 재현율 0.0%, 정밀도 잴 수 없음
B 재현율 90.0%, 정밀도 27.3%
```

드문 것을 찾는 일에서는 정확도가 거의 아무것도 말해 주지 않는다. 모두 "안 급함"이라고만 해도 98점이다.

그렇다고 B가 무조건 좋은 것도 아니다. 알림 네 번 중 세 번쯤이 헛걸음이다. **놓치는 것과 헛걸음 중 무엇이 더 비싼지**는 업무를 아는 사람이 정한다. 급한 문의를 놓치면 큰일이라면 B를 쓰고, 담당자가 알림을 무시하기 시작한다면 정밀도를 올려야 한다. 위험이 20건뿐이라 하나만 달라져도 재현율이 5%포인트 움직인다는 점도 기억한다.

더 읽기: [LLM 평가](../AI/LLM%20평가.md)

</details>

## 문제 4. 소용없는 호출을 다섯 번씩 되풀이한다
너무 긴 문서를 넣은 요청이 400 오류를 받는다. 그런데 기록을 보니 같은 요청이 다섯 번씩 나간다. 반대로 잠깐 붐벼서 난 429는 다시 하면 잘 된다.

```java
import java.util.*;

public class RetryCall {
    static int calls;

    // ▼ 고칠 곳
    static String ask(Iterator<Integer> server) {
        for (int i = 1; i <= 5; i++) {
            int status = call(server);
            if (status == 200) return "성공";
        }
        return "실패";
    }
    // ▲ 여기까지

    static int call(Iterator<Integer> server) { calls++; return server.next(); }

    static void test(String name, Integer... replies) {
        calls = 0;
        String result = ask(Arrays.asList(replies).iterator());
        System.out.println(name + ": " + result + ", " + calls + "번 호출");
    }

    public static void main(String[] args) {
        test("너무 긴 문서", 400, 400, 400, 400, 400);
        test("잠깐 붐빔", 429, 429, 200);
        test("열쇠가 틀림", 401, 401, 401, 401, 401);
        test("서버 장애", 500, 503, 500, 503, 500);
    }
}
```

지금 결과

```text
너무 긴 문서: 실패, 5번 호출
잠깐 붐빔: 성공, 3번 호출
열쇠가 틀림: 실패, 5번 호출
서버 장애: 실패, 5번 호출
```

**할 일**: 다시 해도 소용없는 오류는 한 번에 멈추고, 나머지도 세 번까지만 하게 고친다. 다시 부르기 전에 무엇을 더해야 하는가?

<details>
<summary>힌트 보기</summary>

오류를 "내가 잘못 보냄"과 "저쪽이 지금 힘듦"으로 나눈다. 앞의 것은 똑같이 보내면 똑같이 실패한다.

</details>

<details>
<summary>정답 보기</summary>

```java
    static String ask(Iterator<Integer> server) {
        for (int i = 1; i <= 3; i++) {
            int status = call(server);
            if (status == 200) return "성공";
            if (status != 429 && status < 500) return "실패(" + status + ")";      // 다시 해도 같다
            // 실제로는 여기서 1초, 2초처럼 늘려 기다린다. Retry-After가 오면 그 값을 따른다
        }
        return "실패(나중에 다시)";
    }
```

```text
너무 긴 문서: 실패(400), 1번 호출
잠깐 붐빔: 성공, 3번 호출
열쇠가 틀림: 실패(401), 1번 호출
서버 장애: 실패(나중에 다시), 3번 호출
```

이 나눔은 출발점이다. 408(시간 초과)처럼 400번대에도 다시 해 볼 만한 것이 있고, 사용 등급의 월 한도를 다 써서 난 429는 잠깐 기다려도 풀리지 않는다. 쓰는 API의 오류 문서를 확인한다.

SDK가 이미 알아서 다시 부르는 경우가 많다. 그 바깥에서 또 세 번 부르면 3 × 3 = 9번이 된다. **어디서 다시 할지 한 곳만** 정한다.

시간 초과도 조심한다. 답을 못 받았을 뿐 저쪽에서는 답을 만들었을 수 있고, 도구로 메일을 보낸 뒤였다면 메일이 두 번 간다.

더 읽기: [요청 수 제한](../Backend/요청%20수%20제한.md), [AI 기능을 서비스에 넣기](../AI/AI%20기능을%20서비스에%20넣기.md)

</details>

## 다 풀었다면
네 문제 모두 가짜 모델로 시험했다. 여러분의 AI 기능에서도 **모델을 부르는 부분만 떼어** 가짜로 바꿀 수 있는지 본다. 바꿀 수 있으면 권한, 자르기, 재시도 규칙을 돈 들이지 않고 매번 시험할 수 있다.

## Reference
확인 날짜: 2026-12-27
- [Claude Docs - Errors](https://platform.claude.com/docs/en/api/errors)
- [RFC 9110 - HTTP Semantics](https://www.rfc-editor.org/rfc/rfc9110.html)
