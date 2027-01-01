# SQL 버그 잡기

> **푸는 방법**: 아래 표를 한 번 만든다. 1~3번은 오류 없이 **그럴듯하게 틀리는 쿼리**를 돌려 본 뒤 고친다. 4번은 직접 쓰고, 5번은 두 요청이 겹치는 경우를 막는다.

설치 없이 [SQLite Fiddle](https://sqlite.org/fiddle/)에서 풀 수 있다. 결과는 SQLite로 확인했다. 표준 문법만 썼으므로 PostgreSQL에서도 같은 생각이 통한다.

| 문제 | 상황 | 난이도 |
|---|---|---|
| 1 | 주문하지 않은 회원이 한 명도 없다고 나온다 | ★★☆ |
| 2 | 주문 금액이 두 배로 나온다 | ★★★ |
| 3 | 주문이 없는 회원이 목록에서 사라진다 | ★★☆ |
| 4 | 회원마다 가장 최근 주문 하나 | ★★☆ |
| 5 | 한 장 남은 쿠폰을 두 명이 받았다 | ★★☆ |

## 준비: 표 만들기
회원 4명과 주문 4건이다. 104번은 회원 가입 없이 한 주문이라 `member_id`가 비어 있다.

```sql
CREATE TABLE member (id INTEGER PRIMARY KEY, name TEXT NOT NULL);
CREATE TABLE orders (id INTEGER PRIMARY KEY, member_id INTEGER, ordered_at TEXT NOT NULL);
CREATE TABLE order_item (order_id INTEGER NOT NULL, name TEXT NOT NULL, price INTEGER NOT NULL, qty INTEGER NOT NULL);
CREATE TABLE payment (order_id INTEGER NOT NULL, method TEXT NOT NULL, amount INTEGER NOT NULL);
CREATE TABLE coupon (code TEXT PRIMARY KEY, left_count INTEGER NOT NULL);

INSERT INTO member VALUES (1, '민수'), (2, '지영'), (3, '하늘'), (4, '서준');
INSERT INTO orders VALUES (101, 1, '2026-12-01'), (102, 1, '2026-12-20'), (103, 2, '2026-12-20'), (104, NULL, '2026-12-21');
INSERT INTO order_item VALUES (101, '키보드', 30000, 1), (101, '마우스', 10000, 2), (102, '케이블', 5000, 1), (103, '모니터', 200000, 1), (104, '케이블', 5000, 3);
INSERT INTO payment VALUES (101, '카드', 30000), (101, '포인트', 20000), (102, '카드', 5000), (103, '카드', 200000), (104, '카드', 15000);
INSERT INTO coupon VALUES ('WINTER', 1);
```

## 문제 1. 주문하지 않은 회원이 없다고 나온다
하늘과 서준은 주문한 적이 없다. 그런데 결과가 비어 있다.

```sql
SELECT name FROM member
WHERE id NOT IN (SELECT member_id FROM orders);
-- (결과 없음)
```

**할 일**: 하늘과 서준이 나오게 고친다. 왜 비었는지 말로 설명해 본다.

<details>
<summary>힌트 보기</summary>

안쪽 쿼리만 따로 돌려 본다. 값 네 개 중 하나가 눈에 띈다.

</details>

<details>
<summary>정답 보기</summary>

```sql
SELECT name FROM member m
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.member_id = m.id)
ORDER BY id;
-- 하늘
-- 서준
```

`NULL`은 "모름"이다. 하늘(3번)이 `(1, 1, 2, 모름)`에 없는지 물으면 "모름이 3일 수도 있으니 모르겠다"가 된다. `WHERE`는 **확실히 참인 것만** 남기므로 모두 빠진다. 목록에 `NULL`이 하나만 섞여도 `NOT IN`은 아무것도 돌려주지 않는다.

`WHERE member_id IS NOT NULL`을 안쪽에 더해도 되지만 잊기 쉽다. "없는 것 찾기"에는 `NOT EXISTS`를 습관으로 삼는다.

</details>

## 문제 2. 주문 금액이 두 배로 나온다
주문마다 물건값의 합과 결제한 금액의 합을 나란히 보려 한다. 101번은 5만 원짜리 주문이다. 둘 다 10만 원으로 **서로 맞아떨어져서** 아무도 몰랐다.

```sql
SELECT o.id, SUM(i.price * i.qty) AS item_total, SUM(p.amount) AS paid_total
FROM orders o
JOIN order_item i ON i.order_id = o.id
JOIN payment p ON p.order_id = o.id
GROUP BY o.id
ORDER BY o.id;
-- 101 | 100000 | 100000
-- 102 | 5000 | 5000
-- 103 | 200000 | 200000
-- 104 | 15000 | 15000
```

**할 일**: 101번이 50000, 50000으로 나오게 고친다.

<details>
<summary>힌트 보기</summary>

`GROUP BY`와 `SUM`을 빼고 101번만 돌려 본다. 물건 2개와 결제 2번이 만나 몇 줄이 되는가?

</details>

<details>
<summary>정답 보기</summary>

물건 2줄 × 결제 2줄 = 4줄이 되어 모두 두 번씩 더해졌다. **먼저 각각 더해 주문마다 한 줄로 만든 뒤** 붙인다.

```sql
SELECT o.id, i.item_total, p.paid_total
FROM orders o
JOIN (SELECT order_id, SUM(price * qty) AS item_total FROM order_item GROUP BY order_id) i ON i.order_id = o.id
JOIN (SELECT order_id, SUM(amount) AS paid_total FROM payment GROUP BY order_id) p ON p.order_id = o.id
ORDER BY o.id;
-- 101 | 50000 | 50000
-- 102 | 5000 | 5000
-- 103 | 200000 | 200000
-- 104 | 15000 | 15000
```

`SUM(DISTINCT ...)`로 고치면 안 된다. 금액이 같은 결제가 두 번 있으면 하나가 사라진다. 이 쿼리는 결제가 없는 주문을 빼므로, 그런 주문도 봐야 한다면 `LEFT JOIN`으로 바꾼다.

</details>

## 문제 3. 주문이 없는 회원이 사라진다
모든 회원의 "12월 15일 이후 주문 수"를 보려 한다. 없으면 0이 나와야 한다.

```sql
SELECT m.name, COUNT(*) AS cnt
FROM member m
LEFT JOIN orders o ON o.member_id = m.id
WHERE o.ordered_at >= '2026-12-15'
GROUP BY m.id, m.name
ORDER BY m.id;
-- 민수 | 1
-- 지영 | 1
```

**할 일**: 하늘과 서준이 0으로 나오게 고친다. 고칠 곳은 **두 군데**다.

<details>
<summary>힌트 보기</summary>

`LEFT JOIN`으로 남겨 둔 회원의 `ordered_at`은 `NULL`이다. 그다음 `WHERE`에서 무슨 일이 생기는가? 그리고 `COUNT(*)`는 무엇을 세는가?

</details>

<details>
<summary>정답 보기</summary>

```sql
SELECT m.name, COUNT(o.id) AS cnt
FROM member m
LEFT JOIN orders o ON o.member_id = m.id AND o.ordered_at >= '2026-12-15'
GROUP BY m.id, m.name
ORDER BY m.id;
-- 민수 | 1
-- 지영 | 1
-- 하늘 | 0
-- 서준 | 0
```

- 조건을 `ON`으로 옮긴다. `WHERE`에 두면 `NULL >= '2026-12-15'`가 참이 아니라서 애써 남긴 줄이 다시 버려진다.
- `COUNT(*)`는 줄 수를 세므로 주문이 없어도 1이다. `COUNT(o.id)`는 `NULL`을 세지 않는다.

</details>

## 문제 4. 회원마다 가장 최근 주문 하나
이번에는 틀린 쿼리가 없다. 직접 써 본다.

**할 일**: 주문한 적이 있는 회원마다 가장 최근 주문의 번호와 날짜를 한 줄씩 보여 준다. 날짜가 같으면 번호가 큰 것을 고른다.

| 이름 | 주문 | 날짜 |
|---|---|---|
| 민수 | 102 | 2026-12-20 |
| 지영 | 103 | 2026-12-20 |

<details>
<summary>힌트 보기</summary>

회원마다 따로 줄을 세우고 번호표를 준 뒤, 1번만 남긴다. `ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...)`를 쓴다.

</details>

<details>
<summary>정답 보기</summary>

```sql
SELECT m.name, r.id, r.ordered_at
FROM (
    SELECT o.*, ROW_NUMBER() OVER (PARTITION BY member_id ORDER BY ordered_at DESC, id DESC) AS rn
    FROM orders o
) r
JOIN member m ON m.id = r.member_id
WHERE r.rn = 1
ORDER BY m.id;
-- 민수 | 102 | 2026-12-20
-- 지영 | 103 | 2026-12-20
```

`MAX(ordered_at)`만 구해 다시 붙이는 방법은 같은 날짜의 주문이 둘이면 두 줄이 나온다. 정렬 끝에 **겹치지 않는 값**(`id`)을 넣어야 돌릴 때마다 같은 결과가 나온다.

</details>

## 문제 5. 한 장 남은 쿠폰을 두 명이 받았다
서버 코드는 이렇게 한다. ① 남은 수를 읽는다. ② 0보다 크면 1을 뺀 값을 저장한다. 두 요청이 겹치면 이런 순서가 된다.

| 순서 | 민수의 요청 | 지영의 요청 |
|---|---|---|
| 1 | 읽기: 1장 남음 | |
| 2 | | 읽기: 1장 남음 |
| 3 | `left_count = 0` 저장, 쿠폰 받음 | |
| 4 | | `left_count = 0` 저장, 쿠폰 받음 |

**할 일**: 읽기와 쓰기를 `UPDATE` 한 문장으로 합친다. 서버 코드는 쿠폰을 받았는지 무엇으로 아는가? 다시 풀 때는 `UPDATE coupon SET left_count = 1 WHERE code = 'WINTER';`로 되돌린다.

<details>
<summary>힌트 보기</summary>

"남아 있을 때만 1을 뺀다"를 `WHERE`에 적는다. `UPDATE`는 **몇 줄을 바꿨는지** 알려 준다.

</details>

<details>
<summary>정답 보기</summary>

두 번 이어서 돌려도 0에서 멈춘다.

```sql
UPDATE coupon SET left_count = left_count - 1 WHERE code = 'WINTER' AND left_count > 0;
UPDATE coupon SET left_count = left_count - 1 WHERE code = 'WINTER' AND left_count > 0;
SELECT code, left_count FROM coupon;
-- WINTER | 0
```

바뀐 줄이 1이면 받은 것이고 0이면 다 떨어진 것이다. JDBC에서는 `executeUpdate()`의 반환값이다. 한 사람이 두 번 받지 못하게 하려면 받은 기록 표에 `(coupon, member)` 유니크 제약을 두고, 두 일을 한 트랜잭션에 넣는다.

</details>

## 다 풀었다면
실무의 쿼리 하나를 골라 이렇게 확인해 본다. **표 하나를 붙일 때마다 줄 수를 센다.** 예상보다 늘거나 줄면 그곳이 문제 2나 3이다.

## 이어서 읽기
- [통계와 보고서 SQL](../Database/통계와%20보고서%20SQL.md)
- [SQL 핵심](../Database/SQL%20핵심.md)
- [트랜잭션과 격리 수준](../Database/트랜잭션과%20격리%20수준.md)
- [실행 계획 읽기](../Database/실행%20계획%20읽기.md)

## Reference
확인 날짜: 2026-12-27
- [PostgreSQL - Subquery Expressions (NOT IN과 NULL)](https://www.postgresql.org/docs/current/functions-subquery.html)
- [SQLite - Window Functions](https://sqlite.org/windowfunctions.html)
