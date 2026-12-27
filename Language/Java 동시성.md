# Java 동시성

> **한 줄 요약**: 스레드를 직접 만들지 말고 맡긴다. 기다리는 일은 함께 보내고, 함께 쓰는 값은 안전한 도구로 바꾸고, 큐와 시간에는 상한을 둔다.

## 왜 필요한가
화면 하나에 회원, 주문, 추천 API가 각각 200ms 걸린다. 차례로 부르면 600ms, 함께 부르면 200ms쯤이다. 하지만 잘못 쓰면 값이 가끔 틀리고, 큐가 쌓여 서버가 멈춘다. 원리는 [동기화와 교착상태](../OS/동기화와%20교착상태.md)에 있고, 여기서는 Java에서 쓰는 도구를 정리한다.

## 핵심 개념

### 무엇을 쓸까
| 하려는 일 | 도구 |
|---|---|
| 여러 일을 맡기고 결과 받기 | `ExecutorService` |
| 여러 결과를 합치기 | `CompletableFuture` |
| 기다리는 일이 아주 많다 | 가상 스레드 (21부터) |
| 숫자 하나를 함께 세기 | `AtomicInteger`, `LongAdder` |
| Map을 함께 쓰기 | `ConcurrentHashMap` |
| 여러 값을 한 묶음으로 바꾸기 | `synchronized`, `ReentrantLock` |

**가장 좋은 방법은 함께 쓰지 않는 것이다.** 바뀌지 않는 객체(`record`, `List.copyOf`)는 잠그지 않아도 안전하게 나눠 쓴다. 단, 안에 담은 값도 바뀌지 않아야 한다.

### 1. 스레드 풀: 일꾼과 대기 줄
```mermaid
flowchart LR
    A[새 작업] --> B{일꾼이 기본 수보다 적은가?}
    B -- 예 --> C[일꾼을 만들어 바로 실행]
    B -- 아니요 --> D{대기 줄에 자리가 있나?}
    D -- 예 --> E[줄에서 기다린다]
    D -- 아니요 --> F{최대 일꾼까지 여유가 있나?}
    F -- 예 --> G[일꾼을 더 부른다]
    F -- 아니요 --> H[거절한다]
```

**줄이 다 차야 일꾼을 더 부른다**는 순서가 핵심이다. `Executors.newFixedThreadPool`은 줄의 길이에 제한이 없다. 일이 밀려도 거절하지 않고 메모리에 계속 쌓는다. 서버에서는 상한을 정한다.

```java
import java.util.concurrent.*;

public class BoundedPool {
    public static void main(String[] args) throws Exception {
        ThreadPoolExecutor pool = new ThreadPoolExecutor(
                1, 2, 30, TimeUnit.SECONDS,              // 기본 1명, 최대 2명
                new ArrayBlockingQueue<>(1),             // 대기 1개
                new ThreadPoolExecutor.AbortPolicy());   // 넘치면 거절
        CountDownLatch hold = new CountDownLatch(1);
        int accepted = 0, rejected = 0;
        try {
            for (int i = 0; i < 5; i++) {
                try {
                    pool.execute(() -> {
                        try { hold.await(); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
                    });
                    accepted++;
                } catch (RejectedExecutionException e) {
                    rejected++;                          // 실제로는 503으로 알리거나 나중에 다시 한다
                }
            }
            System.out.println(accepted + " " + rejected);   // 3 2
        } finally {
            hold.countDown();
            pool.shutdown();                                 // 새 일은 받지 않고 하던 일은 마친다
            System.out.println(pool.awaitTermination(5, TimeUnit.SECONDS));   // true
        }
    }
}
```

일하는 2개와 기다리는 1개, 모두 3개만 받았다.

