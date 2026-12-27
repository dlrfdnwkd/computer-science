# DB마다 다른 SQL

> **한 줄 요약**: SQL은 표준이 있지만 DB마다 사투리가 있다. 문법이 다른 것은 오류로 알 수 있어 오히려 쉽다. 위험한 것은 **같은 SQL이 다른 결과를 내는 것**이다. 빈 글자, 정렬, 잠금이 그렇다.

## 왜 필요한가
Oracle을 쓰던 시스템을 PostgreSQL로 옮기거나, 고객마다 다른 DB를 쓰는 제품을 만들면 바로 부딪힌다. 시험은 가벼운 DB로 하고 운영은 다른 DB로 할 때도 같다. 여기서는 Oracle, SQL Server, PostgreSQL의 차이 가운데 자주 걸리는 것만 다룬다.

## 핵심 개념

### 문법 대응표
| 하고 싶은 일 | Oracle | SQL Server | PostgreSQL |
|---|---|---|---|
| 앞의 10줄 | `FETCH FIRST 10 ROWS ONLY` | `TOP (10)` | `LIMIT 10` |
| 21~30번째 | `OFFSET 20 ROWS FETCH NEXT 10 ROWS ONLY` | 왼쪽과 같다. `ORDER BY`가 꼭 있어야 한다 | 왼쪽도 되고 `LIMIT 10 OFFSET 20`도 된다 |
| 글자 붙이기 | `a \|\| b` | `a + b`, `CONCAT(a, b)` | `a \|\| b` |
| null이면 대신 | `NVL(a, 0)` | `ISNULL(a, 0)` | `COALESCE(a, 0)` |
| 지금 시각 | `SYSTIMESTAMP` | `SYSDATETIMEOFFSET()` | `now()` |
| 저절로 느는 번호 | `IDENTITY`, 시퀀스 | `IDENTITY`, 시퀀스 | `IDENTITY`, 시퀀스 |
| 있으면 고치고 없으면 넣기 | `MERGE` | `MERGE` | `INSERT ... ON CONFLICT` |

`COALESCE`는 표준이라 셋 모두에서 된다. 되도록 표준을 쓴다. Oracle 11g까지는 `FETCH FIRST`가 없어 옛 코드에는 `ROWNUM`이 많다. `ROWNUM`은 **정렬하기 전에** 번호를 매기므로, 정렬한 것을 한 번 감싼 뒤에 써야 한다.

### 함정 1: 빈 글자와 null
**Oracle은 길이가 0인 글자를 null로 다룬다.** 다른 DB에서는 다르다.

| | `'' IS NULL` | `name = ''`로 찾기 |
|---|---|---|
| Oracle | 참 | 아무것도 나오지 않는다 |
| SQL Server, PostgreSQL | 거짓 | 빈 글자인 줄이 나온다 |

옮길 때 `WHERE memo IS NULL`이 놓치는 줄이 생긴다. "없음"을 null과 빈 글자 중 **하나로 정해** 저장할 때 맞춘다. SQLite도 둘을 나누므로 차이를 볼 수 있다.

```python
import sqlite3
db = sqlite3.connect(":memory:")
db.execute("CREATE TABLE note (id INT, memo TEXT)")
db.executemany("INSERT INTO note VALUES (?, ?)", [(1, "확인"), (2, ""), (3, None)])
q = lambda where: [r[0] for r in db.execute(f"SELECT id FROM note WHERE {where} ORDER BY id")]
print(q("memo IS NULL"))                    # [3]
print(q("memo = ''"))                       # [2]
print(q("COALESCE(memo, '') = ''"))         # [2, 3]
print(q("memo <> '확인'"))                   # [2]
```

마지막 줄도 함정이다. null은 `<>`로도 잡히지 않는다.

### 함정 2: 순서는 적어야 생긴다
`ORDER BY`가 없으면 순서는 정해져 있지 않다. 우연히 늘 같아 보이다가 DB를 옮기거나 자료가 늘면 바뀐다. 같은 값이 있을 때도 마찬가지라, 날짜로만 정렬해 쪽을 나누면 **같은 줄이 두 쪽에 나오거나 빠진다.** 끝에 겹치지 않는 값을 더한다: `ORDER BY created_at DESC, id DESC`.

오름차순에서 null의 자리도 다르다. Oracle과 PostgreSQL은 뒤에, SQL Server는 앞에 둔다.

### 함정 3: 읽을 때 기다리는가
| DB | 기본 격리 수준에서 남이 고치는 중인 줄을 읽으면 |
|---|---|
| Oracle, PostgreSQL | 기다리지 않는다. 바뀌기 전 값을 본다 |
| SQL Server | 설정에 따라 다르다. `READ_COMMITTED_SNAPSHOT`이 꺼져 있으면 **기다린다** |

