# 외부 API 부르기

> **한 줄 요약**: 남의 서버는 느리고, 틀리고, 말없이 바뀐다. 시간 제한을 두고, **상태 코드를 직접 확인하고**, "실패"와 "**모름**"을 나누고, 부르는 코드를 한곳에 모은다.

## 왜 필요한가
결제, 지도, 메일, 사내 다른 시스템까지 서비스는 남의 API 위에 서 있다. 문서대로 부르면 첫날에는 된다. 사고는 상대가 30초씩 느려지거나, 오류를 200으로 주거나, 응답에 없던 값이 올 때 난다. 다시 시도하기와 서킷 브레이커는 [확장과 장애 대비](확장과%20장애%20대비.md)에서 다뤘고, 여기서는 **한 번의 호출**을 제대로 만드는 법을 본다.

## 핵심 개념

### 시간 제한은 하나가 아니다
```mermaid
sequenceDiagram
    participant 우리
    participant 상대
    우리->>상대: 연결
    Note over 우리,상대: 연결 시간 제한
    우리->>상대: 요청
    상대-->>우리: 응답 머리(상태 코드)
    Note over 우리,상대: 응답을 기다리는 시간 제한
    상대-->>우리: 본문이 조금씩
    Note over 우리,상대: 본문까지 다 받는 시간 제한
```

내 라이브러리의 "시간 제한"이 이 가운데 **어디까지** 재는지 확인해야 한다. Java 17의 `HttpClient`로 재 봤다.

```java
import com.sun.net.httpserver.*;
import java.net.*;
import java.net.http.*;
import java.time.Duration;
import java.util.concurrent.*;
import java.util.concurrent.atomic.AtomicInteger;

public class CallOut {
    static final AtomicInteger orders = new AtomicInteger();
    static void sleep(long ms) { try { Thread.sleep(ms); } catch (InterruptedException e) { Thread.currentThread().interrupt(); } }
    static void reply(HttpExchange x, int status, String body) throws java.io.IOException {
        byte[] b = body.getBytes("UTF-8");
        x.sendResponseHeaders(status, b.length);
        try (var out = x.getResponseBody()) { out.write(b); }
    }

    public static void main(String[] args) throws Exception {
        HttpServer server = HttpServer.create(new InetSocketAddress("127.0.0.1", 0), 0);
        ExecutorService pool = Executors.newCachedThreadPool();
        server.setExecutor(pool);
        server.createContext("/error", x -> reply(x, 500, "문제가 생겼습니다"));
        server.createContext("/order", x -> { orders.incrementAndGet(); sleep(1500); reply(x, 200, "ok"); });
        server.createContext("/slow-body", x -> {
            x.sendResponseHeaders(200, 2);                     // 머리는 바로 보내고
            try (var out = x.getResponseBody()) {
                out.write('o'); out.flush(); sleep(1500); out.write('k');   // 본문은 천천히
            }
        });
        server.start();
        String base = "http://127.0.0.1:" + server.getAddress().getPort();

        HttpClient client = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(1)).build();
        client.send(HttpRequest.newBuilder(URI.create(base + "/error")).build(), HttpResponse.BodyHandlers.ofString());   // 첫 호출은 준비로 느려 따로 한다
        for (String path : new String[]{"/error", "/order", "/slow-body"}) {
            HttpRequest req = HttpRequest.newBuilder(URI.create(base + path)).timeout(Duration.ofMillis(500)).build();
            long t = System.nanoTime();
            String result;
            try {
                HttpResponse<String> r = client.send(req, HttpResponse.BodyHandlers.ofString());
                result = "응답 " + r.statusCode();
            } catch (HttpTimeoutException e) {
                result = "시간 초과";
            }
            boolean late = System.nanoTime() - t > 1_200_000_000L;
            System.out.println(path + ": " + result + (late ? " (0.5초 제한인데 1.2초 넘게 걸림)" : ""));
        }
        System.out.println("상대가 받은 주문: " + orders.get());

        // 본문까지 포함해 시간을 재는 방법
        HttpRequest req = HttpRequest.newBuilder(URI.create(base + "/slow-body")).build();
        var call = client.sendAsync(req, HttpResponse.BodyHandlers.ofString());
        try {
            call.get(500, TimeUnit.MILLISECONDS);
        } catch (TimeoutException e) {
            call.cancel(true);                                 // 그만 기다리는 것과 그만두는 것은 다르다
            System.out.println("전체 제한: 시간 초과");
        }
        server.stop(0);
        pool.shutdownNow();
    }
}
```

