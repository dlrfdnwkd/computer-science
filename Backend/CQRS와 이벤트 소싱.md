# CQRS와 이벤트 소싱

> **한 줄 요약**: CQRS는 **바꾸는 쪽과 보는 쪽의 모델을 나누는 것**, 이벤트 소싱은 **지금 값 대신 일어난 일을 모두 저장하는 것**이다. 함께 자주 나오지만 따로 쓸 수 있다. 대개는 조회용 SQL을 나누는 정도로 시작하고, 저장소 분리와 이벤트 소싱은 꼭 필요한 곳에만 쓴다.

## 왜 필요한가
주문을 만들 때는 한도와 재고 같은 규칙이 중요하고, 주문 목록을 볼 때는 회원 이름과 배송 상태까지 한 번에 빨리 나와야 한다. 한 모델로 둘을 만족시키려다 둘 다 불편해지는 때가 있다.

## 핵심 개념

### CQRS: 나누는 정도를 고른다
CQRS는 Command Query Responsibility Segregation, 곧 명령(바꾸기)과 조회(보기)의 책임 나누기다. 꼭 DB를 둘로 나눈다는 뜻이 아니다.

| 정도 | 하는 일 | 값 |
|---|---|---|
| 1. 코드만 | 바꿀 때는 도메인 객체, 볼 때는 SQL로 화면에 맞는 값을 바로 읽는다 | 거의 없다 |
| 2. 보는 표를 따로 | 같은 DB에 목록용 표를 만들어 함께 고친다 | 고칠 곳이 는다 |
| 3. 저장소를 따로 | 이벤트로 검색 엔진 등에 옮긴다 | **늦게 보인다.** 어긋남을 찾고 다시 만들 방법이 필요하다 |

**1번부터** 한다. JPA로 저장하고 목록은 MyBatis나 SQL로 읽는 것도 이미 1번이다. 마틴 파울러도 대부분의 시스템에서 CQRS가 위험한 복잡함을 더한다고 주의를 준다.

3번에서는 주문 직후 목록에 내 주문이 없을 수 있다. 저장한 결과를 화면에 바로 보여 주거나, 방금 바꾼 사람만 원본에서 읽게 한다.

### 이벤트 소싱: 통장처럼 저장한다
통장은 잔액만 적지 않고 들어오고 나간 일을 모두 적는다. 잔액은 그것을 더한 결과다.

```java
import java.util.*;

public class EventSourcing {
    sealed interface Event permits Deposited, Withdrawn {}
    record Deposited(long won) implements Event {}
    record Withdrawn(long won) implements Event {}
    record Snapshot(long balance, int version) {}

    static long apply(long balance, Event e) {                 // 이미 일어난 일이므로 거절하지 않는다
        if (e instanceof Deposited d) return Math.addExact(balance, d.won());
        if (e instanceof Withdrawn w) return Math.subtractExact(balance, w.won());
        throw new IllegalStateException();
    }
    static class Account {
        private final List<Event> log = new ArrayList<>();     // 덧붙이기만 한다
        long balance(int upTo) {
            long b = 0;
            for (Event e : log.subList(0, upTo)) b = apply(b, e);
            return b;
        }
        void deposit(long won) {
            if (won <= 0) throw new IllegalArgumentException("금액은 1원 이상");
            Math.addExact(balance(log.size()), won);           // 합계가 넘치면 적기 전에 멈춘다
            log.add(new Deposited(won));
        }
        void withdraw(long won) {                              // 규칙은 적기 전에 확인한다
            if (won <= 0) throw new IllegalArgumentException("금액은 1원 이상");
            if (balance(log.size()) < won) throw new IllegalStateException("잔액 부족");
            log.add(new Withdrawn(won));
        }
        Snapshot snapshot() { return new Snapshot(balance(log.size()), log.size()); }
        long from(Snapshot s) {                                // 중간 저장부터 이어서 센다
            long b = s.balance();
            for (Event e : log.subList(s.version(), log.size())) b = apply(b, e);
            return b;
        }
    }
    public static void main(String[] args) {
        Account a = new Account();
        a.deposit(10000);
        a.withdraw(3000);
        Snapshot s = a.snapshot();
        a.deposit(500);
        System.out.println(a.balance(3) + " " + a.balance(1) + " " + a.from(s));       // 7500 10000 7500
        try {
            a.withdraw(99999);
        } catch (IllegalStateException e) {
            System.out.println(e.getMessage() + ", 기록 " + a.log.size() + "개");        // 잔액 부족, 기록 3개
        }
    }
}
```

