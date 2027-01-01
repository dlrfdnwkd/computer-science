# Java 컬렉션 깊이 보기

> **한 줄 요약**: 대부분은 `ArrayList`, `HashMap`, `HashSet`이면 된다. 사고는 고르기보다 **고칠 수 없는 목록, 돌면서 지우기, 겹치는 키, null**에서 난다.

## 왜 필요한가
컬렉션은 매일 쓴다. 그래서 "비슷해 보이는데 다르게 움직이는 것"을 모르면 운영에서야 만난다. 시험 데이터에는 겹치는 키도 빈 값도 없기 때문이다. 기본 문법은 [Java](Java.md)에 있다.

## 핵심 개념

### 무엇을 고를까
| 필요한 것 | 고를 것 | 알아 둘 점 |
|---|---|---|
| 순서대로 담고 번호로 꺼내기 | `ArrayList` | 가운데에 넣고 빼면 뒤를 모두 민다 |
| 겹치지 않게, 있는지 보기 | `HashSet` | 순서를 약속하지 않는다 |
| 키로 찾기 | `HashMap` | 순서를 약속하지 않는다 |
| 넣은 순서 지키기 | `LinkedHashMap`, `LinkedHashSet` | 화면에 그대로 보일 때 |
| 정렬된 채로, 범위로 찾기 | `TreeMap`, `TreeSet` | 찾기가 O(log n) |
| 앞뒤로 넣고 빼기 | `ArrayDeque` | 큐와 스택 모두. null을 담지 못한다 |
| 급한 것부터 꺼내기 | `PriorityQueue` | 꺼낼 때만 차례가 맞다. 그냥 돌면 섞여 있다 |
| 여러 스레드가 함께 | `ConcurrentHashMap` | 메서드 하나씩만 안전하다 |

`LinkedList`가 이기는 때는 드물다. 원소가 메모리에 흩어져 있어 훑기가 느리다. 까닭은 [배열과 연결 리스트](../Data-structure/배열과%20연결%20리스트,%20스택과%20큐.md)에 있다.

### 함정 여섯 가지
```java
import java.util.*;
import java.util.stream.*;

public class Traps {
    interface Job { Object run(); }
    static void show(String name, Job job) {
        try { System.out.println(name + ": " + job.run()); }
        catch (RuntimeException e) { System.out.println(name + ": " + e.getClass().getSimpleName()); }
    }
    record Item(String code, String name) {}

    public static void main(String[] args) {
        // 1. 고칠 수 없는 목록
        show("List.of에 더하기", () -> List.of(1, 2).add(3));
        show("toList에 더하기", () -> Stream.of(1, 2).toList().add(3));
        show("Arrays.asList에 더하기", () -> Arrays.asList(1, 2).add(3));

        // 2. 보기 전용은 복사가 아니다
        List<Integer> origin = new ArrayList<>(List.of(1, 2));
        List<Integer> view = Collections.unmodifiableList(origin), copy = List.copyOf(origin);
        origin.add(3);
        show("보기 전용", () -> view);
        show("복사본", () -> copy);

        // 3. 돌면서 지우기
        show("for로 지우기", () -> {
            List<Integer> n = new ArrayList<>(List.of(1, 2, 3, 4));
            for (Integer x : n) if (x % 2 == 0) n.remove(x);
            return n;
        });
        show("하필 끝에서 둘째", () -> {
            List<Integer> n = new ArrayList<>(List.of(1, 2, 4));
            for (Integer x : n) if (x % 2 == 0) n.remove(x);
            return n;
        });
        show("removeIf", () -> {
            List<Integer> n = new ArrayList<>(List.of(1, 2, 3, 4));
            n.removeIf(x -> x % 2 == 0);
            return n;
        });

        // 4. 번호로 지우기와 값으로 지우기
        show("remove(1)", () -> { List<Integer> n = new ArrayList<>(List.of(5, 1, 7)); n.remove(1); return n; });
        show("remove(값 7)", () -> { List<Integer> n = new ArrayList<>(List.of(5, 1, 7)); n.remove(Integer.valueOf(7)); return n; });

        // 5. 겹치는 키
        List<Item> items = List.of(new Item("A", "펌프"), new Item("B", "모터"), new Item("A", "밸브"));
        show("toMap", () -> items.stream().collect(Collectors.toMap(Item::code, Item::name)));
        show("groupingBy", () -> items.stream().collect(Collectors.groupingBy(Item::code, TreeMap::new,
                Collectors.mapping(Item::name, Collectors.toList()))));

        // 6. null
        show("List.of의 null", () -> List.of(1, null));
        show("List.of에 null이 있나", () -> List.of(1).contains(null));
        show("HashMap의 null", () -> { Map<String, String> m = new HashMap<>(); m.put("A", null); return m.get("A") + ", " + m.containsKey("A"); });
    }
}
```

```text
List.of에 더하기: UnsupportedOperationException
toList에 더하기: UnsupportedOperationException
Arrays.asList에 더하기: UnsupportedOperationException
보기 전용: [1, 2, 3]
복사본: [1, 2]
for로 지우기: ConcurrentModificationException
하필 끝에서 둘째: [1, 4]
removeIf: [1, 3]
remove(1): [5, 7]
remove(값 7): [5, 1]
toMap: IllegalStateException
groupingBy: {A=[펌프, 밸브], B=[모터]}
List.of의 null: NullPointerException
List.of에 null이 있나: NullPointerException
HashMap의 null: null, true
```

