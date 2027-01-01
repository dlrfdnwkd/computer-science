# 잠금과 MVCC

> **한 줄 요약**: DB는 옛 버전을 남겨 두어 읽는 사람과 쓰는 사람이 서로 기다리지 않게 한다(MVCC). 주로 같은 행을 함께 고칠 때 기다리므로, 트랜잭션은 짧게, 잠그는 순서는 똑같이 한다.

## 왜 필요한가
"가끔 주문이 30초씩 걸린다", "어제까지 되던 배치가 교착상태로 죽는다"는 대부분 잠금 이야기다. [격리 수준](트랜잭션과%20격리%20수준.md)이 "무엇이 보이는가"라면, 이 문서는 **"누가 누구를 기다리는가"**를 다룬다. 자세한 동작은 DB마다 다르며 여기서는 PostgreSQL을 기준으로 설명한다.

## 핵심 개념

### 모두 잠그면 왜 안 되나
읽을 때마다 잠그면 긴 보고서를 뽑는 동안 아무도 주문하지 못한다. 그래서 DB는 고칠 때 옛 값을 바로 지우지 않고 **새 버전을 하나 더 만든다.** 읽는 사람은 자기가 시작한 때의 버전을 본다. 이것이 MVCC(Multi-Version Concurrency Control, 여러 버전으로 동시에 다루기)다.

책에 비유하면, 개정판이 나와도 이미 옛 판을 읽던 사람은 읽던 책을 끝까지 읽는다.

```mermaid
sequenceDiagram
    participant A as 보고서 (읽기)
    participant D as DB
    participant B as 주문 (쓰기)
    A->>D: 시작. 재고를 읽는다
    D-->>A: 10
    B->>D: 재고를 9로 바꾸고 커밋
    Note over D: 10과 9, 두 버전이 함께 있다
    A->>D: 다시 읽는다
    D-->>A: 10 (Repeatable Read일 때)
    Note over A,B: 서로 기다리지 않았다
```

Read Committed에서는 **문장마다** 새로 보므로 두 번째에 9가 보인다.

### 버전을 고르는 규칙
각 버전에는 "누가 만들었는지"가 붙어 있다. 내가 바꾼 것과, 시작할 때 **이미 커밋된 것 중 가장 새것**을 고른다. 아주 줄이면 이런 코드다. 내가 바꾼 경우는 뺐다.

```java
import java.util.*;

public class Versions {
    record Version(int value, int createdBy) {}          // 이 값을 만든 트랜잭션 번호

    // 시작할 때 이미 커밋된 트랜잭션의 번호를 사진처럼 기억해 둔다
    static int read(List<Version> versions, Set<Integer> snapshot) {
        for (int i = versions.size() - 1; i >= 0; i--) {  // 새것부터 본다
            if (snapshot.contains(versions.get(i).createdBy())) return versions.get(i).value();
        }
        throw new NoSuchElementException("보이는 버전이 없다");
    }

    public static void main(String[] args) {
        Set<Integer> committed = new HashSet<>(Set.of(1));
        List<Version> stock = new ArrayList<>(List.of(new Version(10, 1)));

        Set<Integer> report = Set.copyOf(committed);      // 보고서가 시작한다
        stock.add(new Version(9, 2));                     // 2번이 고쳤지만 아직 커밋 전
        System.out.println(read(stock, Set.copyOf(committed)));   // 10
        committed.add(2);                                 // 2번 커밋
        System.out.println(read(stock, report));                  // 10
        System.out.println(read(stock, Set.copyOf(committed)));   // 9
    }
}
```

옛 버전은 아무도 보지 않게 되면 치운다. PostgreSQL에서는 이 청소를 `VACUUM`이라고 하고 보통 자동으로 돈다. **트랜잭션을 오래 열어 두면** 누군가 아직 볼 수 있으므로 치우지 못하고, 표가 계속 부풀어 느려진다.

### 그래도 기다리는 때
| 하려는 일 | 같은 행을 다른 사람이 고치는 중이면 |
|---|---|
| 그냥 `SELECT` | 기다리지 않는다. 옛 버전을 본다 |
| `UPDATE`, `DELETE` | **기다린다** |
| `SELECT ... FOR UPDATE` | **기다린다** |

잠금은 **트랜잭션이 끝날 때** 풀린다. 행을 고친 뒤 외부 결제 API를 3초 기다리면, 그 행을 고치려는 모두가 3초를 기다린다.

### 기다리는 방법 고르기
| 쓰는 말 | 잠겨 있으면 | 알맞은 때 |
|---|---|---|
| `FOR UPDATE` | 풀릴 때까지 기다린다 | 꼭 처리해야 할 때 |
| `FOR UPDATE NOWAIT` | 바로 오류를 낸다 | "다른 사람이 처리 중입니다"라고 알릴 때 |
| `FOR UPDATE SKIP LOCKED` | 건너뛰고 다음 행을 준다 | 여러 일꾼이 할 일을 나눠 가질 때 |

```sql
-- 여러 서버가 함께 돌려도 같은 일을 집지 않는다 (PostgreSQL)
BEGIN;
SELECT id FROM job WHERE status = 'READY'
ORDER BY id LIMIT 1
FOR UPDATE SKIP LOCKED;
-- 처리한 뒤
UPDATE job SET status = 'DONE' WHERE id = :id;
COMMIT;
```

건너뛴 행은 보이지 않으므로 합계를 내는 데는 쓰지 않는다. 처리가 오래 걸린다면 먼저 `RUNNING`으로 바꿔 커밋하고, 멈춘 일을 되돌리는 장치를 둔다.

