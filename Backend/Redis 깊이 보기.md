# Redis 깊이 보기

> **한 줄 요약**: Redis는 **메모리에 있는 자료구조 서버**다. 빠른 까닭도, 조심할 까닭도 여기서 나온다. 알맞은 자료형을 고르고, 오래 걸리는 명령을 피하고, 사라져도 되는 것과 안 되는 것을 나눈다.

## 왜 필요한가
[캐시](캐시.md)로 시작하지만 순위표, 요청 수 제한, 잠금까지 맡기게 된다. 그러다 `KEYS *` 한 번에 전체가 멈추거나, 다시 켰더니 장바구니가 모두 사라지는 일을 겪는다.

## 핵심 개념

### 자료형 고르기
| 자료형 | 알맞은 일 | 명령 예 |
|---|---|---|
| String | 캐시 값, 숫자 세기 | `SET`, `INCR` |
| Hash | 항목이 있는 것(장바구니) | `HSET cart:7 사과 3` |
| List | 앞뒤로 넣고 빼는 줄 | `LPUSH`, `RPOP` |
| Set | 겹치지 않는 모음, 교집합 | `SADD`, `SINTER` |
| Sorted Set | 점수 순서(순위, 시간 순서) | `ZADD`, `ZRANGE` |
| Stream | 읽은 위치를 기억하는 기록 | `XADD`, `XREADGROUP` |

순위표를 DB에서 `ORDER BY`로 매번 뽑는 대신 Sorted Set에 두면 점수를 바꿀 때마다 자리가 정해진다. 하는 일을 Java로 흉내 내면 이렇다.

```java
import java.util.*;

public class Ranking {
    final Map<String, Integer> score = new HashMap<>();
    final TreeSet<String> order = new TreeSet<>(
        Comparator.comparing((String n) -> -score.get(n)).thenComparing(Comparator.naturalOrder()));

    void add(String name, int point) {                     // ZINCRBY
        if (score.containsKey(name)) order.remove(name);   // 점수를 바꾸기 전에 뺀다
        score.merge(name, point, Integer::sum);
        order.add(name);
    }
    List<String> top(int n) { return order.stream().limit(n).map(x -> x + "=" + score.get(x)).toList(); }

    public static void main(String[] args) {
        Ranking r = new Ranking();
        r.add("민수", 50); r.add("지영", 80); r.add("현우", 70);
        System.out.println(r.top(2));      // [지영=80, 현우=70]
        r.add("민수", 40);
        System.out.println(r.top(2));      // [민수=90, 지영=80]
    }
}
```

### 명령은 한 줄로 선다
명령은 기본적으로 **한 번에 하나씩** 실행된다. 그래서 `INCR`은 여러 서버가 동시에 불러도 숫자를 잃지 않는다. 대신 오래 걸리는 명령 하나가 **모두를 기다리게 한다.**

| 피할 것 | 대신 |
|---|---|
| `KEYS user:*` | `SCAN`으로 조금씩 |
| 큰 키를 `DEL` | `UNLINK`. 메모리를 뒤에서 돌려준다 |
| 원소가 수십만인 키를 통째로 읽기 | 나눠 담거나 범위로 읽는다 |

명령 하나는 나뉘지 않지만 **명령 두 개 사이에는 남이 끼어든다.** `GET`으로 읽고 계산해 `SET`하면 [동시성 문제](../OS/동기화와%20교착상태.md)가 그대로 생긴다. `INCR` 같은 한 명령으로 하거나, 여러 단계를 스크립트로 묶는다.

### 만료
```
SET session:42 "..." EX 1800
```

- 만료된 키는 누가 읽을 때 지우고, 나머지는 뒤에서 조금씩 찾아 지운다. 시각이 되는 순간 메모리가 비는 것은 아니다.
- **`SET`으로 다시 쓰면 만료가 사라진다.** 값을 바꿀 때 `EX`를 함께 주거나 `KEEPTTL`을 쓴다.
- `INCR` 뒤에 `EXPIRE`를 따로 부르면 그 사이에 죽었을 때 **영원히 남는 키**가 생긴다.
- 같은 시각에 한꺼번에 끝나지 않게 만료에 조금씩 다른 값을 더한다.