```text
/error: 응답 500
/order: 시간 초과
/slow-body: 응답 200 (0.5초 제한인데 1.2초 넘게 걸림)
상대가 받은 주문: 1
전체 제한: 시간 초과
```

세 가지를 알 수 있다.

1. **500이어도 예외가 나지 않는다.** 상태 코드를 직접 보지 않으면 오류 글을 정상 응답으로 읽는다. 라이브러리마다 다르니 확인한다.
2. **시간 초과여도 상대는 주문을 받았다.** 시간 초과는 "실패"가 아니라 "**모름**"이다.
3. **이 버전의 요청 시간 제한은 본문을 기다리는 시간을 재지 않았다.** 본문까지 재려면 전체 시간을 따로 둔다. 기다리기를 그만둬도 요청은 뒤에서 계속되니 `cancel`로 취소도 한다.

### 결과를 세 가지로 나눈다
| 결과 | 예 | 할 일 |
|---|---|---|
| **됐다** | 2xx이고 내용도 맞다 | 다음으로 간다 |
| **안 됐다** | 400, 404, 잔액 부족 | 다시 보내도 같다. 이유를 알린다 |
| **모른다** | 시간 초과, 끊김, 500, 502, 504, 처리 중이라는 409 | **상대에게 물어보거나**, 같은 멱등 키로 다시 보낸다 |

"모른다"를 실패로 적고 새 번호로 다시 보내면 결제가 두 번 된다([API 설계와 멱등성](API%20설계와%20멱등성.md)). 결과를 물어볼 조회 API가 있는지 **연동을 시작할 때** 확인한다.

429나 503에는 `Retry-After`가 올 수 있다. 얼마 뒤에 다시 오라는 말이니 따른다. 409는 "같은 요청을 아직 처리하는 중"일 수도, "이미 있는 것과 부딪힌다"일 수도 있다. API마다 다르니 문서에서 확인하고, 모르면 "모른다"에 둔다.

### 부르는 코드를 한곳에 모은다
```java
import java.util.*;

public class Gateway {
    /** 우리 말로 적은 결과. 상대의 이름과 모양은 여기서 끝난다 */
    enum Paid { 됨, 안됨, 모름 }

    static Paid read(int status, Map<String, String> body) {
        if (status >= 500 || status == 408 || status == 409 || status == 429) return Paid.모름;
        if (status >= 400) return Paid.안됨;
        return switch (body.getOrDefault("result", "")) {
            case "SUCCESS" -> Paid.됨;
            case "DECLINED" -> Paid.안됨;
            default -> Paid.모름;                    // 처음 보는 값을 '됨'으로 읽지 않는다
        };
    }

    public static void main(String[] args) {
        System.out.println(read(200, Map.of("result", "SUCCESS")));     // 됨
        System.out.println(read(200, Map.of("result", "DECLINED")));    // 안됨
        System.out.println(read(200, Map.of("result", "REVIEWING")));   // 모름
        System.out.println(read(200, Map.of()));                        // 모름
        System.out.println(read(504, Map.of()));                        // 모름
        System.out.println(read(409, Map.of()));                        // 모름
        System.out.println(read(400, Map.of()));                        // 안됨
    }
}
```