### 교착상태: 서로 상대의 것을 기다린다
A가 1번을 잠그고 2번을 기다린다. B는 2번을 잠그고 1번을 기다린다. 영원히 끝나지 않으므로 DB가 알아채고 **한쪽을 오류로 끝낸다.**

가장 좋은 막는 법은 **모두가 같은 순서로 잠그는 것**이다. 계좌 이체라면 보내는 쪽부터가 아니라 번호가 작은 쪽부터 잠근다.

```java
import java.util.List;
import java.util.stream.Stream;

public class LockOrder {
    static List<Long> order(long from, long to) {
        return Stream.of(from, to).sorted().distinct().toList();   // 방향과 관계없이 작은 번호부터
    }

    public static void main(String[] args) {
        System.out.println(order(7, 3));   // [3, 7]
        System.out.println(order(3, 7));   // [3, 7]
    }
}
```

그래도 가끔은 난다. 끝난 쪽은 되돌려졌으므로 **트랜잭션을 처음부터** 몇 번만 다시 한다. 실패한 문장만 다시 하지 않는다.

### 멈췄을 때 보는 순서
1. 누가 누구를 막고 있는지 본다. PostgreSQL에는 `pg_stat_activity`와 `pg_blocking_pids()`가 있다.
2. 막고 있는 쪽이 무엇을 하는지 본다. `idle in transaction`이면 **커밋하지 않고 놀고 있는** 것이다. 앱의 버그일 때가 많다.
3. 끊기 전에 무엇을 하던 것인지 확인한다. 큰 배치를 끊으면 한 일이 모두 취소된다. PostgreSQL에서는 취소된 버전도 나중에 치워야 한다.
4. 기다리는 쪽에는 `lock_timeout`, 열어 둔 채 노는 트랜잭션에는 `idle_in_transaction_session_timeout`으로 상한을 둔다.

## 실무에서 자주 하는 실수
- **트랜잭션 안에서 외부 API를 부르거나 메일을 보낸다.** 그동안 잠금과 DB 연결을 함께 붙잡는다.
- **한 번에 100만 행을 고친다.** 끝날 때까지 모두 잠긴다. 몇천 행씩 나눠 커밋한다.
- **낮에 표의 구조를 바꾼다.** 표 전체를 잠그는 변경이 있다. 앞의 긴 조회를 기다리는 동안 뒤의 요청도 줄줄이 막힌다. [안전하게 바꾸는 법](스키마%20변경과%20백업.md)을 따른다.
- **"MVCC니까 동시에 고쳐도 안전하다"고 생각한다.** 읽고 계산한 뒤 저장하면 여전히 [하나가 사라질 수 있다](트랜잭션과%20격리%20수준.md).
- **DB 도구에서 자동 커밋을 끄고 자리를 비운다.** 고친 행이 계속 잠겨 있다.

## 스스로 확인할 질문
1. 2시간짜리 보고서 조회가 돌고 있다. 주문은 막히는가? 다른 문제는 없는가?
2. 쿠폰 1,000장을 선착순으로 준다. 쿠폰 행 하나의 남은 수를 줄이면 무엇이 문제인가?
3. 교착상태 오류를 잡아서 무시하면 어떻게 되는가?

<details>
<summary>해설 보기</summary>

1. 그냥 조회라면 주문은 막히지 않는다. 대신 2시간 동안 옛 버전을 치우지 못해 자주 바뀌는 표가 부풀고, DB의 CPU와 디스크를 함께 쓴다. 보고서는 읽기 복제본에서 돌리거나 미리 집계해 둔다. 복제본에서도 긴 조회는 취소될 수 있으니 설정을 확인한다.
2. 모두가 같은 행을 고치려고 줄을 선다. 한 번에 10ms면 1초에 100명뿐이다. 트랜잭션을 아주 짧게 하고, 그래도 모자라면 쿠폰을 1,000개의 행으로 만들어 `SKIP LOCKED`로 하나씩 집게 한다. 앞에서 [대기열](../Backend/메시지%20큐와%20이벤트.md)로 받는 방법도 있다.
3. 그 트랜잭션이 한 일은 모두 되돌려졌는데 성공한 것처럼 보인다. 주문이 조용히 사라진다. 처음부터 다시 하고, 정해진 횟수를 넘으면 실패를 알린다.

</details>

## 이어서 읽기
- [상태와 이력 다루기](../Backend/상태와%20이력%20다루기.md)
- [트랜잭션과 격리 수준](트랜잭션과%20격리%20수준.md)
- [동기화와 교착상태](../OS/동기화와%20교착상태.md)
- [배치와 예약 작업](../Backend/배치와%20예약%20작업.md)
- [서버 장애 대응](../Backend/서버%20장애%20대응.md)

## Reference
확인 날짜: 2026-12-27
- [PostgreSQL - Introduction to MVCC](https://www.postgresql.org/docs/current/mvcc-intro.html)
- [PostgreSQL - Explicit Locking](https://www.postgresql.org/docs/current/explicit-locking.html)
- [PostgreSQL - SELECT (NOWAIT, SKIP LOCKED)](https://www.postgresql.org/docs/current/sql-select.html)
- [PostgreSQL - Client Connection Defaults (lock_timeout 등)](https://www.postgresql.org/docs/current/runtime-config-client.html)
- [PostgreSQL - Hot Standby](https://www.postgresql.org/docs/current/hot-standby.html)
- [PostgreSQL - Routine Vacuuming](https://www.postgresql.org/docs/current/routine-vacuuming.html)