SQL Server에서 조회가 막힌다고 `WITH (NOLOCK)`을 붙이는 일이 흔하다. 취소될 값을 읽고, 줄을 빠뜨리거나 두 번 읽을 수도 있다. 금액에는 쓰지 않는다. `READ_COMMITTED_SNAPSHOT`을 켜는 것을 먼저 검토한다. 원리는 [잠금과 MVCC](잠금과%20MVCC.md)에 있다.

### 함정 4: 글자와 날짜
- **대소문자.** SQL Server는 흔히 쓰는 설정에서 `'ABC' = 'abc'`가 참이다. Oracle과 PostgreSQL은 기본이 거짓이다. 아이디 중복 검사의 결과가 달라진다.
- **글자 길이.** Oracle의 `VARCHAR2(10)`은 기본 설정에서 10**바이트**라 한글이 10자 들어가지 않는다. `VARCHAR2(10 CHAR)`로 적는다. SQL Server에서 여러 나라 글자는 `NVARCHAR`가 안전하다.
- **날짜.** Oracle의 `DATE`에는 **시각까지** 들어 있다. `WHERE d = 오늘`이 아니라 `d >= 오늘 AND d < 내일`로 찾는다.

### 여러 DB를 지원해야 한다면
1. 표준 SQL로 되는 것은 표준으로 쓴다.
2. 다른 부분만 한곳에 모은다. [MyBatis](../Backend/MyBatis.md)의 `databaseId`로 같은 이름의 SQL을 DB별로 둘 수 있다.
3. **실제 DB로 시험한다.** 메모리 DB의 "호환 모드"는 위의 함정까지 흉내 내지 못한다. 컨테이너로 띄워 CI에서 돌린다.
4. 구조 변경도 DB별로 확인한다. Oracle은 `CREATE TABLE` 같은 문장이 **앞의 변경까지 커밋**한다.

## 실무에서 자주 하는 실수
- **문법만 바꾸고 옮겼다고 여긴다.** 줄 수와 합계를 옮기기 전후로 견준다. 빈 글자와 null부터 센다.
- **컬럼에 함수를 씌워 찾는다.** `TO_CHAR(d, 'YYYYMMDD') = '20261227'`은 보통의 인덱스를 쓰지 못한다. 범위로 바꾼다.
- **모든 업무를 저장 프로시저에 둔다.** DB마다 언어가 달라 옮기기가 가장 어렵다.
- **힌트를 그대로 옮긴다.** 다른 DB에서는 뜻이 없다. 실행 계획을 새로 본다.

## 스스로 확인할 질문
1. Oracle에서 잘 되던 `WHERE memo IS NULL`이 PostgreSQL로 옮긴 뒤 줄을 덜 찾는다. 왜 그런가?
2. 목록의 2쪽에 1쪽에서 본 주문이 또 나온다. 무엇을 고치는가?
3. 조회가 느리니 모든 SELECT에 `NOLOCK`을 붙이자는 의견에 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. 옮긴 뒤의 새 코드가 빈 글자를 저장하고 있을 가능성이 크다. Oracle이라면 null이 되었을 값이다. 저장할 때 하나로 맞추고, 이미 들어간 빈 글자를 정리한다.
2. 정렬 기준에 같은 값이 있어 순서가 흔들린다. 끝에 `id`처럼 겹치지 않는 값을 더한다. 보는 사이 새 주문이 들어와 밀린 것이라면 [번호 기준으로 이어 읽는 방법](../Backend/목록과%20검색%20API.md)을 쓴다.
3. 반대한다. 틀린 값을 읽을 수 있고, 느린 까닭이 잠금이 아니라면 나아지지도 않는다. 무엇을 기다리는지 먼저 보고, 잠금 때문이라면 `READ_COMMITTED_SNAPSHOT`이나 짧은 트랜잭션으로 푼다.

</details>

## 이어서 읽기
- [SQL 핵심](SQL%20핵심.md)
- [잠금과 MVCC](잠금과%20MVCC.md)
- [스키마 변경과 백업](스키마%20변경과%20백업.md)

## Reference
확인 날짜: 2026-12-27 (Python 예시는 SQLite로 실행했다. Oracle, SQL Server, PostgreSQL의 SQL은 실행하지 못하고 공식 문서와 대조했다)
- [Oracle - Nulls](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/Nulls.html)
- [Oracle - SELECT](https://docs.oracle.com/en/database/oracle/oracle-database/19/sqlrf/SELECT.html)
- [Oracle - Data Concurrency and Consistency](https://docs.oracle.com/en/database/oracle/oracle-database/19/cncpt/data-concurrency-and-consistency.html)
- [SQL Server - ORDER BY](https://learn.microsoft.com/en-us/sql/t-sql/queries/select-order-by-clause-transact-sql)
- [SQL Server - CREATE SEQUENCE](https://learn.microsoft.com/en-us/sql/t-sql/statements/create-sequence-transact-sql)
- [SQL Server - Isolation Level](https://learn.microsoft.com/en-us/sql/t-sql/statements/set-transaction-isolation-level-transact-sql)
- [PostgreSQL - LIMIT and OFFSET](https://www.postgresql.org/docs/current/queries-limit.html)
