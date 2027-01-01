# Java는 어떻게 바뀌었나: 8에서 25까지

> **한 줄 요약**: 자바는 "적을 것이 많은 언어"에서 **데이터는 짧게, 경우는 빠짐없이** 적는 언어로 바뀌었다. 8의 람다, 17의 `record`와 `sealed`, 21의 패턴 `switch`와 가상 스레드를 알면 옛 코드와 새 코드를 모두 읽는다.

## 왜 필요한가
회사에는 자바 8 코드가 남아 있기도 하고, 17이나 21을 쓰는 프로젝트도 있다. AI는 버전을 섞어서 코드를 써 주기도 한다. 어느 문법이 **언제부터** 되는지 알아야 오류를 이해하고, 옛 코드를 어디까지 고칠지 정할 수 있다.

## 핵심 개념

### 큰 줄기
```mermaid
flowchart LR
    A["8 (2014)<br>람다, 스트림, Optional"] --> B["11 (2018)<br>var, HttpClient"]
    B --> C["17 (2021)<br>record, sealed, 텍스트 블록"]
    C --> D["21 (2023)<br>패턴 switch, 가상 스레드"]
    D --> E["25 (2025)<br>지금의 LTS"]
```

새 버전은 여섯 달마다 나온다. 그림의 다섯은 여러 회사가 **오래 지원하는 버전**(LTS)이라 실무에서 주로 만난다. 지원 기간은 JDK를 내는 곳마다 다르다.

| 문법 | 정식으로 들어온 버전 |
|---|---|
| 람다, 스트림, `Optional`, `java.time` | 8 |
| `List.of` | 9 |
| `var` | 10 |
| 화살표 `switch` | 14 |
| 텍스트 블록 `"""` | 15 |
| `record`, `instanceof` 패턴 | 16 |
| `sealed` | 17 |
| `switch` 패턴, `record` 풀기, 가상 스레드 | 21 |

"미리 보기"(preview)로 먼저 나온 뒤 몇 버전 지나 정식이 된다. 미리 보기는 바뀌거나 사라질 수 있어 운영 코드에는 쓰지 않는다.

### 같은 일을 옛날과 지금으로
```java
import java.util.*;
import java.util.stream.*;

public class ThenNow {
    // 옛날: 값 두 개를 담으려고 이만큼 적었다
    static final class OldItem {
        private final String name; private final int price;
        OldItem(String name, int price) { this.name = name; this.price = price; }
        String getName() { return name; }
        int getPrice() { return price; }
        @Override public boolean equals(Object o) {
            if (!(o instanceof OldItem)) return false;
            OldItem other = (OldItem) o;
            return price == other.price && name.equals(other.name);
        }
        @Override public int hashCode() { return Objects.hash(name, price); }
    }

    // 지금: 같은 뜻이고 toString도 생긴다
    record Item(String name, int price) {}

    // 결제 결과는 이 셋뿐이다
    sealed interface Pay permits Done, Declined, Unknown {}
    record Done(String receipt) implements Pay {}
    record Declined(String reason) implements Pay {}
    record Unknown() implements Pay {}

    static String message(Pay p) {                       // 17에서 쓰는 법
        if (p instanceof Done d) return "결제됨 " + d.receipt();
        if (p instanceof Declined d) return "거절: " + d.reason();
        return "확인 중";
    }

    static int days(String month) {
        return switch (month) {                          // 값을 돌려주고, 아래로 흘러내리지 않는다
            case "2월" -> 28;
            case "4월", "6월", "9월", "11월" -> 30;
            default -> 31;
        };
    }

    public static void main(String[] args) {
        System.out.println(new OldItem("펌프", 300).equals(new OldItem("펌프", 300)));   // true
        System.out.println(new Item("펌프", 300).equals(new Item("펌프", 300)));         // true
        System.out.println(new Item("펌프", 300));                                      // Item[name=펌프, price=300]

        List<Item> items = List.of(new Item("펌프", 300), new Item("볼트", 5), new Item("모터", 200));
        List<String> old = new ArrayList<>();
        for (Item i : items) if (i.price() >= 100) old.add(i.name());
        Collections.sort(old);
        var now = items.stream().filter(i -> i.price() >= 100).map(Item::name).sorted().toList();
        System.out.println(old.equals(now));                                            // true

        System.out.println(message(new Declined("한도 초과")));                           // 거절: 한도 초과
        System.out.println(days("4월"));                                                // 30
    }
}
```

반복문이 틀린 것은 아니다. 조건이 복잡하거나 중간에 멈춰야 하면 반복문이 더 잘 읽힌다.

### 21에서 달라지는 것
`sealed`와 `switch`가 만나면 **빠뜨린 경우를 컴파일러가 찾아 준다.**

```java
// 자바 21부터. 이 PC에는 17뿐이라 실행하지 못했다
static String message(Pay p) {
    return switch (p) {
        case Done(String receipt) -> "결제됨 " + receipt;      // record를 바로 풀어 꺼낸다
        case Declined(String reason) -> "거절: " + reason;
        case Unknown() -> "확인 중";
    };                                                       // default가 없어도 된다
}
```

