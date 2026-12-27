# DB 연결 풀

> **한 줄 요약**: DB 연결은 만드는 데 시간이 들어 미리 만들어 돌려쓴다. 많을수록 빠른 것이 아니다. 작게 두고, 빨리 돌려주고, 기다리는 시간에 상한을 둔다.

## 왜 필요한가
"DB는 한가한데 API가 멈췄다"의 흔한 원인이 연결 풀이다. 모두가 연결을 기다리느라 멈춘 것이다. 풀의 크기를 늘리면 잠깐 나아 보이지만, 진짜 원인을 숨기거나 DB까지 무너뜨릴 수 있다.

## 핵심 개념

### 도서관의 책 열 권
연결은 도서관 책과 같다. 다 읽으면 반납하고 다음 사람이 본다. 책이 모자랄 때 먼저 볼 것은 책의 수가 아니라 **빌려 가서 돌려주지 않는 사람**이다.

```mermaid
flowchart LR
    R[요청] --> Q{남은 연결이<br>있나?}
    Q -- 예 --> U[빌려서 쿼리] --> B[돌려준다]
    Q -- 아니요 --> W[기다린다]
    W -- 누가 돌려주면 --> U
    W -- 정한 시간이 지나면 --> E[오류]
```

### 몇 개가 알맞은가
필요한 수는 **초당 쓰는 횟수 × 한 번 쥐고 있는 시간**이다.

| 초당 트랜잭션 | 쥐고 있는 시간 | 평균 필요한 연결 |
|---|---|---|
| 200 | 10ms | 2 |
| 200 | 50ms | 10 |
| 200 | 2초 (안에서 외부 API를 부름) | **400** |

셋째 줄은 풀을 키울 문제가 아니라 외부 호출을 트랜잭션 밖으로 빼야 할 문제다.

DB는 동시에 일하는 연결이 CPU와 디스크가 감당할 만큼을 넘으면 서로 자리를 바꾸느라 오히려 느려진다. HikariCP 문서는 시작점으로 `코어 수 × 2 + 디스크 수`를 소개한다. 4코어 DB라면 10개 안팎이다. 어림값일 뿐이니 [부하 테스트](성능%20측정과%20부하%20테스트.md)로 정한다.

**서버 수를 꼭 곱한다.** 풀이 20개인 서버가 10대면 DB에는 200개가 붙는다. 배포하는 동안에는 옛 서버와 새 서버가 함께 떠서 더 늘어난다. DB의 최대 연결 수(PostgreSQL의 `max_connections`)보다 넉넉히 작아야 한다. 서버가 아주 많다면 앞에 PgBouncer 같은 연결 중계기를 두기도 한다.

### 자주 쓰는 설정 (HikariCP)
스프링 부트가 기본으로 쓰는 풀이다.

| 설정 | 뜻 | 생각할 점 |
|---|---|---|
| `maximumPoolSize` | 가장 많이 만들 수 | 기본 10. 근거 없이 늘리지 않는다 |
| `connectionTimeout` | 연결을 기다리는 상한 | 기본 30초. 사용자가 기다릴 수 있는 시간보다 짧게 |
| `maxLifetime` | 연결 하나를 쓰는 최대 시간 | DB나 방화벽이 끊는 시간보다 몇 초 짧게 |
| `leakDetectionThreshold` | 오래 쥐고 있으면 경고 | 돌려주지 않는 코드를 찾을 때 켠다 |

### 돌려주지 않으면 생기는 일
```java
import java.util.concurrent.*;

public class PoolDemo {
    static class Pool {
        private final Semaphore free;
        Pool(int size) { free = new Semaphore(size, true); }

        Conn borrow(long waitMs) throws InterruptedException {
            if (!free.tryAcquire(waitMs, TimeUnit.MILLISECONDS)) throw new IllegalStateException("연결을 기다리다 시간 초과");
            return new Conn();
        }

        class Conn implements AutoCloseable {
            private boolean closed;
            public void close() {                        // 두 번 닫아도 한 번만 돌려준다
                if (!closed) { closed = true; free.release(); }
            }
        }
    }

    public static void main(String[] args) throws Exception {
        Pool pool = new Pool(2);
        for (int i = 0; i < 100; i++) {
            try (Pool.Conn c = pool.borrow(50)) { /* 쿼리 */ }   // 오류가 나도 돌려준다
        }
        System.out.println("100번 모두 성공");             // 100번 모두 성공

        pool.borrow(50);                                  // 돌려주지 않는 코드
        pool.borrow(50);
        try {
            pool.borrow(50);
        } catch (IllegalStateException e) {
            System.out.println(e.getMessage());           // 연결을 기다리다 시간 초과
        }
    }
}
```

연결 2개로 100번을 처리했지만, 두 번 돌려주지 않자 바로 멈췄다. 직접 연결을 다룰 때는 반드시 `try (...)`를 쓴다.

