# JPA와 영속성 컨텍스트

> **한 줄 요약**: JPA는 객체와 테이블을 이어 준다. SQL을 덜 쓰게 해 주지만 **없애 주지는 않는다.** 실제로 어떤 SQL이 몇 번 나가는지는 늘 확인해야 한다.

## 왜 필요한가
개발할 때 0.1초이던 목록 화면이 운영에서 10초가 됐다. 코드는 한 줄인데 쿼리가 101번 나가고 있었다. JPA에서 가장 흔한 성능 문제다.

## 핵심 개념

### 영속성 컨텍스트
엔티티를 담아 두고 관리하는 공간이다. 보통 트랜잭션과 함께 시작하고 끝난다.

| 기능 | 뜻 |
|---|---|
| 같은 것은 하나 | 같은 ID를 두 번 `find`하면 같은 객체를 준다 |
| 변경 감지 | 조회한 엔티티의 값을 바꾸면 `UPDATE`를 직접 부르지 않아도 반영된다 |
| 모아서 보내기 | SQL을 바로 보내지 않고 커밋 전이나 필요한 때에 보낸다(flush) |

```java
@Transactional
public void rename(Long id, String name) {
    Member member = members.findById(id).orElseThrow();
    member.rename(name);      // save()를 부르지 않아도 커밋할 때 UPDATE가 나간다
}
```

### N+1 문제
주문 100개를 조회하고 각 주문의 회원 이름을 꺼내면:

```sql
SELECT * FROM orders LIMIT 100;            -- 1번
SELECT * FROM member WHERE id = 1;         -- 주문마다 한 번씩, 최대 100번
SELECT * FROM member WHERE id = 2;
-- ...
```

한 번에 가져오게 바꾼다.

```java
@Query("select o from Order o join fetch o.member where o.status = :status")
List<Order> findWithMember(@Param("status") OrderStatus status);
```

| 방법 | 언제 |
|---|---|
| `join fetch`, `@EntityGraph` | 함께 쓸 것이 정해져 있을 때 |
| 배치 조회 (`hibernate.default_batch_fetch_size`) | 여러 연관을 나눠 읽을 때. `WHERE id IN (...)`으로 묶는다 |
| 필요한 열만 DTO로 조회 | 목록, 통계처럼 읽기만 할 때 |

**컬렉션(1:N)을 `join fetch`하면서 페이지를 나누면 안 된다.** 행이 불어나 DB에서 정확히 자를 수 없다. JPA 표준도 이때의 결과를 정해 두지 않았고, 구현체가 모두 읽은 뒤 메모리에서 자를 수 있다.

### 지연 로딩과 즉시 로딩
| | 지연(LAZY) | 즉시(EAGER) |
|---|---|---|
| 연관 데이터를 읽는 때 | 실제로 쓸 때 | 엔티티를 읽을 때 함께 |
| 기본값 | `@OneToMany`, `@ManyToMany` | `@ManyToOne`, `@OneToOne` |

모두 LAZY로 두고, 필요한 조회에서만 함께 가져오는 편이 예측하기 쉽다. EAGER로 바꾸는 것은 N+1의 해결책이 아니다. JPQL로 조회하면 EAGER에서도 N+1이 생길 수 있다.

LAZY 연관을 영속성 컨텍스트가 끝난 뒤 건드리면 `LazyInitializationException`이 난다. 서비스 안에서 필요한 것을 읽어 응답용 객체로 바꿔 돌려준다.

스프링 부트는 `spring.jpa.open-in-view`가 기본으로 켜져 있어 응답을 만들 때까지 영속성 컨텍스트를 열어 둔다. 편하지만 N+1이 숨고 커넥션을 오래 잡을 수 있다. 새 프로젝트라면 `false`로 시작하는 것을 고려한다.

## 실무에서 자주 하는 실수
- **나가는 SQL을 보지 않는다.** 개발 환경에서 SQL 로그를 켜고 조회 한 번에 쿼리가 몇 번인지 센다.
- **많은 행을 하나씩 바꾼다.** 만 건을 읽어 고치기보다 `UPDATE` 한 문장이 낫다. 단, 벌크 수정은 영속성 컨텍스트를 거치지 않으므로 이미 읽어 둔 엔티티는 옛값이다.
- **운영에서 `ddl-auto=update`를 쓴다.** 테이블이 의도와 다르게 바뀔 수 있다. 마이그레이션 도구(Flyway, Liquibase)로 관리한다.
- **복잡한 통계까지 JPA로 풀려고 한다.** SQL이 더 읽기 쉬우면 SQL을 쓴다.

## 스스로 확인할 질문
1. `save()`를 부르지 않았는데 값이 바뀌었다. 왜일까?
2. EAGER로 바꾸면 N+1이 해결되는가?
3. 우리 서비스의 목록 API 하나는 쿼리를 몇 번 보내는가?

<details>
<summary>해설 보기</summary>

1. 트랜잭션 안에서 조회한 엔티티는 영속성 컨텍스트가 지켜본다. 값을 바꾸면 커밋할 때 차이를 찾아 `UPDATE`를 보낸다(변경 감지).
2. 아니다. JPQL로 목록을 조회하면 연관된 것을 뒤이어 하나씩 가져와 N+1이 그대로 생길 수 있다. 필요 없는 곳에서도 늘 가져오는 문제까지 더해진다. 필요한 조회에서만 fetch join 등을 쓴다.
3. SQL 로그나 통계를 켜고 한 번 불러 센다. 데이터를 10건에서 20건으로 늘렸을 때 쿼리도 건수만큼 늘면 N+1을 의심한다.

</details>

## 이어서 읽기
- [MyBatis](MyBatis.md)
- [스프링 핵심](스프링%20핵심.md)
- [실행 계획 읽기](../Database/실행%20계획%20읽기.md)

## Reference
확인 날짜: 2026-12-26
- [Jakarta Persistence 3.2 명세](https://jakarta.ee/specifications/persistence/3.2/jakarta-persistence-spec-3.2)
- [Hibernate - Introduction: Tuning (저장소 원문)](https://github.com/hibernate/hibernate-orm/blob/main/documentation/src/main/asciidoc/introduction/Tuning.adoc)
- [Spring Data JPA - Query Methods](https://docs.spring.io/spring-data/jpa/reference/jpa/query-methods.html)
- [Spring Boot - Application Properties](https://docs.spring.io/spring-boot/appendix/application-properties/index.html)