### 2. CompletableFuture: 함께 보내고 합치기
```java
import java.util.concurrent.*;

public class Dashboard {
    static String slow(String value, long ms) {
        try { Thread.sleep(ms); } catch (InterruptedException e) { Thread.currentThread().interrupt(); }
        return value;
    }

    public static void main(String[] args) {
        ExecutorService pool = Executors.newFixedThreadPool(3);
        try {
            long start = System.nanoTime();
            var user = CompletableFuture.supplyAsync(() -> slow("kim", 200), pool);
            var orders = CompletableFuture.supplyAsync(() -> slow("주문 3건", 200), pool);
            var picks = CompletableFuture.supplyAsync(() -> slow("추천", 5000), pool)
                    .completeOnTimeout("인기 상품", 300, TimeUnit.MILLISECONDS);   // 늦으면 대신할 값

            String page = user.thenCombine(orders, (u, o) -> u + ", " + o)
                    .thenCombine(picks, (left, p) -> left + ", " + p)
                    .orTimeout(1, TimeUnit.SECONDS)                              // 전체의 상한
                    .join();
            long ms = (System.nanoTime() - start) / 1_000_000;
            System.out.println(page);              // kim, 주문 3건, 인기 상품
            System.out.println(ms < 1000);         // true
        } finally {
            pool.shutdownNow();                    // 남은 일에 멈추라고 알린다
        }
    }
}
```

- **풀을 직접 넘긴다.** 넘기지 않으면 앱 전체가 함께 쓰는 공용 풀을 쓴다. 한 곳의 느린 호출이 다른 기능까지 막을 수 있다.
- **시간 초과는 기다리기를 멈출 뿐, 하던 일을 멈추지 않는다.** 위의 추천 작업도 `shutdownNow()`로 멈추라고 하기 전까지는 뒤에서 계속 돈다. 그래서 HTTP와 DB 호출 자체에도 시간 제한을 둔다.
- 꼭 필요한 것(회원)은 실패하게 두고, 없어도 되는 것(추천)만 대신할 값을 준다.

### 3. 가상 스레드: 기다리는 일이 많을 때 (21부터)
보통의 스레드는 운영체제의 스레드를 하나씩 차지해 수천 개만 돼도 부담이다. **가상 스레드**는 기다리는 동안 그 자리를 비워 주므로 훨씬 많이 만들 수 있다. 작업마다 하나씩 만들고 **풀에 모아 두지 않는다.**

```text
try (var executor = Executors.newVirtualThreadPerTaskExecutor()) {
    Future<String> user = executor.submit(() -> loadUser(1));      // 평범한 코드로 기다린다
    Future<String> orders = executor.submit(() -> loadOrders(1));
    show(user.get(), orders.get());
}
```

| 알아 둘 것 | 이유 |
|---|---|
| 계산은 빨라지지 않는다 | CPU 코어의 수는 그대로다 |
| 부르는 상대를 보호해야 한다 | 만 개가 한꺼번에 DB로 간다. `Semaphore`나 연결 풀로 동시에 가는 수를 막는다 |
| 21~23에서는 `synchronized` 안에서 오래 기다리지 않는다 | 운영체제 스레드를 붙잡았다. 24부터 거의 해결됐다 |

위 코드는 21 이상에서만 돈다. 여러 작업을 한 묶음으로 다루는 구조적 동시성(Structured Concurrency)은 25에서도 미리보기 기능이다.

### 4. 함께 쓰는 값
`count++`는 읽기, 더하기, 쓰기의 세 단계라서 두 스레드가 겹치면 하나가 사라진다. **확인하고 바꾸는 일은 한 번에** 해야 한다.

```java
import java.util.concurrent.*;
import java.util.concurrent.atomic.*;

public class SharedValues {
    public static void main(String[] args) throws Exception {
        AtomicInteger count = new AtomicInteger();
        ConcurrentHashMap<String, Integer> visits = new ConcurrentHashMap<>();
        AtomicInteger loaded = new AtomicInteger();
        ConcurrentHashMap<String, String> cache = new ConcurrentHashMap<>();

        ExecutorService pool = Executors.newFixedThreadPool(8);
        for (int i = 0; i < 1000; i++) {
            pool.execute(() -> {
                count.incrementAndGet();
                visits.merge("home", 1, Integer::sum);                  // 읽고 더하고 쓰기를 한 번에
                cache.computeIfAbsent("설정", k -> "값" + loaded.incrementAndGet());   // 한 번만 만든다
            });
        }
        pool.shutdown();
        if (!pool.awaitTermination(10, TimeUnit.SECONDS)) throw new IllegalStateException("끝나지 않았다");
        System.out.println(count.get());           // 1000
        System.out.println(visits.get("home"));    // 1000
        System.out.println(loaded.get());          // 1
    }
}
```

`ConcurrentHashMap`을 써도 `if (!map.containsKey(k)) map.put(k, v)`는 안전하지 않다. 확인과 넣기 사이에 다른 스레드가 끼어든다.

