# Java: 특징과 문법

> **한 줄 요약**: Java는 타입을 미리 적고 컴파일러가 검사하는 언어다. 코드가 조금 길지만, 여러 사람이 오래 고치는 서버 프로그램에서 실수를 일찍 찾아 준다.

## 어떤 언어인가
| 특징 | 뜻 | 덕분에 / 대신 |
|---|---|---|
| 정적 타입 | 변수의 종류를 실행 전에 정한다 | 오타와 잘못된 값을 컴파일할 때 찾는다 / 적을 것이 많다 |
| JVM 위에서 실행 | `.java` → `.class`(바이트코드) → JVM이 실행 | 같은 파일이 윈도와 리눅스에서 돈다 / 시작이 조금 느리다 |
| 클래스 중심 | 메서드는 클래스나 인터페이스 안에 둔다 | 구조가 비슷비슷해 읽기 쉽다 |
| 가비지 컬렉션 | 쓰지 않는 객체를 알아서 치운다 | 메모리를 직접 풀지 않는다 / [가끔 멈춘다](JVM과%20가비지%20컬렉션.md) |

**어디에 쓰나**: 스프링으로 만드는 서버, 대규모 데이터 처리, 안드로이드의 오래된 코드. 잠깐 쓸 스크립트에는 Python이 편하다.

**버전**: 오래 지원하는 버전(LTS) 가운데 최근 것은 17, 21, 25다(8과 11도 LTS지만 오래됐다). 새 프로젝트라면 25, 라이브러리가 아직이라면 21을 본다. 이 문서의 예시는 **17에서도 돌아가고**, 더 새로운 문법에는 버전을 적었다.

```mermaid
flowchart LR
    A[Hello.java] -- javac --> B[Hello.class 바이트코드]
    B -- java --> C[JVM]
    C --> D[윈도, 리눅스, macOS]
```

## 실행하기
```java
public class Hello {
    public static void main(String[] args) {
        System.out.println("안녕");   // 안녕
    }
}
```

`Hello.java`로 저장하고 `java Hello.java`를 실행한다. 한글이 깨지면 JDK 21 이상을 쓴다. 17이라면 `java -Dfile.encoding=UTF-8 Hello.java`로 실행한다.

`public class`가 있는 예시는 그 이름으로 파일을 만든다. 나머지 짧은 예시는 `main` 안에 통째로 넣고, `import` 줄은 파일 맨 위로 옮긴다. `unreported exception` 오류가 나면 `main(String[] args)` 뒤에 `throws Exception`을 붙인다. `jshell`에서는 여러 줄로 이어지는 스트림을 한 줄로 붙여 쓴다. Java 25부터는 연습할 때 `void main() { IO.println("안녕"); }`만 써도 된다.

## 문법

### 1. 변수와 타입
```java
int count = 3;                    // 정수. 약 ±21억까지
long big = 3_000_000_000L;        // 더 큰 정수. 끝에 L
double ratio = 0.5;               // 소수. 돈 계산에는 쓰지 않는다
boolean ok = true;
char first = '가';                 // 글자 하나는 작은따옴표
String name = "kim";              // 글자열은 큰따옴표

var city = "서울";                 // 오른쪽을 보고 타입을 정한다. 타입이 없는 것이 아니다
final int max = 10;               // 다시 넣을 수 없다

System.out.println(count / 2);    // 1
System.out.println(count / 2.0);  // 1.5
System.out.println(Integer.MAX_VALUE + 1);   // -2147483648
```

- **정수끼리 나누면 소수점 아래를 버린다.** 하나를 `double`로 바꾼다.
- 범위를 넘으면 오류 없이 **엉뚱한 값**이 된다. 음수일 수도 양수일 수도 있어서 `x < 0`으로는 찾지 못한다. 걱정되면 `Math.addExact`를 쓴다.

**타입은 두 종류다.** `int`, `double`, `boolean` 같은 **기본 타입**은 값을 직접 담는다. `String`, 배열, 클래스 같은 **참조 타입**은 객체가 있는 곳을 가리킨다.

```java
int[] a = {1, 2};
int[] b = a;                      // 복사가 아니라 같은 배열을 가리킨다
b[0] = 99;
System.out.println(a[0]);         // 99
```

