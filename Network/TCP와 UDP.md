# TCP와 UDP

> **한 줄 요약**: TCP는 순서대로 빠짐없이 전달하려고 애쓰고, UDP는 그냥 보낸다. 정확함이 중요하면 TCP, 늦은 데이터가 쓸모없으면 UDP를 고려한다.

## 왜 필요한가
`Connection refused`와 `Connection timed out`은 전혀 다른 문제다. 연결이 어떻게 맺어지는지 알면 어디를 볼지 바로 정할 수 있다.

## 핵심 개념

### 비교
| | TCP | UDP |
|---|---|---|
| 연결 | 먼저 연결을 맺는다 | 없이 바로 보낸다 |
| 순서와 유실 | 순서를 맞추고, 잃어버리면 다시 보낸다 | 보장하지 않는다 |
| 속도 조절 | 받는 쪽과 네트워크 상태에 맞춘다 | 없다. 필요하면 앱이 한다 |
| 데이터 경계 | 없다. 이어진 바이트 흐름이다 | 보낸 단위가 유지된다 |
| 쓰는 곳 | HTTP/1.1, HTTP/2, DB 연결 | DNS 조회, 실시간 음성·영상, HTTP/3(QUIC) |

HTTP/3은 UDP 위의 **QUIC**이 스트림별 순서와 재전송을 맡는다. "UDP라서 유실된다"가 아니라 그 일을 QUIC이 대신 하는 것이다.

### 연결 맺기: 3-way handshake
```mermaid
sequenceDiagram
    participant C as 클라이언트
    participant S as 서버
    C->>S: SYN (연결하고 싶어요)
    S->>C: SYN + ACK (좋아요, 저도요)
    C->>S: ACK (확인했어요)
    Note over C,S: 이제 데이터를 주고받는다
```

한 번 왕복해야 데이터를 보낼 수 있고, HTTPS는 TLS 왕복이 더해진다. 그래서 연결을 매번 새로 맺지 않고 **재사용**한다(keep-alive, 커넥션 풀).

### 오류 메시지로 좁히기
| 오류 | 뜻 | 먼저 볼 곳 |
|---|---|---|
| Connection refused | 서버까지 갔지만 그 포트를 듣는 프로그램이 없다 (방화벽이 거절할 때도 있다) | 앱이 떠 있는지, 포트가 맞는지 |
| Connection timed out | 응답이 전혀 없다 | 방화벽, 보안 그룹, 주소 |
| Connection reset | 상대가 연결을 갑자기 끊었다 | 상대 서버의 재시작, 유휴 연결 정리 시간 |
| Read timed out | 연결은 됐지만 답이 늦다 | 상대 서버의 처리 시간 |

### TIME_WAIT
먼저 연결을 끊은 쪽은 늦게 도착하는 데이터에 대비해 잠시(표준은 MSL의 2배) 연결 정보를 남긴다. 정상 동작이다. 다만 짧은 연결을 아주 많이 만들면 쓸 수 있는 포트가 모자랄 수 있다. 설정을 바꾸기 전에 **연결 재사용**부터 한다.

## 실무에서 자주 하는 실수
- **시간 제한을 정하지 않는다.** 라이브러리의 기본값이 무제한일 수 있다. 연결 시간과 읽기 시간을 따로 정한다.
- **요청마다 HTTP 클라이언트를 새로 만든다.** 연결을 재사용하지 못해 느리고 포트를 낭비한다.
- **유휴 시간이 서로 다르다.** 로드 밸런서가 60초 동안 유지하는데 앱이 30초에 끊으면 가끔 오류가 난다. 보통 뒤쪽 앱의 유지 시간을 더 길게 둔다.
- **TCP에서 한 번 보내면 한 번에 읽힌다고 믿는다.** 경계가 없으므로 나뉘거나 합쳐질 수 있다. 길이나 구분자를 정한다.

## 스스로 확인할 질문
1. 새로 띄운 서버에 접속하니 바로 `refused`가 났다. 방화벽보다 먼저 볼 것은?
2. 실시간 통화에 재전송이 꼭 좋은 것은 아닌 이유는?
3. 우리 서비스가 외부 API를 부를 때 연결을 재사용하고 있는가?

## 이어서 읽기
- [브라우저에 주소를 입력하면](브라우저에%20주소를%20입력하면.md)
- [OSI 7계층](OSI%207계층.md)
- [확장과 장애 대비](../Backend/확장과%20장애%20대비.md)

## Reference
확인 날짜: 2026-12-26
- [RFC 9293 - Transmission Control Protocol (TCP)](https://www.rfc-editor.org/rfc/rfc9293.html)
- [RFC 768 - User Datagram Protocol](https://www.rfc-editor.org/rfc/rfc768.html)
- [RFC 9000 - QUIC](https://www.rfc-editor.org/rfc/rfc9000.html)
- [AWS - Application Load Balancer 속성 (유휴 시간)](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/edit-load-balancer-attributes.html)
