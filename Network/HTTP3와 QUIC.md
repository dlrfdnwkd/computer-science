# HTTP/3와 QUIC

> **한 줄 요약**: HTTP/3는 TCP 대신 **UDP 위에 새로 만든 QUIC**을 쓴다. 하나가 빠져도 나머지가 기다리지 않고, 연결이 빨리 열리고, 와이파이에서 LTE로 바뀌어도 이어 갈 수 있다. 대부분은 앞단의 CDN이나 프록시에서 켜면 된다.

## 왜 필요한가
[HTTP/2](HTTP%20핵심.md)는 연결 하나로 여러 파일을 섞어 보낸다. 그런데 TCP는 **순서대로** 건네주는 약속이라, 앞의 조각 하나가 빠지면 이미 도착한 다른 파일의 조각까지 기다린다. 신호가 나쁜 휴대폰에서 이 문제가 드러난다.

## 핵심 개념

### 하나가 빠졌을 때
그림(A), 글(B), 스크립트(C)의 조각을 섞어 보내다 A의 첫 조각이 빠졌다. 다시 도착하기 전까지 앱이 받을 수 있는 것을 견준다.

```java
import java.util.*;

public class HeadOfLine {
    record Packet(int number, String stream, int part) {}

    public static void main(String[] args) {
        List<Packet> arrived = new ArrayList<>();
        int n = 0;
        for (int part = 1; part <= 2; part++)
            for (String s : List.of("A", "B", "C")) arrived.add(new Packet(++n, s, part));
        arrived.remove(0);                                        // A의 첫 조각이 사라졌다

        List<String> tcp = new ArrayList<>(), quic = new ArrayList<>();
        int next = 1;
        Map<String, Integer> nextOf = new HashMap<>();
        for (Packet p : arrived) {
            if (p.number() == next) { tcp.add(p.stream() + p.part()); next++; }              // 전체의 순서를 지킨다
            if (p.part() == nextOf.getOrDefault(p.stream(), 1)) {                            // 스트림 안의 순서만 지킨다
                quic.add(p.stream() + p.part());
                nextOf.merge(p.stream(), 2, (a, b) -> a + 1);
            }
        }
        System.out.println("HTTP/2 (TCP): " + tcp);              // HTTP/2 (TCP): []
        System.out.println("HTTP/3 (QUIC): " + quic);            // HTTP/3 (QUIC): [B1, C1, B2, C2]
    }
}
```

TCP는 1번이 다시 올 때까지 아무것도 건네지 못한다. QUIC은 어느 조각이 어느 스트림의 것인지 알기 때문에 B와 C를 먼저 건넨다. A의 둘째 조각은 QUIC에서도 기다린다. **순서를 없앤 것이 아니라 좁힌 것이다.**

### 달라진 것
| | HTTP/2 | HTTP/3 |
|---|---|---|
| 아래층 | TCP + TLS | QUIC(UDP). TLS 1.3이 안에 들어 있다 |
| 새 연결 | TCP와 TLS를 차례로 맺는다 | 한 번에 맺어 왕복이 준다 |
| 다시 연결 | TLS 1.3이면 0-RTT를 쓸 수 있지만 TCP의 왕복은 남는다 | 첫 요청을 바로 실어 보낼 수도 있다(0-RTT) |
| 조각이 빠지면 | 모든 스트림이 기다린다 | 그 조각에 실린 스트림만 기다린다 |
| 네트워크가 바뀌면 | 끊기고 다시 맺는다 | 연결 번호로 이어 갈 수 있다 |

TCP는 주소와 포트로 연결을 알아본다. 와이파이를 벗어나 주소가 바뀌면 다른 연결이 된다. QUIC은 **연결 번호(Connection ID)** 로 알아보므로 이어 갈 수 있다.

메서드, 상태 코드, 헤더의 뜻은 그대로다. **앱 코드는 고칠 것이 거의 없다.**

UDP를 쓴 까닭은 빨라서가 아니다. 새 프로토콜은 중간의 공유기와 방화벽을 지나지 못하는 일이 많고, TCP는 운영체제 안에 있어 고치기 어렵다. 어디서나 지나가는 UDP 위에 필요한 기능을 새로 쌓은 것이다. 빠진 것을 다시 보내고 속도를 조절하는 일은 QUIC이 직접 한다.

