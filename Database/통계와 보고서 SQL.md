# 통계와 보고서 SQL

> **한 줄 요약**: 보고서의 숫자는 대개 SQL 문법이 아니라 **기준** 때문에 틀린다. 무엇을 세는지 먼저 글로 정하고, 없는 날은 0으로 채우고, 비율은 마지막에 한 번만 나눈다.

## 왜 필요한가
"화면의 매출과 엑셀의 매출이 달라요." 업무 시스템에서 가장 자주 듣는 말 가운데 하나다. 쿼리는 오류 없이 돌아가니 더 찾기 어렵다. 조인과 그룹의 기본은 [SQL 핵심](SQL%20핵심.md)에 있고, 여기서는 그것으로 **맞는 보고서**를 만드는 법을 본다.

## 핵심 개념

### 숫자를 만들기 전에 정할 것
| 정할 것 | 정하지 않으면 |
|---|---|
| **언제**를 기준으로 하나: 주문일, 결제일, 배송일 | 같은 달 매출이 부서마다 다르다 |
| **무엇을 빼나**: 취소, 반품, 시험 주문 | 합계가 늘 조금 많다 |
| **하루의 시작**은 어느 시간대인가 | 밤 주문이 다른 날로 간다 |
| **지난 숫자**도 바뀌나 | 이미 보고한 숫자가 다음 달에 달라진다 |

이것을 보고서 화면에 한 줄로 적어 둔다. "결제일 기준, 취소 제외, 한국 시간"이면 된다.

### 준비
```sql
CREATE TABLE sale (id INTEGER PRIMARY KEY, team TEXT, paid_on TEXT, amount INTEGER, status TEXT);
INSERT INTO sale VALUES
  (1, '영업1', '2027-01-04', 100, '완료'),
  (2, '영업1', '2027-01-04', 300, '취소'),
  (3, '영업2', '2027-01-04', 200, '완료'),
  (4, '영업1', '2027-01-06', 400, '완료'),
  (5, '영업2', '2027-01-06', 100, '완료'),
  (6, '영업2', '2027-01-07', 500, '취소');
```

### 없는 날을 0으로 채운다
`GROUP BY`는 **있는 것만** 묶는다. 5일에는 행이 없어 줄이 아예 빠지고, 그래프는 4일에서 6일로 바로 이어진다. 날짜를 먼저 만들고 거기에 붙인다.

```sql
WITH RECURSIVE day(d) AS (
  SELECT '2027-01-04'
  UNION ALL
  SELECT date(d, '+1 day') FROM day WHERE d < '2027-01-07'
)
SELECT day.d, COUNT(s.id) AS cnt, COALESCE(SUM(s.amount), 0) AS total
FROM day
LEFT JOIN sale s ON s.paid_on = day.d AND s.status = '완료'
GROUP BY day.d
ORDER BY day.d;
```

```text
d | cnt | total
2027-01-04 | 2 | 300
2027-01-05 | 0 | 0
2027-01-06 | 2 | 500
2027-01-07 | 0 | 0
```

취소를 빼는 조건을 `WHERE`에 두면 5일과 7일이 다시 사라진다. `LEFT JOIN`에서 오른쪽 표의 조건은 `ON`에 둔다. 실제로는 날짜를 담은 **달력 표**를 하나 만들어 두면 공휴일과 영업일까지 함께 쓸 수 있다.

### 여러 숫자를 한 번에
```sql
SELECT team,
       SUM(CASE WHEN status = '완료' THEN amount ELSE 0 END) AS done,
       SUM(CASE WHEN status = '취소' THEN amount ELSE 0 END) AS canceled,
       COUNT(*) AS orders
FROM sale
GROUP BY team
ORDER BY team;
```

```text
team | done | canceled | orders
영업1 | 500 | 300 | 3
영업2 | 300 | 500 | 3
```

상태마다 쿼리를 따로 보내지 않아도 된다. 같은 순간의 데이터로 세니 서로 어긋나지도 않는다.

### 누적과 어제와의 차이
```sql
WITH daily AS (
  SELECT paid_on, SUM(amount) AS total FROM sale WHERE status = '완료' GROUP BY paid_on
)
SELECT paid_on, total,
       SUM(total) OVER (ORDER BY paid_on) AS running,
       total - LAG(total) OVER (ORDER BY paid_on) AS diff
FROM daily
ORDER BY paid_on;
```

```text
paid_on | total | running | diff
2027-01-04 | 300 | 300 | (없음)
2027-01-06 | 500 | 800 | 200
```

`LAG`는 **앞의 행**이지 어제가 아니다. 위의 차이 200은 이틀 전과 견준 것이다. "어제와 견주기"라면 빈 날을 먼저 채운다.

누적에는 함정이 하나 더 있다. 정렬 값이 같은 행이 여럿이면 기본 설정에서는 **같은 값끼리 한꺼번에** 더해진다.

```sql
SELECT id, paid_on, amount,
       SUM(amount) OVER (ORDER BY paid_on) AS by_day,
       SUM(amount) OVER (ORDER BY paid_on, id) AS by_row
FROM sale WHERE status = '완료'
ORDER BY paid_on, id;
```