### 2. 글자열과 비교
```java
String a = new String("java");
String b = new String("java");
System.out.println(a == b);             // false
System.out.println(a.equals(b));        // true

String s = "a,b,c";
System.out.println(s.length());         // 5
System.out.println(s.toUpperCase());    // A,B,C
System.out.println(String.join("-", s.split(",")));   // a-b-c
System.out.println("%s님, %d원".formatted("kim", 5000));   // kim님, 5000원

String json = """
        {
          "name": "kim"
        }
        """;                            // 여러 줄 글자열 (15부터)
System.out.println(json.lines().count());   // 3
```

`==`는 **같은 객체인지**, `equals`는 **내용이 같은지** 본다. 글자열과 객체는 `equals`로 비교한다.

### 3. 조건과 반복
```java
int score = 85;
if (score >= 90) {
    System.out.println("A");
} else if (score >= 80) {
    System.out.println("B");            // B
} else {
    System.out.println("C");
}

String day = "토";
String kind = switch (day) {            // 값을 돌려주는 switch (14부터)
    case "토", "일" -> "주말";
    default -> "평일";
};
System.out.println(kind);               // 주말

for (int i = 0; i < 3; i++) System.out.print(i + " ");
System.out.println();                   // 0 1 2
for (String x : new String[]{"가", "나"}) System.out.print(x);
System.out.println();                   // 가나

int n = 3;
while (n > 0) n--;
System.out.println(n);                  // 0
System.out.println(score > 60 ? "통과" : "탈락");   // 통과
```

### 4. 컬렉션: 여러 개 담기
| 종류 | 언제 | 자주 쓰는 구현 |
|---|---|---|
| `List` | 순서가 있고 같은 값도 된다 | `ArrayList` |
| `Set` | 같은 값을 한 번만 | `HashSet` |
| `Map` | 이름으로 찾기 | `HashMap` |
| `Deque` | 앞뒤로 넣고 빼기 (큐, 스택) | `ArrayDeque` |

```java
import java.util.*;

List<String> names = new ArrayList<>(List.of("lee", "kim"));
names.add("park");
Collections.sort(names);
System.out.println(names);                        // [kim, lee, park]

Map<String, Integer> stock = new HashMap<>();
stock.put("사과", 3);
stock.merge("사과", 2, Integer::sum);              // 있으면 더하고 없으면 넣는다
System.out.println(stock.get("사과"));             // 5
System.out.println(stock.getOrDefault("배", 0));   // 0

for (Map.Entry<String, Integer> e : stock.entrySet()) {
    System.out.println(e.getKey() + "=" + e.getValue());   // 사과=5
}

try {
    List.of(1, 2).add(3);                         // List.of는 바꿀 수 없다
} catch (UnsupportedOperationException e) {
    System.out.println("바꿀 수 없다");             // 바꿀 수 없다
}
```

`<String>` 자리를 **제네릭**이라고 한다. 무엇을 담는지 적어 두면 다른 것을 넣을 때 컴파일러가 막는다.

### 5. 클래스와 객체
```java
public class AccountExample {
    static class Account {
        private long balance;                       // 밖에서 직접 못 바꾼다
        private final String owner;

        Account(String owner) {                     // 생성자: 만들 때 한 번 실행된다
            this.owner = owner;
        }

        void deposit(long amount) {
            if (amount <= 0) throw new IllegalArgumentException("0보다 커야 한다");
            balance += amount;
        }

        @Override public String toString() {
            return owner + ": " + balance;
        }
    }

    public static void main(String[] args) {
        Account a = new Account("kim");
        a.deposit(1000);
        System.out.println(a);                      // kim: 1000
    }
}
```

| 단어 | 뜻 |
|---|---|
| `private` / `public` | 이 클래스 안에서만 / 어디서나 |
| (아무것도 없음) / `protected` | 같은 패키지에서만 / 같은 패키지와 상속한 클래스에서 |
| `static` | 객체를 만들지 않고 클래스 이름으로 쓴다. 모두가 함께 쓴다 |
| `final` | 변수는 다시 넣을 수 없고, 메서드는 바꿔 만들 수 없고, 클래스는 상속할 수 없다 |

### 6. 인터페이스와 상속
**인터페이스**는 "이런 일을 할 수 있다"는 약속이고 `implements`로 지킨다. **상속**은 있는 클래스를 물려받는 것이고 `extends`로 적는다. 클래스는 하나만 물려받지만 인터페이스는 여러 개를 지킬 수 있다.