- 상대가 바뀌어도 이 파일만 고친다. 이런 번역 층을 **부패 방지 계층**이라고도 한다([다른 시스템과 데이터 맞추기](다른%20시스템과%20데이터%20맞추기.md)).
- 200 안에 실패가 들어 있는 API도 많다. 상태 코드와 내용을 **둘 다** 본다.
- 처음 보는 칸은 무시하고, 꼭 필요한 칸이 없으면 멈춘다.

### 잊기 쉬운 것
- **트랜잭션 안에서 부르지 않는다.** 상대가 느린 동안 DB 연결을 잡고 있다([스프링 트랜잭션 깊이 보기](../Spring/스프링%20트랜잭션%20깊이%20보기.md)).
- **클라이언트를 요청마다 새로 만들지 않는다.** 만들어 둔 연결을 다시 쓰지 못한다.
- **남긴다.** 걸린 시간, 상태 코드, 상대가 준 요청 번호. 토큰과 개인정보는 남기지 않는다.
- **사용자가 준 주소로 부르지 않는다.** 내부 서버를 부르게 만드는 공격(SSRF)이 된다.
- **끝나는 날을 적어 둔다.** 인증서, 키, API 버전은 어느 날 갑자기 끝난다.

### 시험하기
진짜 상대를 부르는 테스트는 느리고 가끔 깨진다. 위 예시처럼 **가짜 서버**를 띄워 느린 응답, 500, 이상한 내용을 일부러 만든다. 진짜와 맞는지는 시험용 환경에서 따로, 가끔 확인한다.

## 실무에서 자주 하는 실수
- **기본 시간 제한을 믿는다.** 기본값이 "끝없이"인 라이브러리도 있다. 위 `HttpClient`도 정하지 않으면 끝없이 기다릴 수 있다.
- **모든 오류를 다시 시도한다.** 400은 백 번 보내도 400이다.
- **오류 글을 사용자에게 그대로 보인다.** 상대의 내부 정보가 나갈 수 있다.
- **문서만 보고 만든다.** 첫날 실제로 한 번 불러 응답을 저장해 둔다.

## 스스로 확인할 질문
1. 결제 API가 시간 초과됐다. 화면에 "결제에 실패했습니다"라고 보이면 무엇이 문제인가?
2. 요청 시간 제한을 3초로 뒀는데 1분 동안 멈춘 요청이 있었다. 무엇을 의심하는가?
3. 상대가 새 상태값 `PARTIAL`을 말없이 추가했다. 좋은 코드는 어떻게 움직이는가?

<details>
<summary>해설 보기</summary>

1. 결제는 됐을 수 있다. 사용자가 다시 누르면 두 번 결제된다. "확인 중"으로 두고 조회 API로 결과를 확인한다.
2. 그 제한이 본문을 받는 시간까지 재는지 본다. 머리만 빨리 오고 본문이 천천히 오면 지나칠 수 있다. 여러 번 다시 시도해 합쳐진 시간인지도 본다.
3. "모름"으로 두고 알린다. 됐다고도 안 됐다고도 하지 않고 사람이 보게 한다.

</details>

## 이어서 읽기
- [확장과 장애 대비](확장과%20장애%20대비.md)
- [다른 시스템과 데이터 맞추기](다른%20시스템과%20데이터%20맞추기.md)
- [파일 업로드와 웹훅](파일%20업로드와%20웹훅.md)

## Reference
확인 날짜: 2027-01-02 (예시는 Java 17에서 이 PC 안의 가짜 서버로 실행. PC가 바쁘면 시간 초과가 더 나올 수 있다. 다른 버전과 라이브러리에서는 시간을 재는 범위가 다를 수 있다)
- [Java 17 - HttpClient.Builder](https://docs.oracle.com/en/java/javase/17/docs/api/java.net.http/java/net/http/HttpClient.Builder.html)
- [Java 17 - HttpRequest.Builder](https://docs.oracle.com/en/java/javase/17/docs/api/java.net.http/java/net/http/HttpRequest.Builder.html)
- [RFC 9110 - HTTP 의미](https://www.rfc-editor.org/rfc/rfc9110.html)