```text
id | paid_on | amount | by_day | by_row
1 | 2027-01-04 | 100 | 300 | 100
3 | 2027-01-04 | 200 | 300 | 300
4 | 2027-01-06 | 400 | 800 | 700
5 | 2027-01-06 | 100 | 800 | 800
```

한 줄씩 쌓이는 모습을 원하면 `id`처럼 겹치지 않는 것을 정렬에 더한다.

### 비율은 마지막에 한 번
팀마다 취소율을 내고 그것을 평균 내면 전체 취소율이 아니다.

```sql
WITH team_rate AS (
  SELECT team, COUNT(*) AS orders, SUM(status = '취소') AS canceled FROM sale2 GROUP BY team
)
SELECT AVG(100.0 * canceled / orders) AS avg_of_rates,
       100.0 * SUM(canceled) / SUM(orders) AS real_rate
FROM team_rate;
```

`sale2`에 작은 팀은 주문 2건 가운데 1건 취소, 큰 팀은 98건 가운데 1건 취소를 넣으면 이렇게 나온다.

```text
avg_of_rates | real_rate
25.510204081632654 | 2.0
```

2건짜리 팀과 98건짜리 팀을 똑같이 쳤기 때문이다. **합계를 저장하고 비율은 보여 줄 때** 계산한다. 정수끼리 나누면 소수점이 버려지는 DB도 있어 `100.0`을 곱했다. 0으로 나눌 수 있으면 `NULLIF(orders, 0)`을 쓴다.

### 숫자가 맞는지 확인하는 법
1. **전체와 맞춰 본다.** 팀별 합을 더하면 전체와 같은가? 팀이 없는 주문은 어디로 갔는가?
2. **하루만 골라** 원본 행을 직접 세어 본다.
3. 조인을 하나 더할 때마다 **행 수가 늘었는지** 본다. 늘었으면 합계가 부풀었다.
4. 숫자를 눌렀을 때 그 숫자를 만든 **목록**이 나오게 한다. "왜 이 값이죠?"에 바로 답할 수 있다.

### 느려지면
보고서는 많은 행을 읽는다. 날마다 **집계 표**에 미리 더해 둔다. 대신 지난 날짜의 주문이 취소되면 그날을 다시 계산해야 한다. 무엇을 언제 다시 계산하는지와 **마지막으로 계산한 시각**을 함께 둔다([배치와 예약 작업](../Backend/배치와%20예약%20작업.md)). 크게 늘면 읽기 전용 복제본이나 분석용 저장소로 옮긴다([저장소 고르기](저장소%20고르기.md)).

## 실무에서 자주 하는 실수
- **마지막 날을 빠뜨린다.** 시각이 있는 칸에 `BETWEEN '01-01' AND '01-31'`을 쓰면 31일 0시 뒤가 빠진다. `>= 1월 1일 AND < 2월 1일`로 적는다.
- **화면과 엑셀의 쿼리가 따로다.** 한쪽만 고쳐져 숫자가 갈린다.
- **평균만 보여 준다.** 몇 건의 평균인지, 튀는 값이 있는지 함께 보인다.
- **AI가 써 준 쿼리를 숫자만 보고 믿는다.** 그럴듯한 숫자가 나온다. 답을 아는 작은 데이터로 먼저 돌려 본다.

## 스스로 확인할 질문
1. 월별 그래프에서 매출이 없던 3월이 사라지고 2월 다음이 4월이다. 어떻게 고치는가?
2. 지난달 보고서를 오늘 다시 뽑으니 숫자가 줄었다. 버그인가?
3. 팀별 평균 주문 금액을 더해 팀 수로 나눴다. 이것을 "전체 평균 주문 금액"이라고 불러도 되는가?

<details>
<summary>해설 보기</summary>

1. 달을 먼저 만들고 매출을 `LEFT JOIN`으로 붙인 뒤 `COALESCE`로 0을 채운다.
2. 아닐 수 있다. 그 뒤에 취소된 주문이 빠졌을 수 있다. 지난 숫자를 고정할지, 바뀌게 둘지 먼저 정하고 화면에 적는다. 고정하려면 그때의 숫자를 저장해야 한다.
3. 안 된다. 주문이 적은 팀이 지나치게 크게 반영된다. 전체 금액을 전체 건수로 나눈다.

</details>

## 이어서 읽기
- [SQL 핵심](SQL%20핵심.md)
- [SQL 버그 잡기](../Practice/SQL%20버그%20잡기.md)
- [엑셀 파일 다루기](../Backend/엑셀%20파일%20다루기.md)

## Reference
확인 날짜: 2027-01-02 (SQL은 모두 SQLite에서 실행. 날짜를 만드는 `date(d, '+1 day')`와 `SUM(status = '취소')`는 DB마다 쓰는 법이 다르다)
- [PostgreSQL - 윈도 함수](https://www.postgresql.org/docs/current/tutorial-window.html)
- [PostgreSQL - 집계 함수](https://www.postgresql.org/docs/current/functions-aggregate.html)
- [SQLite - 윈도 함수](https://sqlite.org/windowfunctions.html)