```java
import java.util.List;

public class GreetExample {
    interface Greeter { String greet(); }           // 할 수 있는 일만 적는다

    static class Person implements Greeter {
        protected final String name;
        Person(String name) { this.name = name; }
        @Override public String greet() { return "안녕, " + name; }
    }

    static class Student extends Person {
        Student(String name) { super(name); }       // 부모의 생성자를 부른다
        @Override public String greet() { return super.greet() + " 학생"; }   // 바꿔 만든다
    }

    public static void main(String[] args) {
        List<Greeter> all = List.of(new Person("kim"), new Student("lee"));
        for (Greeter g : all) System.out.println(g.greet());
        // 안녕, kim
        // 안녕, lee 학생
    }
}
```

부르는 쪽은 `Greeter`만 안다. 실제로 어느 `greet()`가 실행될지는 객체가 정한다(**다형성**). 언제 인터페이스를 나누는지는 [SOLID](../Design/SOLID.md)에, 상속보다 조합이 나은 때는 [객체지향](../Design/객체지향.md)에 있다.

### 7. record, enum, sealed
```java
public class ShapeExample {
    enum Size { SMALL, LARGE }                      // 정해진 값만

    record Point(int x, int y) {}                   // 값을 담는 클래스를 한 줄로 (16부터)

    sealed interface Shape permits Circle, Square {}   // 구현할 수 있는 것을 정해 둔다 (17부터)
    record Circle(double r) implements Shape {}
    record Square(double side) implements Shape {}

    static double area(Shape s) {
        if (s instanceof Circle c) return Math.PI * c.r() * c.r();   // 확인과 변환을 한 번에
        if (s instanceof Square q) return q.side() * q.side();
        throw new IllegalArgumentException();
    }

    public static void main(String[] args) {
        System.out.println(new Point(1, 2));                          // Point[x=1, y=2]
        System.out.println(new Point(1, 2).equals(new Point(1, 2)));  // true
        System.out.println(Size.valueOf("LARGE").ordinal());          // 1
        System.out.println(area(new Square(3)));                      // 9.0
    }
}
```

Java 21부터는 `switch (s) { case Circle c -> ...; case Square q -> ...; }`로 쓴다. 종류를 하나 빠뜨리면 **컴파일이 안 된다.**

### 8. 람다와 스트림
**람다**는 이름 없는 짧은 함수다. **스트림**은 목록을 거르고 바꾸고 모으는 흐름이다.

```java
import java.util.*;
import java.util.stream.*;

record Order(String user, int amount) {}
List<Order> orders = List.of(new Order("kim", 3000), new Order("lee", 1000), new Order("kim", 500));

List<Integer> big = orders.stream()
        .filter(o -> o.amount() >= 1000)            // 거르기
        .map(Order::amount)                         // 바꾸기
        .sorted()
        .toList();
System.out.println(big);                            // [1000, 3000]

Map<String, Integer> total = orders.stream()
        .collect(Collectors.groupingBy(Order::user, TreeMap::new, Collectors.summingInt(Order::amount)));
System.out.println(total);                          // {kim=3500, lee=1000}
```

단순한 반복이라면 `for`가 더 읽기 쉽다. 스트림 안에서 바깥의 목록을 고치지 않는다.

### 9. null과 Optional
아무것도 가리키지 않는 값이 `null`이다. `null`에 점을 찍으면 `NullPointerException`이 난다.

```java
import java.util.*;

Map<Integer, String> users = Map.of(1, "kim");
Optional<String> found = Optional.ofNullable(users.get(2));
System.out.println(found.map(String::toUpperCase).orElse("없음"));   // 없음
System.out.println(Objects.requireNonNullElse(users.get(1), "없음"));   // kim
```

`Optional`은 **"없을 수 있다"는 것을 돌려주는 타입으로 알리는 것**이다. 필드나 매개변수에는 보통 쓰지 않는다. 목록이 비었다면 `null` 대신 빈 목록을 돌려준다.

### 10. 예외
```java
import java.io.*;

class Resource implements AutoCloseable {
    void use() throws IOException { throw new IOException("읽기 실패"); }
    @Override public void close() { System.out.println("닫음"); }   // 닫음
}

try (Resource r = new Resource()) {     // 끝나면 오류가 나도 닫는다
    r.use();
} catch (IOException e) {
    System.out.println(e.getMessage());   // 읽기 실패
} finally {
    System.out.println("항상 실행");        // 항상 실행
}
```

