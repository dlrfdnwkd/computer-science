# SQL 핵심: 조인, 집계, NULL, 윈도 함수

> **한 줄 요약**: SQL은 "어떻게"가 아니라 "무엇을" 원하는지 적는 언어다. 결과가 이상할 때는 **조인으로 행이 불어났는지**와 **`NULL`** 을 먼저 의심한다.

## 왜 필요한가
오류 없이 돌아가는데 합계가 두 배로 나온다. SQL에서 무서운 것은 실패가 아니라 **그럴듯하게 틀린 결과**다. AI에게 쿼리를 맡길수록 결과를 의심할 줄 알아야 한다.

## 핵심 개념

아래 예시는 모두 이 데이터를 쓴다.

```sql
CREATE TABLE member (id INT PRIMARY KEY, name VARCHAR(20), inviter_id INT);
CREATE TABLE orders (id INT PRIMARY KEY, member_id INT, amount INT);
CREATE TABLE coupon (id INT PRIMARY KEY, member_id INT);

INSERT INTO member VALUES (1, '가', NULL), (2, '나', 1), (3, '다', 1);
INSERT INTO orders VALUES (10, 1, 100), (11, 1, 200), (12, 2, 300);
INSERT INTO coupon VALUES (90, 1), (91, 1);
```

### 처리되는 순서
쓰는 순서와 뜻이 정해지는 순서가 다르다.

```text
FROM·JOIN → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → LIMIT
```

그래서 `WHERE`에서는 집계 결과(`SUM` 등)를 쓸 수 없고 `HAVING`을 쓴다. 실제 실행 순서는 DB가 결과가 같은 범위에서 바꿀 수 있다.

### 조인
| | 남는 행 |
|---|---|
| `INNER JOIN` | 양쪽에 다 있는 것 |
| `LEFT JOIN` | 왼쪽 전부. 오른쪽에 없으면 `NULL` |

```sql
-- 주문이 없는 회원도 0으로 나온다
SELECT m.name, COUNT(o.id) AS cnt
FROM member m
LEFT JOIN orders o ON o.member_id = m.id
GROUP BY m.id, m.name
ORDER BY m.id;
-- 가 2 / 나 1 / 다 0
```

- `COUNT(*)`로 쓰면 `다`가 1이 된다. 오른쪽이 `NULL`인 행도 행이기 때문이다.
- 오른쪽 테이블의 조건을 `WHERE`에 쓰면 `NULL`인 행이 빠져 `INNER JOIN`처럼 된다. 조건을 `ON`에 둔다.

### 함정 1: 행이 불어난다
```sql
-- 틀림: 가의 주문 합계가 300이 아니라 600이 된다
SELECT m.name, SUM(o.amount) AS total
FROM member m
JOIN orders o ON o.member_id = m.id
JOIN coupon c ON c.member_id = m.id
GROUP BY m.id, m.name;
```

주문 2개 × 쿠폰 2개 = 4행이 되어 두 번씩 더해졌다. 1:N 관계 두 개를 한꺼번에 붙이지 말고 **먼저 집계한 뒤** 붙인다.

```sql
SELECT m.name, o.total, c.cnt
FROM member m
JOIN (SELECT member_id, SUM(amount) AS total FROM orders GROUP BY member_id) o ON o.member_id = m.id
JOIN (SELECT member_id, COUNT(*) AS cnt FROM coupon GROUP BY member_id) c ON c.member_id = m.id;
-- 가 300 2
```

쿠폰이 없는 `나`도 보려면 `coupon` 쪽을 `LEFT JOIN`으로 바꾸고 `COALESCE(c.cnt, 0)`을 쓴다.

`DISTINCT`로 덮으면 금액이 우연히 같은 주문까지 사라진다.

### 함정 2: `NULL`은 "모름"이다
`NULL`과 비교하면 참도 거짓도 아니다. `WHERE`는 참인 것만 남긴다.

```sql
-- 누구도 초대하지 않은 회원을 찾으려 했지만 결과가 없다
SELECT name FROM member WHERE id NOT IN (SELECT inviter_id FROM member);

-- 맞음: 나, 다
SELECT m.name FROM member m
WHERE NOT EXISTS (SELECT 1 FROM member x WHERE x.inviter_id = m.id)
ORDER BY m.id;
```