하나씩 읽어 보면 이렇다.

1. **고칠 수 없는 목록**: 받은 쪽이 고쳐야 하면 `new ArrayList<>(...)`로 감싼다. `Arrays.asList`는 더하기는 안 되지만 `set`은 된다.
2. **보기 전용**: `unmodifiableList`는 원본을 비추는 창이다. 원본이 바뀌면 같이 바뀐다. 객체가 목록을 받아 둘 때는 `List.copyOf`로 복사한다.
3. **돌면서 지우기**: 어떤 때는 예외가 나고, **어떤 때는 조용히 하나를 건너뛴다.** `[1, 2, 4]`에서 4가 남은 것이 그것이다. 예외가 늘 난다고 믿으면 안 된다. `removeIf`를 쓴다.
4. **`remove`는 둘이다**: `int`를 주면 자리, 객체를 주면 값이다.
5. **겹치는 키**: `toMap`은 겹치면 예외를 낸다. 겹칠 수 있으면 `groupingBy`로 묶거나, 셋째 인자로 어느 것을 남길지 적는다. 조용히 덮어쓰는 것보다 예외가 낫다.
6. **null**: `List.of`는 담지도, **묻지도** 못한다. `HashMap`의 `get`이 null이면 "없다"와 "null이 있다"를 구별할 수 없다.

### 키로 쓸 것은 바뀌지 않아야 한다
`HashMap`은 넣을 때의 `hashCode`로 칸을 정한다. 넣은 뒤에 값을 바꾸면 그 칸에서 찾지 못한다. 글자, 숫자, `enum`, 바뀌지 않는 `record`를 키로 쓴다. 약속은 [해시 테이블](../Data-structure/해시%20테이블.md)에 있다.

### 밖으로 내줄 때
```java
import java.util.*;

public class Team {
    private final List<String> members;
    Team(List<String> members) { this.members = List.copyOf(members); }     // 받을 때 복사한다
    List<String> members() { return members; }                              // 고칠 수 없어 그대로 내줘도 된다

    public static void main(String[] args) {
        List<String> names = new ArrayList<>(List.of("김", "이"));
        Team team = new Team(names);
        names.clear();
        System.out.println(team.members());     // [김, 이]
    }
}
```

목록은 얼었지만 **안에 든 객체**까지 얼지는 않는다. 안의 것도 바뀌지 않게 하려면 `record`처럼 바뀌지 않는 것을 담는다.

### 자바 21부터: 처음과 끝
`getFirst()`, `getLast()`, `reversed()`가 `List`, `LinkedHashSet` 등에 생겼다. `list.get(list.size() - 1)`을 쓰지 않아도 된다. `LinkedHashMap`에서는 `firstEntry()`, `lastEntry()`, `reversed()`를 쓴다. 빈 목록에서 `getFirst()`나 `getLast()`를 부르면 예외가 난다.

## 실무에서 자주 하는 실수
- **null을 돌려준다.** 결과가 없으면 빈 목록을 준다. 받는 쪽이 검사하지 않아도 된다.
- **`HashMap`의 순서를 믿는다.** 지금 우연히 맞아 보여도 원소가 늘거나 자바를 올리면 달라질 수 있다.
- **목록에서 `contains`를 되풀이한다.** 만 건 안에서 만 번 찾으면 많게는 1억 번 견준다. `HashSet`으로 바꾼다.
- **스트림에서 밖의 목록에 `add`한다.** 병렬로 바꾸면 값이 빠지거나 예외가 날 수 있다. `toList`나 `collect`로 모은다.
- **조회한 것을 모두 목록에 담는다.** 백만 행이면 메모리가 모자란다. 나눠 읽는다.

## 스스로 확인할 질문
1. 주문 목록에서 취소된 것을 지우는 반복문이 시험에서는 잘 되고 운영에서 가끔 예외를 낸다. 왜인가?
2. `toMap`에서 예외가 났다. 셋째 인자에 `(a, b) -> b`를 넣으면 고친 것인가?
3. 메서드가 `List.of()`를 돌려주다가 `new ArrayList<>()`로 바뀌었다. 부르는 쪽에 무엇이 달라질 수 있는가?

<details>
<summary>해설 보기</summary>

1. 지우는 자리에 따라 예외가 나기도, 조용히 건너뛰기도 한다. 시험에서도 이미 틀렸을 수 있다. `removeIf`로 바꾸고 결과를 확인하는 테스트를 넣는다.
2. 예외는 사라지지만 앞의 것을 조용히 버린다. 왜 겹치는지부터 본다. 정말 마지막 것만 필요할 때 쓴다.
3. 고칠 수 있게 된다. 누군가 받은 목록을 고치기 시작할 수 있다. `contains(null)`도 예외에서 `false`로 바뀐다.

</details>

## 이어서 읽기
- [Java 제네릭 이해하기](Java%20제네릭%20이해하기.md)
- [Java](Java.md)
- [해시 테이블](../Data-structure/해시%20테이블.md)
- [Java 동시성](Java%20동시성.md)

## Reference
확인 날짜: 2027-01-01 (예시는 Java 17에서 실행. 자바 21의 메서드는 실행하지 못했다)
- [Java 17 - List](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/List.html)
- [Java 17 - ArrayList](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/ArrayList.html)
- [Java 17 - Collectors](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/stream/Collectors.html)
- [JEP 431 - Sequenced Collections](https://openjdk.org/jeps/431)