### 스스로를 기다리는 교착
한 요청이 연결을 **두 개** 쓰면 위험하다. 풀이 10개일 때 10명이 하나씩 쥐고 두 번째를 기다리면 시간 제한이 될 때까지 모두 멈춘다. 스프링의 `REQUIRES_NEW`가 대표적이다. 바깥 트랜잭션의 연결을 쥔 채 새 연결을 빌린다.

되도록 하나만 쓰게 바꾼다. 어렵다면 HikariCP 문서의 `스레드 수 × (한 스레드가 쓰는 연결 수 - 1) + 1`이 교착을 피하는 최소 크기다. 10명이 2개씩이면 11개다.

### 모자랄 때 보는 순서
1. **기다리는 수와 쥐고 있는 시간**을 본다. HikariCP는 쓰는 중, 노는 중, 기다리는 수를 숫자로 내보낸다.
2. 쥐고 있는 시간이 길면 느린 쿼리, 트랜잭션 안의 외부 호출, [잠금 대기](../Database/잠금과%20MVCC.md)를 찾는다.
3. 쥐고 있는 시간은 짧은데 요청이 많고 DB에 여유가 있을 때만 풀을 조금 늘린다.
4. DB가 이미 바쁘면 풀이 아니라 쿼리를 줄이거나 [캐시](캐시.md)를 쓴다.

## 실무에서 자주 하는 실수
- **풀을 200으로 늘려 "해결"한다.** 기다리는 곳이 앱에서 DB로 옮겨 갔을 뿐이다.
- **`@Transactional`을 넓게 건다.** 파일 올리기나 메일 보내기까지 감싸면 그동안 연결을 쥔다.
- **스프링의 `open-in-view`를 모르고 쓴다.** JPA를 쓰면 기본으로 켜져 있어, 응답을 다 만들 때까지 연결을 쥐고 있을 수 있다.
- **배치와 화면이 같은 풀을 쓴다.** 배치가 연결을 다 가져가면 화면이 멈춘다. 풀을 나눈다.
- **가상 스레드로 바꾸고 DB로 가는 수를 막지 않는다.** 스레드는 만 개, 연결은 열 개라 기다리는 줄만 길어진다. 풀을 키우지 말고 [`Semaphore`로 동시에 가는 수를 제한한다](../Language/Java%20동시성.md).

## 스스로 확인할 질문
1. 풀이 10개이고 트랜잭션 하나가 20ms다. 이론으로 초당 몇 번까지 처리하는가?
2. 트랜잭션 안에서 부르는 외부 API가 느려지자 관계없는 화면까지 멈췄다. 왜 그런가?
3. 새벽마다 첫 요청이 "연결이 끊겼다"로 실패한다. 무엇을 보겠는가?

<details>
<summary>해설 보기</summary>

1. 연결 하나가 1초에 50번이므로 500번이다. 실제로는 요청이 고르게 오지 않으니 그보다 일찍 기다림이 생긴다.
2. 외부 API를 기다리는 트랜잭션이 연결을 모두 쥐고 있어서, 같은 풀을 쓰는 다른 화면이 연결을 얻지 못한다. 외부 호출을 트랜잭션 밖으로 빼고 짧은 시간 제한을 둔다.
3. 밤새 쓰지 않은 연결을 DB나 방화벽이 끊었는데 풀은 모르는 경우다. `maxLifetime`을 그쪽의 제한보다 짧게 잡고, 쉬는 연결을 가끔 확인하는 `keepaliveTime`을 살펴본다. 지금 HikariCP는 기본이 각각 30분과 2분이다. 이 값을 끄거나 늘렸는지, DB나 방화벽의 제한이 이보다 짧은지 본다.

</details>

## 이어서 읽기
- [잠금과 MVCC](../Database/잠금과%20MVCC.md)
- [스프링 핵심](스프링%20핵심.md)
- [성능 측정과 부하 테스트](성능%20측정과%20부하%20테스트.md)
- [서버 장애 대응](서버%20장애%20대응.md)

## Reference
확인 날짜: 2026-12-27
- [HikariCP](https://github.com/brettwooldridge/HikariCP)
- [HikariCP - About Pool Sizing](https://github.com/brettwooldridge/HikariCP/wiki/About-Pool-Sizing)
- [HikariCP - MBean Monitoring](https://github.com/brettwooldridge/HikariCP/wiki/MBean-(JMX)-Monitoring-and-Management)
- [Spring - Transaction Propagation](https://docs.spring.io/spring-framework/reference/data-access/transaction/declarative/tx-propagation.html)
- [Spring Boot - SQL Databases](https://docs.spring.io/spring-boot/reference/data/sql.html)
- [PgBouncer - Features](https://www.pgbouncer.org/features.html)
- [PostgreSQL - Connections and Authentication](https://www.postgresql.org/docs/current/runtime-config-connection.html)
