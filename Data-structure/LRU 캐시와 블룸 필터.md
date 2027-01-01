# LRU 캐시와 블룸 필터

> **한 줄 요약**: 둘 다 **메모리가 모자랄 때** 쓰는 자료구조다. LRU 캐시는 오래 안 쓴 것을 버려 자리를 만들고, 블룸 필터는 "확실히 없다"를 아주 적은 메모리로 답한다.

## 왜 필요한가
모두 메모리에 담으면 빠르지만 그럴 수 없다. 무엇을 버릴지(LRU), 담지 않고도 무엇을 알 수 있는지(블룸 필터)가 문제가 된다. 캐시를 언제 쓰는지는 [캐시](../Backend/캐시.md)에 있고, 여기서는 그 속을 본다.

## 핵심 개념

### LRU: 가장 오래 안 쓴 것을 버린다
LRU는 Least Recently Used다. 책상에 책을 세 권만 둘 수 있다면, 새 책을 올릴 때 가장 오래 안 본 책을 치우는 것과 같다.

찾기와 버리기를 모두 `O(1)`에 하려고 두 자료구조를 함께 쓴다.

```mermaid
flowchart LR
    M[해시 테이블: 이름으로 바로 찾기] -.-> B
    subgraph 양방향 연결 리스트
      A[방금 씀] <--> B[...] <--> C[가장 오래됨: 다음에 버릴 것]
    end
```

해시 테이블만으로는 순서를 모르고, 리스트만으로는 찾는 데 오래 걸린다. 칸이 **앞뒤를 모두** 알아야 중간에서 바로 떼어 맨 앞으로 옮길 수 있다.

```java
import java.util.*;

public class LruDemo {
    static class Lru<K, V> {
        private class Node { K key; V value; Node prev, next; }
        private final Map<K, Node> map = new HashMap<>();
        private final Node head = new Node(), tail = new Node();      // 빈 끝을 두면 null 검사가 없어진다
        private final int max;
        Lru(int max) {
            if (max < 1) throw new IllegalArgumentException("크기는 1 이상");
            this.max = max;
            head.next = tail;
            tail.prev = head;
        }
        private void unlink(Node n) { n.prev.next = n.next; n.next.prev = n.prev; }
        private void toFront(Node n) { n.next = head.next; n.prev = head; head.next.prev = n; head.next = n; }

        V get(K key) {
            Node n = map.get(key);
            if (n == null) return null;
            unlink(n);
            toFront(n);                                               // 읽기만 해도 순서가 바뀐다
            return n.value;
        }
        void put(K key, V value) {
            Node n = map.get(key);
            if (n != null) unlink(n);
            else {
                if (map.size() == max) { map.remove(tail.prev.key); unlink(tail.prev); }
                n = new Node();
                n.key = key;
                map.put(key, n);
            }
            n.value = value;
            toFront(n);
        }
        Set<K> keys() { return new TreeSet<>(map.keySet()); }
    }
    static class Easy<K, V> extends LinkedHashMap<K, V> {             // Java에 이미 있는 것
        private final int max;
        Easy(int max) { super(16, 0.75f, true); this.max = max; }     // true = 쓴 순서
        @Override protected boolean removeEldestEntry(Map.Entry<K, V> e) { return size() > max; }
    }
    public static void main(String[] args) {
        Lru<String, Integer> lru = new Lru<>(3);
        Easy<String, Integer> easy = new Easy<>(3);
        for (String k : List.of("a", "b", "c")) { lru.put(k, 1); easy.put(k, 1); }
        lru.get("a");
        easy.get("a");                       // a를 다시 썼으므로 b가 가장 오래됐다
        lru.put("d", 1);
        easy.put("d", 1);
        System.out.println(lru.keys() + " " + new TreeSet<>(easy.keySet()));     // [a, c, d] [a, c, d]
    }
}
```

속을 이해하려고 직접 만들어 보고, 실제로는 `LinkedHashMap`이나 Caffeine 같은 라이브러리를 쓴다. 위의 둘은 **여러 스레드에서 함께 쓰면 깨진다.** `get()`도 순서를 바꾸는 쓰기이기 때문이다.

LRU가 늘 좋은 것은 아니다. 밤에 전체 자료를 한 번 훑는 작업이 돌면, 자주 쓰던 것이 모두 밀려나고 다시 안 볼 것만 남는다. 이럴 때는 **쓴 횟수**를 보는 LFU가 낫다. Redis의 LRU는 모든 키의 순서를 기억하지 않고 **몇 개를 뽑아** 그중 오래된 것을 버리는 어림 방식이다.

### 블룸 필터: 확실히 없는 것을 거른다
값을 담지 않고 **칸에 표시만** 한다. 값 하나를 여러 해시로 바꿔 나온 자리마다 1을 켠다. 찾을 때는 그 자리를 본다.