### 꺼지면 사라지는가
| 방식 | 하는 일 | 갑자기 꺼지면 |
|---|---|---|
| 없음 | 메모리에만 | 모두 사라진다 |
| RDB | 가끔 전체를 사진처럼 저장 | 마지막 사진 뒤의 몇 분을 잃는다 |
| AOF(`everysec`) | 쓰기 명령을 기록하고 1초마다 디스크로 | 1초 안팎을 잃을 수 있다 |

둘을 함께 켤 수도 있다. 복제본이 있어도 안심할 수 없다. 복제는 기본으로 **나중에** 따라오므로, 주 서버가 받았다고 답한 직후 죽으면 그 쓰기는 사라질 수 있다.

**잃으면 안 되는 것의 원본은 DB에 둔다.** Redis에는 다시 만들 수 있는 것을 둔다.

메모리가 가득 찼을 때 무엇을 버릴지(`maxmemory-policy`)는 서버 전체에 적용된다. 버려도 되는 캐시와 버리면 안 되는 작업 목록을 한 서버에 두지 않는다.

### 잠금으로 쓸 때
```
SET lock:order:7 <아무도 모르는 값> NX PX 30000
```

`NX`는 없을 때만 넣는다. 풀 때는 **내가 넣은 값인지 확인하고** 지워야 한다. 확인과 삭제도 한 번에 해야 하므로 스크립트로 묶는다. 그냥 지우면 시간이 지나 남이 잡은 잠금을 풀어 버린다.

그래도 구멍은 남는다. 내가 멈춘 사이 잠금이 끝나고 남이 들어왔는데, 깨어난 나는 아직 내 차례인 줄 알고 쓴다. 돈이나 재고처럼 틀리면 안 되는 곳은 **DB의 조건(버전 번호, 유니크 제약)이 마지막에 막아야 한다.** Redis 잠금은 같은 일을 두 번 하는 낭비를 줄이는 데 알맞다.

## 실무에서 자주 하는 실수
- **Redis가 죽으면 서비스도 죽는다.** 캐시라면 짧은 제한 시간을 두고 DB로 넘어가되, 한꺼번에 몰려 DB까지 죽지 않게 막는다.
- **한 키에 요청이 몰린다.** 서버를 늘려도 키 하나는 한 곳에 있다. 앱 안에 몇 초짜리 캐시를 더한다.
- **한 건씩 천 번 부른다.** 오가는 시간이 대부분이다. `MGET`이나 파이프라인으로 모은다.
- **만료 없는 키가 쌓인다.** 새 키를 만들 때마다 언제 사라지는지 적는다.
- **인터넷에 열어 둔다.** 내부망에만 두고 인증을 켠다.

## 스스로 확인할 질문
1. 요청 수 제한을 `GET → 비교 → SET`으로 만들었더니 한도를 넘긴다. 왜 그런가?
2. 세션을 Redis에만 두어도 되는가?
3. Redis 잠금을 잡고 재고를 줄였는데도 재고가 음수가 됐다. 어디서 막아야 했는가?

<details>
<summary>해설 보기</summary>

1. 여러 요청이 같은 값을 읽고 모두 통과한다. `INCR`의 결과로 판단한다. 처음 만들 때 만료를 거는 것까지 스크립트로 묶는다.
2. 사라지면 다시 로그인하면 되는 서비스라면 괜찮다. 다만 모두가 한꺼번에 로그인하는 부하를 견디는지 본다. 사라질 때 잃는 것이 크다면 저장 방식과 복제를 갖추거나 DB에 둔다.
3. DB에서 `UPDATE ... SET stock = stock - 1 WHERE id = ? AND stock >= 1`처럼 조건을 걸고, 바뀐 줄이 0이면 실패로 다룬다.

</details>

## 이어서 읽기
- [캐시](캐시.md)
- [요청 수 제한](요청%20수%20제한.md)
- [잠금과 MVCC](../Database/잠금과%20MVCC.md)

## Reference
확인 날짜: 2026-12-27 (Java 예시는 원리를 흉내 낸 것이고 실행했다. Redis 명령은 서버가 없어 실행하지 못하고 공식 문서와 대조했다)
- [Redis - Data types](https://redis.io/docs/latest/develop/data-types/)
- [Redis - Persistence](https://redis.io/docs/latest/operate/oss_and_stack/management/persistence/)
- [Redis - EXPIRE](https://redis.io/docs/latest/commands/expire/)
- [Redis - KEYS](https://redis.io/docs/latest/commands/keys/)
- [Redis - Distributed Locks](https://redis.io/docs/latest/develop/clients/patterns/distributed-locks/)