목록에 `NULL`이 하나라도 있으면 `NOT IN`은 참이 될 수 없다. **서브쿼리에는 `NOT EXISTS`** 를 쓴다. `SUM`과 `AVG`는 `NULL`을 빼고 계산하고, 더할 행이 없으면 0이 아니라 `NULL`이 나온다. 0이 필요하면 `COALESCE(SUM(amount), 0)`으로 쓴다.

### 윈도 함수: 행을 합치지 않고 계산하기
`GROUP BY`는 행을 하나로 합치지만 윈도 함수는 **행을 그대로 두고** 옆에 계산을 붙인다.

```sql
-- 회원마다 가장 큰 주문 하나
SELECT member_id, id, amount
FROM (
  SELECT o.*, ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY amount DESC, id) AS rn
  FROM orders o
) t
WHERE rn = 1
ORDER BY member_id;
-- 1 11 200 / 2 12 300
```

"그룹마다 상위 N개", 누적 합계, 앞 행과의 차이(`LAG`)에 쓴다. 정렬에 `id`를 더한 것은 금액이 같을 때도 결과가 늘 같게 하기 위해서다.

## 실무에서 자주 하는 실수
- **`ORDER BY` 없이 순서를 기대한다.** 우연히 맞다가 데이터가 늘면 바뀐다. 페이지를 나눌 때는 유일한 열까지 정렬에 넣는다.
- **`UPDATE`, `DELETE`부터 실행한다.** 같은 조건의 `SELECT`로 행 수를 먼저 보고, 트랜잭션 안에서 바꾼다.
- **`SELECT *`를 코드에 쓴다.** 필요 없는 열까지 읽고, 열이 늘면 동작이 바뀔 수 있다.
- **결과를 검산하지 않는다.** 전체 합계나 아는 회원 한 명의 값을 따로 구해 맞춰 본다.

## 스스로 확인할 질문
1. `LEFT JOIN` 뒤에 `WHERE o.amount > 100`을 쓰면 `다`는 결과에 남는가?
2. 조인을 하나 더했더니 합계가 커졌다. 무엇을 확인하겠는가?
3. 상품 분류마다 많이 팔린 3개를 뽑으려면 어떻게 쓰겠는가?

<details>
<summary>해설 보기</summary>

1. 남지 않는다. 주문이 없는 `다`는 `o.amount`가 `NULL`이라 조건을 통과하지 못한다. 남기려면 조건을 `ON` 절로 옮긴다.
2. 더한 테이블과 1:N 관계라 행이 늘었는지 본다. 조인 전과 후의 행 수를 세어 비교한다. 먼저 집계한 뒤 조인하면 막을 수 있다.
3. 먼저 상품별 판매량을 집계한다. 그 결과에 `ROW_NUMBER() OVER (PARTITION BY 분류 ORDER BY 판매량 DESC, 상품_id)`로 번호를 매기고, 바깥에서 3 이하만 고른다. 공동 순위를 모두 넣으려면 `상품_id` 없이 `RANK()`를 쓴다.

</details>

## 이어서 읽기
- [통계와 보고서 SQL](통계와%20보고서%20SQL.md)
- [DB마다 다른 SQL](DB마다%20다른%20SQL.md)
- [인덱스](인덱스.md)
- [트랜잭션과 격리 수준](트랜잭션과%20격리%20수준.md)
- [실행 계획 읽기](실행%20계획%20읽기.md)
- [SQL 버그 잡기](../Practice/SQL%20버그%20잡기.md)

## Reference
확인 날짜: 2026-12-26
- [PostgreSQL - SELECT](https://www.postgresql.org/docs/current/sql-select.html)
- [PostgreSQL - Aggregate Functions](https://www.postgresql.org/docs/current/functions-aggregate.html)
- [PostgreSQL - Subquery Expressions](https://www.postgresql.org/docs/current/functions-subquery.html)
- [PostgreSQL - Window Functions](https://www.postgresql.org/docs/current/tutorial-window.html)