### 5. volatile은 "보이게" 할 뿐이다
한 스레드가 바꾼 값을 다른 스레드가 보지 못할 수 있다. `volatile`은 **마지막에 쓴 값을 보게** 한다. `count++`를 안전하게 만들어 주지는 않는다. "멈춰라" 같은 깃발에 쓴다.

### 6. 멈추라는 신호 존중하기
`InterruptedException`은 "그만하라"는 신호다. 잡아서 버리면 서버를 끌 때 작업이 끝나지 않는다. 처리할 수 없다면 `Thread.currentThread().interrupt()`로 신호를 되살린 뒤 빠져나온다.

## 실무에서 자주 하는 실수
- **요청마다 `new Thread()`나 새 풀을 만든다.** 풀은 앱이 시작할 때 만들어 함께 쓴다.
- **풀 안의 작업이 같은 풀의 다른 작업을 기다린다.** 모두가 기다리기만 하고 일할 스레드가 없어 멈춘다. 풀을 나누거나 기다리지 않게 잇는다.
- **`submit`한 작업의 오류를 보지 않는다.** `Future.get()`을 부르지 않으면 오류가 조용히 묻힌다.
- **스프링 빈의 필드에 요청의 값을 담는다.** 빈은 보통 하나를 모두가 함께 쓴다. 다른 사용자의 값이 섞인다.
- **`SimpleDateFormat`을 나눠 쓴다.** 안전하지 않다. `DateTimeFormatter`를 쓴다.
- **`@Transactional` 메서드 안에서 다른 스레드에 DB 작업을 맡긴다.** 트랜잭션은 보통 스레드에 묶여 있어 함께 되돌려지지 않는다.

## 스스로 확인할 질문
1. 일꾼이 10명인 풀에 `newFixedThreadPool`을 썼다. 외부 API가 멈추면 어떤 순서로 문제가 커지는가?
2. 재고가 1개일 때 `if (stock.get() > 0) stock.decrementAndGet();`은 안전한가? `AtomicInteger`를 썼는데도?
3. 서버를 가상 스레드로 바꿨더니 DB 오류가 늘었다. 왜 그런가?

<details>
<summary>해설 보기</summary>

1. 10명이 모두 응답을 기다리며 멈춘다. 새 일은 제한 없는 줄에 쌓이고, 사용자는 오래 기다리다 다시 눌러 일이 더 늘어난다. 결국 메모리가 찬다. 호출에 시간 제한을 두고, 줄에 상한을 두고, 넘치면 바로 거절해야 한다.
2. 안전하지 않다. 확인과 빼기 사이에 다른 스레드가 끼어들어 -1이 될 수 있다. `stock.updateAndGet`으로도 성공했는지 알기 어려우니, `compareAndSet`을 되풀이하거나 잠근다. 서버가 여러 대라면 DB에서 `UPDATE ... SET stock = stock - 1 WHERE id = ? AND stock > 0`을 하고 바뀐 행의 수를 본다.
3. 전에는 스레드 풀의 크기가 DB로 가는 요청 수를 저절로 막아 주었다. 그 제한이 사라져 많은 요청이 연결을 한꺼번에 기다리다 시간 초과가 난다. 연결 풀의 크기에 맞춰 `Semaphore` 등으로 동시에 가는 수를 제한한다.

</details>

## 이어서 읽기
- [Java](Java.md)
- [동기화와 교착상태](../OS/동기화와%20교착상태.md)
- [프로세스와 스레드](../OS/프로세스와%20스레드.md)
- [확장과 장애 대비](../Backend/확장과%20장애%20대비.md)

## Reference
확인 날짜: 2026-12-27
- [Java SE 25 - ThreadPoolExecutor](https://docs.oracle.com/en/java/javase/25/docs/api/java.base/java/util/concurrent/ThreadPoolExecutor.html)
- [Java SE 25 - CompletableFuture](https://docs.oracle.com/en/java/javase/25/docs/api/java.base/java/util/concurrent/CompletableFuture.html)
- [Oracle - Virtual Threads](https://docs.oracle.com/en/java/javase/25/core/virtual-threads.html)
- [JEP 491 - Synchronize Virtual Threads without Pinning (24)](https://openjdk.org/jeps/491)
- [JEP 505 - Structured Concurrency (Fifth Preview, 25)](https://openjdk.org/jeps/505)
