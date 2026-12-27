# 목록과 검색 API

> **한 줄 요약**: 목록은 늘 나눠서 주고, 순서는 겹치지 않게 정한다. 깊이 내려가는 목록은 "몇 번째"가 아니라 "여기 다음부터"로 찾고, 단어 검색은 전용 색인을 쓴다.

## 왜 필요한가
처음에 100건이던 주문이 100만 건이 된다. 전부 돌려주는 API는 어느 날 멈춘다. 목록은 거의 모든 서비스에 있고, 느려지거나 빠뜨리는 문제도 여기서 자주 생긴다.

## 핵심 개념

### 나누는 두 가지 방법
| | 쪽 번호(offset) | 이어 보기(cursor) |
|---|---|---|
| 요청 | `?page=3&size=20` | `?size=20&after=마지막에 본 위치` |
| 원하는 쪽으로 바로 가기 | 된다 | 안 된다 |
| 뒤로 갈수록 | 느려진다 | 거의 그대로다 |
| 보는 중에 새 글이 끼면 | 겹치거나 빠진다 | 이미 본 뒤부터 이어진다 |
| 알맞은 곳 | 관리자 화면, 건수가 적은 목록 | 무한 스크롤, 큰 목록, 전체 내려받기 |

쪽 번호가 느려지는 이유는 건너뛸 행도 **DB가 모두 만들어 본 뒤 버리기** 때문이다. 10만 번째부터 20건을 달라고 하면 100,020건을 훑는다.

### 새 글이 끼면 생기는 일
최신순으로 두 개씩 본다. 1쪽을 본 사이에 새 글 6이 올라왔다.

| | 전체 순서 | 쪽 번호로 2쪽 | 이어 보기로 다음 |
|---|---|---|---|
| 1쪽을 볼 때 | 5, 4, 3, 2, 1 | | |
| 새 글이 온 뒤 | **6**, 5, 4, 3, 2, 1 | **4**, 3 (4를 또 본다) | 3, 2 |

### 순서는 겹치지 않게
`ORDER BY created_at`만 쓰면 같은 시각의 글끼리는 순서가 정해지지 않는다. 쪽마다 순서가 달라져 어떤 글은 두 번, 어떤 글은 한 번도 나오지 않는다. **맨 뒤에 겹치지 않는 값(id)을 붙인다.**

```sql
-- 첫 쪽
SELECT id, title, created_at FROM post
ORDER BY created_at DESC, id DESC
LIMIT 21;

-- 다음 쪽: 마지막에 본 글의 (시각, id)보다 앞선 것
SELECT id, title, created_at FROM post
WHERE (created_at, id) < ('2026-12-01 10:00:00', 41)
ORDER BY created_at DESC, id DESC
LIMIT 21;
```

- 20건을 보여 주면서 **21건을 달라고 한다.** 21번째가 있으면 다음 쪽이 있다는 뜻이다. 따로 세지 않아도 된다.
- `(created_at, id)` 순서의 [인덱스](../Database/인덱스.md)가 있어야 빠르다.
- 괄호로 묶은 비교는 왼쪽부터 차례로 비교한다. 풀어 쓰면 `created_at < ? OR (created_at = ? AND id < ?)`이다. DB에 따라 묶은 비교가 인덱스를 잘 쓰지 못할 수 있으니 [실행 계획](../Database/실행%20계획%20읽기.md)을 본다.

### 커서 만들기
커서는 "마지막에 본 위치"를 글자로 바꾼 것이다. 받는 쪽은 내용을 몰라도 되고 그대로 돌려주기만 한다.