나중에 `Refunded`를 더하면 이 `switch`가 컴파일되지 않는다. 고쳐야 할 곳을 사람이 아니라 컴파일러가 알려 준다. 그래서 여기에 `default`를 넣으면 이 도움이 사라진다.

**가상 스레드**는 기다리는 일이 많은 서버에서 스레드를 아끼지 않고 쓰게 한다. 계산이 빨라지는 것은 아니다([Java 동시성](Java%20동시성.md)).

### 어디까지 써도 될까
빌드 설정에 적힌 버전이 기준이다. Gradle의 `toolchain`이나 Maven의 `maven.compiler.release`를 본다. 내 PC에 설치된 JDK가 아니라 **이 설정과 운영 서버의 버전**이 정한다.

### 버전을 올릴 때
1. **테스트부터** 갖춘다. 없으면 중요한 흐름 몇 개만이라도 만든다.
2. **라이브러리를 먼저** 올린다. 대개 자바보다 바이트코드를 다루는 옛 라이브러리가 막힌다.
3. 오래 지원하는 버전으로 한 칸씩 간다. 11에서 빠진 것(`javax.xml.bind` 같은 묶음)과, 17에서 막힌 JDK 내부 접근이 흔히 걸린다.
4. 먼저 **옛 문법 그대로** 새 버전에서 돌린다. 문법을 새로 바꾸는 것은 그다음이다.
5. 글자 인코딩을 확인한다. 18부터 기본값이 UTF-8이라, 윈도우에서 만든 옛 파일이 깨질 수 있다.

스프링 부트 3은 17 이상이 필요하고, `javax.*`가 `jakarta.*`로 바뀐 것은 자바가 아니라 Jakarta EE의 변화다. 둘을 나눠서 진행하면 어디서 깨졌는지 찾기 쉽다.

## 실무에서 자주 하는 실수
- **모두 `record`로 바꾼다.** 바뀌는 값을 담는 JPA 엔티티에는 맞지 않는다. 요청과 응답, 계산 결과에 쓴다.
- **`var`를 어디에나 쓴다.** `var result = service.process()`는 무엇인지 알 수 없다. 오른쪽만 보고 알 때 쓴다.
- **`record` 안의 목록은 바뀌지 않는다고 믿는다.** 칸을 바꿀 수 없을 뿐 목록은 고칠 수 있다. 만들 때 `List.copyOf`로 복사한다.
- **AI가 준 21 문법을 17 프로젝트에 붙인다.** 지시에 버전을 적는다.

## 스스로 확인할 질문
1. 동료의 PC에서는 되는데 빌드 서버에서는 `switch` 패턴이 오류다. 무엇을 확인하는가?
2. `sealed`의 `switch`에 `default -> "알 수 없음"`을 넣었다. 무엇을 잃는가?
3. 자바 8 프로젝트를 21로 올리면서 모든 코드를 새 문법으로 바꾸자는 의견이 있다. 어떻게 답하는가?

<details>
<summary>해설 보기</summary>

1. 빌드 설정과 빌드 서버의 JDK 버전이다. 17에서 이 문법은 미리 보기라 그냥은 쓸 수 없다.
2. 새 경우를 더해도 컴파일이 된다. 고쳐야 할 곳을 놓치고 "알 수 없음"이 운영에서 나온다.
3. 나눠서 한다. 먼저 버전만 올려 그대로 도는지 확인한다. 새 문법은 그 뒤 고칠 일이 있는 파일부터 쓴다. 한꺼번에 하면 깨졌을 때 까닭을 가를 수 없다.

</details>

## 이어서 읽기
- [Java](Java.md)
- [Java 제네릭 이해하기](Java%20제네릭%20이해하기.md)
- [레거시 코드 고치기](../Design/레거시%20코드%20고치기.md)

## Reference
확인 날짜: 2027-01-02 (첫 예시는 Java 17에서 실행)
- [Oracle - Java SE 지원 일정](https://www.oracle.com/java/technologies/java-se-support-roadmap.html)
- [JEP 361 - switch 식](https://openjdk.org/jeps/361)
- [JEP 378 - 텍스트 블록](https://openjdk.org/jeps/378)
- [JEP 394 - instanceof 패턴](https://openjdk.org/jeps/394)
- [JEP 395 - record](https://openjdk.org/jeps/395)
- [JEP 409 - sealed](https://openjdk.org/jeps/409)
- [JEP 440 - record 패턴](https://openjdk.org/jeps/440)
- [JEP 441 - switch 패턴](https://openjdk.org/jeps/441)
- [JEP 444 - 가상 스레드](https://openjdk.org/jeps/444)
- [JEP 320 - 11에서 빠진 묶음](https://openjdk.org/jeps/320)
- [JEP 400 - UTF-8 기본값](https://openjdk.org/jeps/400)
- [JEP 403 - JDK 내부 접근 막기](https://openjdk.org/jeps/403)
- [Spring Boot 3.5 - 필요한 버전](https://docs.spring.io/spring-boot/3.5/system-requirements.html)