### 브라우저가 알아내는 방법
```mermaid
sequenceDiagram
    브라우저->>서버: HTTP/2로 첫 요청
    서버-->>브라우저: 응답 + Alt-Svc: h3=":443"
    브라우저->>서버: 다음에는 QUIC으로 시도
    Note over 브라우저,서버: 안 되면 HTTP/2를 계속 쓴다
```

서버가 "HTTP/3도 됩니다"라고 `Alt-Svc` 헤더로 알려 준다. DNS의 HTTPS 레코드로 미리 알리는 방법도 있다. UDP가 막힌 곳에서는 HTTP/2로 돌아가야 하므로 **둘 다 켜 둔다.**

### 켤 값어치가 있는가
| 상황 | 기대 |
|---|---|
| 휴대폰 사용자, 먼 나라, 신호가 나쁜 곳 | 도움이 될 수 있다 |
| 유선이고 가까운 사무실 | 거의 차이 없다 |
| 서버끼리의 안쪽 통신 | 대개 필요 없다. 연결을 오래 두고 쓴다 |
| 느린 까닭이 DB나 큰 그림 | 소용없다. 그것부터 고친다 |

CDN을 쓴다면 설정 하나로 되는 일이 많다. 직접 한다면 UDP 443을 방화벽과 로드 밸런서에서 열고, 켜기 전후로 **실제 사용자의** 느린 쪽(p75, p95)을 견준다.

## 실무에서 자주 하는 실수
- **TCP 443만 연다.** HTTP/3가 조용히 안 되고 HTTP/2로 돈다. 오류가 없어 모르고 지나간다.
- **0-RTT로 결제 요청을 받는다.** 엿들은 사람이 같은 요청을 **다시 보낼 수** 있다. 아무것도 바꾸지 않는 조회(GET 등)에만 쓰거나 꺼 둔다.
- **사용자를 IP로 알아본다.** 연결은 그대로인데 IP가 바뀔 수 있다. 로그인 정보로 알아본다.
- **내 PC에서 빨라졌는지 본다.** 조각이 거의 빠지지 않는 곳에서는 차이가 보이지 않는다.

## 스스로 확인할 질문
1. HTTP/2도 여러 파일을 섞어 보내는데 왜 한 조각에 모두 멈추는가?
2. UDP는 도착을 보장하지 않는다. 그럼 HTTP/3로 받은 파일은 깨질 수 있는가?
3. 관리자 화면이 느리다. HTTP/3를 켜자는 의견에 무엇을 먼저 묻겠는가?

<details>
<summary>해설 보기</summary>

1. 섞은 것은 HTTP/2가 알지만, 그 아래의 TCP는 모두 한 줄로 본다. 빈 자리를 채우기 전에는 뒤의 것을 위로 올려 주지 않는다.
2. 아니다. QUIC이 빠진 조각을 다시 보내고 순서를 맞춘다. 앱이 보기에는 TCP와 같다.
3. 어디서 시간이 가는지 묻는다. 서버가 응답을 만드는 시간이 대부분이라면 전송 방법은 상관없다.

</details>

## 이어서 읽기
- [HTTP 핵심](HTTP%20핵심.md)
- [TCP와 UDP](TCP와%20UDP.md)
- [브라우저에 주소를 입력하면](브라우저에%20주소를%20입력하면.md)

## Reference
확인 날짜: 2026-12-27 (Java 예시는 원리를 흉내 낸 것이고 실행했다. 실제 HTTP/3 서버로 재지는 않았다)
- [RFC 9000 - QUIC](https://www.rfc-editor.org/rfc/rfc9000.html)
- [RFC 9001 - QUIC의 TLS(0-RTT와 재전송 공격)](https://www.rfc-editor.org/rfc/rfc9001.html)
- [RFC 9114 - HTTP/3](https://www.rfc-editor.org/rfc/rfc9114.html)
- [RFC 8470 - HTTP에서 Early Data 쓰기](https://www.rfc-editor.org/rfc/rfc8470.html)
- [nginx - QUIC과 HTTP/3](https://nginx.org/en/docs/quic.html)