**좋은 점**: 왜 이 값이 되었는지 알 수 있고, 어느 때의 모습이든 다시 만들 수 있고, 새로운 통계를 옛 기록으로도 만들 수 있다.

**치르는 값**
- 이벤트는 **고치지 않는다.** 잘못됐으면 통장처럼 정정하는 일을 새로 적는다.
- 몇 년 전 모양의 이벤트도 계속 읽을 수 있어야 한다. 이름과 뜻을 쉽게 바꾸지 못한다.
- 다시 셀 때 **메일과 결제를 또 보내면 안 된다.** 상태를 만드는 일과 바깥에 하는 일을 나눈다.
- 목록과 검색에는 따로 만든 보는 표가 필요하다. 그래서 CQRS와 함께 나온다.
- 개인정보를 지워 달라는 요청과 부딪친다. 이름과 전화번호는 이벤트에 넣지 않고 다른 표에 두어 지울 수 있게 한다.
- 두 요청이 동시에 적으면 잔액보다 많이 나갈 수 있다. 계좌 번호와 순번에 유니크 제약을 걸어, 늦은 쪽이 다시 읽고 해 보게 한다.

### 이벤트라는 말이 가리키는 것
| | 목적 | 지워도 되나 |
|---|---|---|
| 이벤트 소싱의 이벤트 | **원본 자료** | 안 된다 |
| 메시지 큐의 이벤트 | 다른 곳에 **알리기** | 처리하면 지워도 된다 |
| 변경 이력 표 | **살펴보기**. 원본은 따로 있다 | 보관 규칙에 따른다 |

메시지를 주고받는다고 이벤트 소싱은 아니다. **누가 언제 바꿨는지만 알면 된다면 변경 이력 표로 충분하다.** 많은 요구가 여기서 끝난다.

## 언제 쓰는가
| 요구 | 먼저 볼 것 |
|---|---|
| 목록이 느리다 | 인덱스, 화면용 SQL, 캐시 |
| 누가 바꿨는지 남겨야 한다 | 변경 이력 표 |
| 글 속의 낱말을 찾는다 | 검색 엔진에 복사(CQRS 3번) |
| 돈, 포인트처럼 **모든 움직임**이 곧 업무다 | 거래 내역 표. 커지면 이벤트 소싱 |

쓰더라도 전체가 아니라 **한 부분**에만 쓴다. 포인트는 이벤트 소싱, 회원 정보는 보통 표여도 된다.

## 실무에서 자주 하는 실수
- **`OrderUpdated` 하나로 모두 적는다.** 왜 바뀌었는지가 사라진다. `주소를 바꿈`, `취소함`처럼 일어난 일을 적는다.
- **보는 표를 다시 만들 방법이 없다.** 한 번 어긋나면 고칠 수 없다. 처음부터 다시 만드는 작업을 준비한다.
- **보는 쪽 자료로 규칙을 확인한다.** 늦은 자료라 재고가 있다고 잘못 안다. 규칙은 원본에서 확인한다.

## 스스로 확인할 질문
1. 조회용 SQL을 따로 쓰고 있다. 이것도 CQRS인가?
2. 이벤트가 백만 개인 계좌의 잔액을 어떻게 빨리 구하는가?
3. 출금 이벤트의 금액이 잘못 저장됐다. 고쳐 쓰면 안 되는 까닭은?

<details>
<summary>해설 보기</summary>

1. 가장 가벼운 모습이라고 볼 수 있다. 바꾸는 모델과 보는 모델을 나눴기 때문이다. 대부분은 이 정도에서 멈춰도 된다.
2. 중간 저장(스냅숏)을 두고 그 뒤의 것만 더한다. 중간 저장은 언제든 다시 만들 수 있는 사본이다.
3. 그 값을 보고 이미 처리한 곳들과 어긋나고, 무슨 일이 있었는지 알 수 없게 된다. 정정 이벤트를 더한다.

</details>

## 이어서 읽기
- [상태와 이력 다루기](상태와%20이력%20다루기.md)
- [도메인 주도 설계](../Design/도메인%20주도%20설계.md)
- [메시지 큐와 이벤트](메시지%20큐와%20이벤트.md)
- [아웃박스와 사가 만들기](아웃박스와%20사가%20만들기.md)

## Reference
확인 날짜: 2027-01-01 (예시는 Java 17에서 실행)
- [Martin Fowler - CQRS](https://martinfowler.com/bliki/CQRS.html)
- [Martin Fowler - Event Sourcing](https://martinfowler.com/eaaDev/EventSourcing.html)