| 종류 | 예 | 처리 |
|---|---|---|
| 체크 예외 | `IOException`, `SQLException` | `catch`하거나 `throws`로 알려야 컴파일된다 |
| 언체크 예외 | `NullPointerException`, `IllegalArgumentException` | 대부분 코드의 잘못이다. 고친다 |

### 11. 동시에 실행하기
```java
import java.util.*;
import java.util.concurrent.*;

ExecutorService pool = Executors.newFixedThreadPool(2);
try {
    Future<Integer> a = pool.submit(() -> 1 + 1);
    Future<Integer> b = pool.submit(() -> 2 + 2);
    System.out.println(a.get() + b.get());   // 6
} finally {
    pool.shutdown();
}
```

Java 21부터는 기다리는 일이 많을 때 **가상 스레드**(`Executors.newVirtualThreadPerTaskExecutor()`)를 쓸 수 있다. 함께 쓰는 값은 여전히 [동기화](../OS/동기화와%20교착상태.md)해야 한다.

### 12. 파일과 이름 규칙
- `package com.example.order;`는 폴더와 같은 구조다. 다른 패키지의 것은 `import`로 가져온다.
- 클래스는 `OrderService`, 메서드와 변수는 `totalPrice`, 상수는 `MAX_SIZE`로 쓴다.
- 라이브러리와 빌드는 Gradle이나 Maven이 맡는다. [의존성 관리](../Design/의존성%20관리.md)를 본다.

## 실무에서 자주 하는 실수
- **글자열을 `==`로 비교한다.** 가끔 맞아서 더 위험하다.
- **`Integer`를 `==`로 비교한다.** -128~127은 같은 객체를 쓰므로 맞다가, 128부터 틀린다. `equals`를 쓴다.
- **돈을 `double`로 계산한다.** `BigDecimal`이나 정수를 쓴다([문자와 숫자와 시간](문자와%20숫자와%20시간.md)).
- **`equals`만 만들고 `hashCode`를 빠뜨린다.** `HashMap`에서 찾지 못한다. `record`는 둘 다 만들어 준다.
- **반복하면서 목록에서 지운다.** `ConcurrentModificationException`이 날 수 있다. `removeIf`를 쓴다.
- **`catch (Exception e) {}`로 비워 둔다.** 문제가 있었다는 사실이 사라진다.

## 스스로 확인할 질문
1. `Integer a = 1000, b = 1000;`일 때 `a == b`는 무엇인가? 왜?
2. `final List<String> names`에 값을 더할 수 있는가?
3. `sealed`와 새 `switch`를 함께 쓰면 종류를 하나 더할 때 무엇이 좋은가?

<details>
<summary>해설 보기</summary>

1. 보통 `false`다. 1000은 미리 만들어 두는 범위(-128~127) 밖이라 객체가 따로 만들어지고, `==`는 같은 객체인지를 본다. `a.equals(b)`는 `true`다.
2. 있다. `final`은 `names`가 **다른 목록을 가리키지 못하게** 할 뿐, 목록 안의 내용은 바꿀 수 있다. 내용도 막으려면 `List.copyOf`를 쓴다.
3. 새 종류를 처리하지 않은 `switch`가 모두 컴파일 오류로 나온다. 실행해 보지 않아도 고칠 곳을 알 수 있다. 단, `default`를 적어 두면 이 도움을 받지 못한다.

</details>

## 이어서 읽기
- [Java는 어떻게 바뀌었나](Java는%20어떻게%20바뀌었나.md)
- [Java 제네릭 이해하기](Java%20제네릭%20이해하기.md)
- [Java 컬렉션 깊이 보기](Java%20컬렉션%20깊이%20보기.md)
- [세 언어 비교](세%20언어%20비교.md)
- [JVM과 가비지 컬렉션](JVM과%20가비지%20컬렉션.md)
- [객체지향](../Design/객체지향.md)
- [스프링 핵심](../Backend/스프링%20핵심.md)
- [Java 동시성](Java%20동시성.md)
- [Kotlin](Kotlin.md)

## Reference
확인 날짜: 2026-12-27
- [Dev.java - Learn Java](https://dev.java/learn/)
- [Oracle - Java SE Support Roadmap](https://www.oracle.com/java/technologies/java-se-support-roadmap.html)
- [JEP 512 - Compact Source Files and Instance Main Methods (25)](https://openjdk.org/jeps/512)
- [JEP 441 - Pattern Matching for switch (21)](https://openjdk.org/jeps/441)
- [JEP 444 - Virtual Threads (21)](https://openjdk.org/jeps/444)
