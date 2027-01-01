# Java 제네릭 이해하기

> **한 줄 요약**: 제네릭은 "무엇을 담는지"를 적어 잘못 넣는 실수를 **컴파일할 때** 잡는 장치다. 꺼내기만 하면 `? extends`, 넣기만 하면 `? super`를 쓰고, 이 정보는 실행할 때 대부분 사라진다.

## 왜 필요한가
`List<String>`을 쓰는 것은 어렵지 않다. 막히는 곳은 공통 코드를 만들 때다. `List<Dog>`를 `List<Animal>`에 넣을 수 없다는 오류, `? super T`가 가득한 설명서, 잘 되던 코드가 JSON을 읽다가 내는 `ClassCastException`이 모두 여기서 온다. 기본 문법은 [Java](Java.md)에 있다.

## 핵심 개념

### 직접 만들어 보기
```java
import java.util.*;
import java.util.function.Function;

public class Generic {
    /** 성공하면 값, 실패하면 이유. 어떤 값이든 담는다 */
    record Result<T>(T value, String error) {
        static <T> Result<T> ok(T v) { return new Result<>(v, null); }
        static <T> Result<T> fail(String why) { return new Result<>(null, why); }
        <R> Result<R> map(Function<? super T, ? extends R> f) {
            return error == null ? ok(f.apply(value)) : fail(error);
        }
    }

    /** 견줄 수 있는 것만 받는다 */
    static <T extends Comparable<? super T>> T max(List<? extends T> list) {
        T best = list.get(0);
        for (T x : list) if (x.compareTo(best) > 0) best = x;
        return best;
    }

    public static void main(String[] args) {
        Result<String> name = Result.ok("펌프");
        System.out.println(name.map(String::length));                     // Result[value=2, error=null]
        System.out.println(Result.<String>fail("없음").map(String::length)); // Result[value=null, error=없음]
        System.out.println(max(List.of(3, 9, 4)));                        // 9
        System.out.println(max(List.of("가", "다", "나")));                 // 다
    }
}
```

`T`는 "아직 정하지 않은 타입"의 이름이다. `Result<T>`처럼 클래스에 붙이면 만들 때, `<R>`처럼 메서드에 붙이면 부를 때 정해진다. `T extends Comparable`은 "견줄 수 있는 것만"이라는 조건이다.

### 개의 목록은 동물의 목록이 아니다
개는 동물이지만 `List<Dog>`는 `List<Animal>`이 아니다. 된다면 이런 일이 생긴다.

```java
List<Dog> dogs = new ArrayList<>();
List<Animal> animals = dogs;      // 컴파일 오류. 만약 된다면
animals.add(new Cat());           // 개의 목록에 고양이가 들어간다
```

**배열**은 이것을 허락해서, 컴파일은 되고 실행할 때 터진다(아래 예시의 첫 줄).

### 꺼내면 extends, 넣으면 super
```mermaid
flowchart LR
    P["List&lt;? extends Animal&gt;<br>동물이거나 그 아래를 담은 목록"] -->|꺼내면 동물| C[내 코드]
    C -->|개를 넣는다| S["List&lt;? super Dog&gt;<br>개이거나 그 위를 담은 목록"]
```

| 적는 법 | 받을 수 있는 것 | 꺼내면 | 넣기 |
|---|---|---|---|
| `List<Animal>` | 딱 그것만 | `Animal` | 된다 |
| `List<? extends Animal>` | `List<Dog>`, `List<Cat>` | `Animal` | **안 된다**(null만) |
| `List<? super Dog>` | `List<Dog>`, `List<Animal>` | `Object` | `Dog`를 넣는다 |

내게 **주는** 쪽이면 `extends`, 내가 **넣는** 쪽이면 `super`다. 둘 다 하면 물음표를 쓰지 않는다.