```java
import java.nio.charset.StandardCharsets;
import java.util.*;

public class CursorPage {
    record Post(long id, String createdAt) {}
    record Page(List<Post> items, String next) {}

    static final Comparator<Post> NEWEST =
            Comparator.comparing(Post::createdAt).thenComparing(Post::id).reversed();

    static String encode(Post p) {
        return Base64.getUrlEncoder().withoutPadding()
                .encodeToString((p.createdAt() + "|" + p.id()).getBytes(StandardCharsets.UTF_8));
    }

    static Post decode(String cursor) {
        try {
            String[] v = new String(Base64.getUrlDecoder().decode(cursor), StandardCharsets.UTF_8).split("\\|");
            if (v.length != 2) throw new IllegalArgumentException("모양이 다르다");
            return new Post(Long.parseLong(v[1]), v[0]);
        } catch (IllegalArgumentException e) {           // 밖에서 온 값이므로 깨져 있을 수 있다
            throw new IllegalArgumentException("커서가 잘못됐다", e);
        }
    }

    static Page find(List<Post> all, String after, int size) {
        int limit = Math.max(1, Math.min(size, 100));    // 한 번에 줄 수 있는 상한
        Post last = after == null ? null : decode(after);
        List<Post> found = all.stream().sorted(NEWEST)
                .filter(p -> last == null || NEWEST.compare(p, last) > 0)
                .limit(limit + 1L).toList();             // 하나 더 읽어 다음이 있는지 본다
        boolean more = found.size() > limit;
        List<Post> items = more ? found.subList(0, limit) : found;
        return new Page(items, more ? encode(items.get(limit - 1)) : null);
    }

    public static void main(String[] args) {
        List<Post> posts = new ArrayList<>(List.of(
                new Post(1, "2026-12-01"), new Post(2, "2026-12-01"), new Post(3, "2026-12-02"),
                new Post(4, "2026-12-03"), new Post(5, "2026-12-03")));
        Page first = find(posts, null, 2);
        System.out.println(first.items().stream().map(Post::id).toList());    // [5, 4]
        posts.add(new Post(6, "2026-12-04"));                                 // 보는 사이에 새 글이 온다
        Page second = find(posts, first.next(), 2);
        System.out.println(second.items().stream().map(Post::id).toList());   // [3, 2]
        Page third = find(posts, second.next(), 2);
        System.out.println(third.items().stream().map(Post::id).toList());    // [1]
        System.out.println(third.next());                                     // null
    }
}
```

Base64는 **암호가 아니다.** 누구나 풀어 본다. 커서에 비밀값을 넣지 않고, 이 사람이 볼 수 있는 글인지는 조회할 때마다 확인한다.

### 거르기와 정렬은 정해 둔 것만
`?sort=아무 열`을 그대로 SQL에 붙이면 [인젝션](../Web/웹%20보안.md)이 되고, 인덱스 없는 열로 정렬해 DB가 느려진다. 허용한 이름을 코드에 적어 두고 그 밖은 400으로 돌려준다. `ORDER BY`의 열 이름은 `?`로 넘길 수 없어서 특히 조심한다.

### 전체 건수는 꼭 필요한가
정확한 개수를 세려면 조건에 맞는 행을 모두 훑어야 해서 목록보다 느릴 때가 많다. "다음 있음"이면 충분한지 먼저 묻는다. 필요하면 "1,000건 이상"처럼 상한까지만 세거나 어림값을 보여 준다.

### 단어로 찾기
`LIKE '%노트북%'`은 앞이 정해지지 않아 일반 인덱스를 쓰지 못하고 전부 훑는다. 검색용 색인은 **거꾸로 적은 목록(역색인)**이다. 책 뒤의 찾아보기와 같다.

| 단어 | 나온 글 |
|---|---|
| 노트북 | 1, 3 |
| 가방 | 1, 2 |
| 파우치 | 3 |

"노트북 가방"을 찾으면 두 목록에 모두 있는 1번이 나온다.

| 단계 | 쓰는 것 | 알맞은 때 |
|---|---|---|
| 1 | `LIKE '노트북%'` + 일반 인덱스 | 앞부분만 맞으면 될 때 (PostgreSQL은 로캘에 따라 `text_pattern_ops` 인덱스가 필요하다) |
| 2 | DB의 검색 기능 (PostgreSQL의 전문 검색, `pg_trgm`) | 수가 많지 않고 단순한 검색 |
| 3 | 검색 엔진 | 오타, 동의어, 순위, 많은 양이 중요할 때 |