- 하나라도 0이면 → **확실히 없다.**
- 모두 1이면 → **아마 있다.** 다른 값들이 우연히 켰을 수 있다.

```java
import java.util.*;

public class BloomDemo {
    static class Bloom {
        private final BitSet bits;
        private final int size, hashes;
        Bloom(int size, int hashes) { this.size = size; this.hashes = hashes; bits = new BitSet(size); }

        private static long mix(long h) {                       // 비슷한 값도 멀리 흩어지게 섞는다
            h = (h ^ (h >>> 30)) * 0xbf58476d1ce4e5b9L;
            h = (h ^ (h >>> 27)) * 0x94d049bb133111ebL;
            return h ^ (h >>> 31);
        }
        private int place(String s, int i) {
            long h = mix(s.hashCode()), step = mix(h) | 1;
            return (int) Math.floorMod(h + i * step, (long) size);
        }
        void add(String s) { for (int i = 0; i < hashes; i++) bits.set(place(s, i)); }
        boolean maybe(String s) {
            for (int i = 0; i < hashes; i++) if (!bits.get(place(s, i))) return false;
            return true;
        }
    }
    public static void main(String[] args) {
        Bloom bloom = new Bloom(10_000, 7);                     // 1,000개를 넣을 10,000칸 = 1,250바이트
        for (int i = 0; i < 1000; i++) bloom.add("user" + i);
        int missed = 0, wrong = 0;
        for (int i = 0; i < 1000; i++) if (!bloom.maybe("user" + i)) missed++;
        for (int i = 0; i < 100_000; i++) if (bloom.maybe("guest" + i)) wrong++;
        System.out.println("넣은 것을 놓침 " + missed);                       // 넣은 것을 놓침 0
        System.out.println("없는 10만 개 중 있다고 잘못 답함 " + wrong);        // 없는 10만 개 중 있다고 잘못 답함 754
    }
}
```

값 하나에 10칸, 해시 7번이면 잘못 답할 확률은 이론으로 1%쯤이다. 칸을 늘리면 줄어든다.

| 쓰는 곳 | 하는 일 |
|---|---|
| 없는 상품 번호로 자꾸 조회 | DB에 가기 전에 "확실히 없음"을 거른다 |
| 디스크에 나눠 저장하는 DB | 찾는 키가 없는 파일을 열지 않는다 |
| 이미 본 글 추천에서 빼기 | 조금 틀려도 괜찮다 |

기본 블룸 필터에서는 **지울 수 없다.** 한 칸을 여러 값이 함께 쓰기 때문이다. 예상보다 많이 넣으면 잘못 답하는 일이 빠르게 늘므로 개수를 넉넉히 잡거나 다시 만든다.

## 실무에서 자주 하는 실수
- **크기 제한이 없는 `HashMap`을 캐시로 쓴다.** 언젠가 메모리가 가득 찬다.
- **"아마 있다"를 있다고 믿는다.** 쿠폰을 썼는지처럼 틀리면 안 되는 일은 진짜 저장소에서 다시 확인한다.
- **먼저 재 보지 않고 블룸 필터를 넣는다.** 백만 개 정도의 번호는 집합에 그냥 담아도 될 때가 많다.

## 스스로 확인할 질문
1. 단방향 연결 리스트로 LRU를 만들면 무엇이 느려지는가?
2. 블룸 필터에 없는 회원이 "아마 있다"로 나왔다. 서비스는 틀린 답을 주는가?
3. 가입할 때 아이디가 이미 있는지 블룸 필터만으로 판단해도 되는가?

<details>
<summary>해설 보기</summary>

1. 중간 칸을 떼어 내려면 바로 앞 칸을 알아야 한다. 앞에서부터 찾아와야 하므로 `O(n)`이 된다.
2. 뒤에서 DB를 확인한다면 아니다. 안 해도 될 조회를 한 번 더 할 뿐이다.
3. "없다"면 믿고 진행할 수 있어 보이지만, 확인과 저장 사이에 다른 사람이 가입할 수 있다. 마지막은 DB의 유니크 제약이 지킨다. "아마 있다"만 보고 거절하면 쓸 수 있는 아이디까지 막는다.

</details>

## 이어서 읽기
- [해시 테이블](해시%20테이블.md)
- [비트 연산](비트%20연산.md)
- [캐시](../Backend/캐시.md)

## Reference
확인 날짜: 2027-01-01 (예시는 Java 17에서 실행)
- [Java - LinkedHashMap](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/LinkedHashMap.html)
- [Redis - 키 버리기](https://redis.io/docs/latest/develop/reference/eviction/)
- [Redis - 블룸 필터](https://redis.io/docs/latest/develop/data-types/probabilistic/bloom-filter/)
