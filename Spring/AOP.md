# AOP

> **한 줄 요약**: AOP(Aspect-Oriented Programming, 관점 지향 프로그래밍)는 시간 재기, 트랜잭션, 권한처럼 **여러 곳에 똑같이 필요한 일을 한곳에 모으는 방법**이다. 스프링은 진짜 객체 앞에 대리인(프록시)을 세워 이 일을 한다.

## 왜 필요한가
메서드 50개에 "시작 시각 재기, 실행, 걸린 시간 기록"을 복사해 넣었다고 하자. 기록 모양을 바꾸려면 50곳을 고쳐야 하고, 정작 업무 코드는 묻혀 보이지 않는다. `@Transactional`이 한 줄로 끝나는 것도 AOP 덕분이다. 원리를 알면 "붙였는데 왜 안 되지?"를 풀 수 있다.

## 핵심 개념

### 용어를 쉬운 말로
건물 경비원에 비유한다. 방(메서드)마다 경비를 두지 않고, 입구에서 정해진 방으로 가는 사람만 확인한다.

| 용어 | 뜻 | 비유 |
|---|---|---|
| Aspect(관점) | 공통 일을 모은 클래스 | 경비 업무 |
| Advice(조언) | 실제로 하는 일과 그 시점 | 신분증 확인, 들어갈 때 |
| Pointcut(지점 고르기) | 어디에 적용할지 | 3층 방만 |
| Join point(끼어들 수 있는 곳) | 스프링에서는 메서드 실행 | 방에 들어가는 순간 |
| Target(대상) | 진짜 일을 하는 객체 | 방 안의 담당자 |

### 언제 끼어들까
| 종류 | 시점 |
|---|---|
| `@Before` | 실행 전 |
| `@AfterReturning` | 잘 끝난 뒤 |
| `@AfterThrowing` | 예외가 났을 때 |
| `@After` | 어느 쪽이든 끝난 뒤 |
| `@Around` | 앞뒤를 모두 감싼다. 가장 강력하다 |

할 수 있는 것 중 **가장 약한 것**을 쓴다. `@Around`는 `proceed()`를 부르지 않으면 진짜 메서드가 실행되지 않는다. 실수할 거리가 그만큼 많다.

### 걸린 시간 재기
어디에 적용할지는 전용 어노테이션으로 고르는 편이 안전하다. 코드만 봐도 무언가 붙어 있음을 알 수 있다.

```java
@Retention(RetentionPolicy.RUNTIME)
@Target(ElementType.METHOD)
public @interface Timed {}

@Aspect
@Component
public class TimedAspect {
    private static final Logger log = LoggerFactory.getLogger(TimedAspect.class);

    @Around("@annotation(com.example.Timed)")
    public Object measure(ProceedingJoinPoint point) throws Throwable {
        long start = System.nanoTime();
        try {
            return point.proceed();                       // 진짜 메서드. 결과를 꼭 돌려준다
        } finally {                                       // 예외가 나도 기록한다
            log.info("{} {}ms", point.getSignature().toShortString(), (System.nanoTime() - start) / 1_000_000);
        }
    }
}
```

부트 4에서는 `spring-boot-starter-aspectj`를 더한다. 예전 이름은 `spring-boot-starter-aop`다.

이름으로 고르는 `execution(* com.example.order..*Service.*(..))`도 있다. 넓게 잡히므로 패키지나 이름을 바꿀 때 **조용히 빠지거나 더 걸릴 수 있다.**

### 여러 개가 겹치면: 순서
양파처럼 바깥 껍질부터 들어가 안에서 밖으로 나온다. 재시도와 트랜잭션을 함께 쓰면 순서가 결과를 바꾼다. 스프링 없이 원리를 본다.

```java
import java.util.*;
import java.util.function.*;

public class AdviceOrder {
    interface Advice { String around(Supplier<String> next); }

    static final List<String> log = new ArrayList<>();
    static int tries;

    static final Advice TRANSACTION = next -> {
        log.add("시작");
        try { String r = next.get(); log.add("커밋"); return r; }
        catch (RuntimeException e) { log.add("롤백"); throw e; }
    };
    static final Advice RETRY = next -> {
        try { return next.get(); }
        catch (RuntimeException e) { log.add("다시"); return next.get(); }
    };

    static String run(List<Advice> outerFirst) {
        log.clear();
        tries = 0;
        Supplier<String> call = () -> {                       // 진짜 메서드: 첫 번째는 실패한다
            if (++tries == 1) throw new IllegalStateException("교착상태");
            return "저장함";
        };
        for (int i = outerFirst.size() - 1; i >= 0; i--) {    // 안쪽부터 감싼다
            Advice a = outerFirst.get(i);
            Supplier<String> inner = call;
            call = () -> a.around(inner);
        }
        call.get();
        return String.join(" → ", log);
    }

    public static void main(String[] args) {
        System.out.println(run(List.of(RETRY, TRANSACTION)));      // 시작 → 롤백 → 다시 → 시작 → 커밋
        System.out.println(run(List.of(TRANSACTION, RETRY)));      // 시작 → 다시 → 커밋
    }
}
```

첫 줄이 맞다. 실패한 트랜잭션을 버리고 **새 트랜잭션에서** 다시 한다. 둘째 줄은 이미 망가진 트랜잭션 안에서 다시 하므로, 실제 DB라면 또 실패하거나 커밋할 때 롤백된다.