한국어는 "노트북을", "노트북이"처럼 조사가 붙어 띄어쓰기만으로 나누면 놓친다. 단어의 뿌리를 찾는 분석기(형태소 분석)나 글자를 몇 개씩 잘라 담는 방법(n-gram)이 필요하다. 뜻이 비슷한 것까지 찾으려면 [임베딩](../AI/임베딩과%20RAG.md)을 함께 쓴다.

검색 엔진을 따로 두면 **원본 DB와 어긋나는 문제**가 생긴다. 원본은 늘 DB로 두고, 바뀐 것을 [이벤트](메시지%20큐와%20이벤트.md)로 옮기고, 언제든 처음부터 다시 만들 수 있게 한다.

## 실무에서 자주 하는 실수
- **`size`에 상한이 없다.** `?size=1000000` 한 번에 서버가 멈춘다.
- **내려받기를 쪽 번호로 되풀이한다.** 뒤로 갈수록 느려지고 빠지는 행이 생긴다. 이어 보기로 돈다.
- **자주 바뀌는 값(조회 수, 수정 시각)으로 이어 본다.** 보는 사이에 순서가 바뀌어 빠지거나 겹친다.
- **목록에서 한 건마다 다시 조회한다.** 20건에 21번 쿼리가 나간다. [N+1 문제](JPA와%20영속성%20컨텍스트.md)다.
- **빈 목록에 404를 준다.** 찾은 결과가 0건인 것은 정상이다. 200과 빈 배열을 준다.
- **지운 글을 검색 결과에 남긴다.** 지운 것도 검색 색인에 전해야 한다.

## 스스로 확인할 질문
1. 관리자 화면에서 회원 3,000명을 쪽 번호로 본다. 이어 보기로 바꿔야 하는가?
2. 위의 SQL에서 `id`를 빼고 `created_at < ?`만 쓰면 어떤 글이 빠지는가?
3. 검색 엔진이 멈췄다. 상품 검색을 어떻게 하겠는가?

<details>
<summary>해설 보기</summary>

1. 바꾸지 않아도 된다. 3,000건은 건너뛰어도 빠르고, 관리자는 원하는 쪽으로 바로 가고 싶어 한다. 순서가 겹치지 않는지와 `size`의 상한만 확인한다.
2. 마지막에 본 글과 **시각이 같은데 아직 보여 주지 않은 글**이 모두 빠진다. 한꺼번에 등록한 자료는 시각이 같을 때가 많아 실제로 자주 생긴다.
3. 검색이 안 된다고 상품 보기와 주문까지 멈추지 않게 한다. 짧은 시간 제한을 두고, 실패하면 분류별 목록이나 앞부분만 맞는 DB 검색으로 대신한다. 이때 `LIKE '%단어%'`로 돌리면 DB까지 느려질 수 있어 피한다.

</details>

## 이어서 읽기
- [검색 엔진](검색%20엔진.md)
- [API 설계와 멱등성](API%20설계와%20멱등성.md)
- [인덱스](../Database/인덱스.md)
- [저장소 고르기](../Database/저장소%20고르기.md)
- [시스템 설계 연습](시스템%20설계%20연습.md)

## Reference
확인 날짜: 2026-12-27
- [PostgreSQL - Operator Classes](https://www.postgresql.org/docs/current/indexes-opclass.html)
- [PostgreSQL - LIMIT and OFFSET](https://www.postgresql.org/docs/current/queries-limit.html)
- [PostgreSQL - Row and Array Comparisons](https://www.postgresql.org/docs/current/functions-comparisons.html)
- [PostgreSQL - Full Text Search](https://www.postgresql.org/docs/current/textsearch-intro.html)
- [PostgreSQL - pg_trgm](https://www.postgresql.org/docs/current/pgtrgm.html)