```java
import java.util.*;

public class Wildcard {
    static class Animal { public String toString() { return getClass().getSimpleName(); } }
    static class Dog extends Animal {}
    static class Cat extends Animal {}

    static void copy(List<? extends Animal> from, List<? super Dog> to) {
        for (Animal a : from) if (a instanceof Dog d) to.add(d);
    }

    public static void main(String[] args) {
        try {
            Animal[] box = new Dog[1];
            box[0] = new Cat();
        } catch (ArrayStoreException e) { System.out.println("배열: 실행할 때 오류"); }   // 배열: 실행할 때 오류

        List<Animal> out = new ArrayList<>();
        copy(List.of(new Dog(), new Cat(), new Dog()), out);
        System.out.println(out);                                                       // [Dog, Dog]

        // 실행할 때는 무엇의 목록인지 모른다
        System.out.println(new ArrayList<String>().getClass() == new ArrayList<Integer>().getClass());   // true

        // 경고를 무시하면 엉뚱한 곳에서 터진다
        @SuppressWarnings("unchecked")
        List<String> names = (List<String>) (List<?>) new ArrayList<>(List.of(1, 2));
        System.out.println(names.size());                                              // 2
        try {
            String first = names.get(0);
            System.out.println(first);
        } catch (ClassCastException e) { System.out.println("꺼낼 때 오류"); }             // 꺼낼 때 오류
    }
}
```

### 실행할 때는 사라진다
컴파일러는 검사를 마치면 `<String>`을 지운다(타입 소거). 그래서 이런 일이 생긴다.

- `x instanceof List<String>`처럼 **담긴 것**을 물을 수 없는 경우가 많다.
- `new T()`와 `new T[10]`을 쓸 수 없다. 필요하면 `Supplier<T>`나 `Class<T>`를 받는다.
- `save(List<String>)`과 `save(List<Integer>)`를 한 클래스에 함께 둘 수 없다. 지우면 같아진다.
- JSON을 `List.class`로 읽으면 안에 무엇을 담을지 알 수 없다. 라이브러리가 `TypeReference` 같은 것을 따로 두는 까닭이다.

모두 지워지는 것은 아니다. 필드나 메서드, 상속에 **적어 둔** 타입은 남아 있어 프레임워크가 읽는다.

### 언제 만들까
같은 코드를 타입만 바꿔 두 번 넘게 쓸 때 만든다. 쓰는 타입이 하나뿐이면 제네릭은 읽기만 어렵게 한다.

## 실무에서 자주 하는 실수
- **`List`처럼 빈칸으로 둔다.** 검사가 꺼진다. 모르면 `List<?>`라고 적는다.
- **경고를 그냥 끈다.** 경고한 줄이 아니라 한참 뒤의 `get`에서 터진다. 끌 때는 왜 괜찮은지 적는다.
- **돌려주는 타입에 `?`를 쓴다.** 받는 쪽도 계속 물음표를 달고 다닌다. 받는 인자에만 쓴다.
- **`T`, `U`, `V`, `W`를 늘어놓는다.** 셋이 넘으면 이름 있는 클래스로 묶을 수 있는지 본다.

## 스스로 확인할 질문
1. 합계를 내는 메서드가 `List<Number>`를 받는다. `List<Integer>`를 넘기니 오류가 난다. 어떻게 고치는가?
2. `List<? extends Number>`에 정수 3을 넣을 수 없는 까닭은?
3. JSON을 `List<Order>`로 읽어 `size()`는 맞는데 첫 원소를 쓰자 `ClassCastException`이 났다. 왜 읽을 때 나지 않았는가?

<details>
<summary>해설 보기</summary>

1. 꺼내기만 하므로 `List<? extends Number>`로 받는다.
2. 실제로는 `List<Double>`일 수 있다. 무엇의 목록인지 모르니 컴파일러가 막는다.
3. 실행할 때는 `Order`라는 정보가 없어 다른 것이 담겨도 모른다. `Order`로 꺼내 쓰는 순간에야 확인한다. 라이브러리가 주는 방법으로 타입을 함께 넘긴다.

</details>

## 이어서 읽기
- [Java 컬렉션 깊이 보기](Java%20컬렉션%20깊이%20보기.md)
- [TypeScript](TypeScript.md)
- [SOLID](../Design/SOLID.md)

## Reference
확인 날짜: 2027-01-02 (예시는 Java 17에서 실행)
- [Oracle - 와일드카드 쓰는 법](https://docs.oracle.com/javase/tutorial/java/generics/wildcardGuidelines.html)
- [Oracle - 타입 소거](https://docs.oracle.com/javase/tutorial/java/generics/erasure.html)