`@Order`의 숫자가 **작을수록 바깥**이다. 적지 않으면 순서가 정해지지 않는다. 직접 만든 관점이라면 순서를 적거나, 재시도는 바깥 클래스에 트랜잭션은 안쪽 클래스에 둔다. 스프링 7의 `@Retryable`은 `@Transactional`과 함께 붙여도 재시도가 바깥이다.

### 되지 않는 경우
스프링 AOP는 대리인이 전화를 대신 받는 방식이다. 대리인을 거치지 않으면 아무 일도 일어나지 않는다.

| 상황 | 이유 |
|---|---|
| 같은 클래스에서 `this.save()`로 부른다 | 이미 안에 들어와 있어 대리인을 지나지 않는다 |
| `private` 메서드 | 대리인이 덮어쓸 수 없다 |
| `final` 클래스나 메서드 | 상속해서 덮어쓸 수 없다(CGLIB 방식) |
| `new`로 만든 객체 | 스프링이 대리인을 세워 줄 기회가 없다 |

대리인은 두 가지 방법으로 만든다. 인터페이스를 따라 만드는 JDK 방식과, 클래스를 상속해 만드는 CGLIB 방식이다. 스프링 부트의 기본은 CGLIB다. 첫째 경우의 자세한 예는 [스프링 핵심](../Backend/스프링%20핵심.md)에 있다.

### 직접 만들까, 있는 것을 쓸까
| 하고 싶은 일 | 먼저 볼 것 |
|---|---|
| 트랜잭션 | `@Transactional` |
| 캐시 | `@Cacheable` |
| 권한 | `@PreAuthorize` |
| 재시도, 동시에 실행되는 수 제한 | `@Retryable`, `@ConcurrencyLimit` (스프링 프레임워크 7부터 기본 포함. `@EnableResilientMethods`로 켠다) |
| 걸린 시간 | Micrometer의 `@Observed`, `@Timed` |

직접 만드는 것은 우리 팀만의 규칙(감사 기록 등)이 있을 때다.

### 쓰지 말아야 할 때
**업무 규칙은 AOP에 숨기지 않는다.** "VIP면 할인"이 관점 안에 있으면 주문 코드를 아무리 읽어도 할인이 보이지 않는다. 없애도 업무 결과가 같은 일(기록, 시간, 트랜잭션 경계)인지 물어보면 가르기 쉽다. 두세 곳에서만 쓰는 공통 코드라면 메서드로 빼는 것이 낫다.

## 실무에서 자주 하는 실수
- **`proceed()`의 결과를 돌려주지 않는다.** 부른 쪽은 `null`을 받는다.
- **`@Around`에서 예외를 삼킨다.** 실패했는데 성공으로 보이고, 트랜잭션 안쪽이라면 커밋까지 된다.
- **인자를 모두 기록한다.** 비밀번호와 개인정보가 로그에 남는다.
- **되돌릴 수 없는 메서드에 재시도를 붙인다.** 결제가 두 번 된다. [멱등](../Backend/API%20설계와%20멱등성.md)한 것에만 붙인다.
- **관점에 요청마다 다른 값을 필드로 둔다.** 관점도 빈이라 모두가 함께 쓴다.

## 스스로 확인할 질문
1. `@Timed`를 붙인 메서드를 같은 클래스의 다른 메서드에서 불렀더니 기록이 없다. 왜 그런가?
2. 관점에서 예외를 잡아 기록만 하고 `null`을 돌려주게 했다. `@Transactional`이 그 바깥에 있다면 DB는 어떻게 되는가?
3. "주문 금액이 10만 원 이상이면 승인 요청"을 AOP로 만들자는 의견이 나왔다. 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. `this`로 부른 것이라 프록시를 거치지 않았다. 메서드를 다른 빈으로 옮긴다.
2. 트랜잭션은 예외를 보지 못해 정상으로 여기고 커밋한다. 절반만 저장된 채 남을 수 있다. 기록한 뒤 다시 던진다.
3. 반대한다. 업무 규칙이라 주문 코드에서 보여야 한다. 서비스에서 `approval.requestIfNeeded(order)`처럼 부르거나, 주문이 만들어졌다는 이벤트를 받아 처리한다.

</details>

## 이어서 읽기
- [필터와 인터셉터의 차이](필터와%20인터셉터의%20차이.md)
- [스프링 핵심](../Backend/스프링%20핵심.md)
- [스프링이 요청을 처리하는 과정](스프링이%20요청을%20처리하는%20과정.md)
- [디자인 패턴](../Design/디자인%20패턴.md)
- [관측성](../Backend/관측성.md)

## Reference
확인 날짜: 2026-12-27
- [Spring Framework - AOP Concepts](https://docs.spring.io/spring-framework/reference/core/aop/introduction-defn.html)
- [Spring Framework - Proxying Mechanisms](https://docs.spring.io/spring-framework/reference/core/aop/proxying.html)
- [Spring Framework - Declaring Advice](https://docs.spring.io/spring-framework/reference/core/aop/ataspectj/advice.html)
- [Spring Framework - Resilience Features](https://docs.spring.io/spring-framework/reference/core/resilience.html)
- [Spring Boot - Aspect-Oriented Programming](https://docs.spring.io/spring-boot/reference/features/aop.html)
