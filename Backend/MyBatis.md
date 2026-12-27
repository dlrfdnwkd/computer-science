# MyBatis

> **한 줄 요약**: MyBatis는 **SQL은 내가 쓰고, 값 넣기와 결과 담기는 맡기는** 도구다. 가장 중요한 규칙은 하나다. 값은 `#{}`로 넣고, `${}`에는 사용자의 입력을 절대 넣지 않는다.

## 왜 필요한가
[JPA](JPA와%20영속성%20컨텍스트.md)는 SQL을 대신 만들어 준다. 하지만 조건이 많은 조회 화면, 통계, 오래된 테이블처럼 SQL을 직접 다듬어야 하는 일도 많다. 국내의 업무 시스템에서도 자주 만난다.

| | MyBatis | JPA |
|---|---|---|
| SQL | 직접 쓴다 | 만들어 준다 |
| 바뀐 값 저장 | `UPDATE`를 직접 부른다 | 바뀐 것을 찾아 저장한다 |
| 알맞은 곳 | 복잡한 조회, 통계 | 저장과 변경 규칙이 많은 곳 |
| DB를 바꾸면 | SQL을 고친다 | 상대적으로 덜 고친다 |

둘을 함께 써도 된다. 다만 JPA가 아직 DB에 보내지 않은 변경은 MyBatis의 조회에 보이지 않으므로, **같은 트랜잭션(같은 DB 연결)** 안에서 먼저 `flush()`를 부른다.

## 핵심 개념

### 매퍼: 메서드와 SQL을 잇는다
```java
@Mapper
public interface OrderMapper {
    List<OrderRow> search(OrderSearch condition);
}
```

```xml
<mapper namespace="com.example.OrderMapper">
  <select id="search" resultType="com.example.OrderRow">
    SELECT id, member_name, status, created_at
    FROM orders
    <where>
      <if test="status != null">AND status = #{status}</if>
      <if test="name != null and name != ''">AND member_name = #{name}</if>
      <if test="ids != null and !ids.isEmpty()">
        AND id IN
        <foreach collection="ids" item="id" open="(" separator="," close=")">#{id}</foreach>
      </if>
    </where>
    ORDER BY id DESC
  </select>
</mapper>
```

- `<where>`는 안에 조건이 있을 때만 `WHERE`를 붙이고, 맨 앞의 `AND`를 지운다. `WHERE 1=1`을 쓸 필요가 없다.
- XML 안에서 `<`는 태그로 읽힌다. `&lt;`로 쓰거나 `<![CDATA[ ... ]]>`로 감싼다.
- `member_name`을 `memberName`에 담으려면 `mapUnderscoreToCamelCase` 설정을 켠다.

### `#{}`와 `${}`
`#{}`는 자리만 `?`로 비워 두고 값을 **따로** 보낸다. `${}`는 글자를 SQL에 **그대로 붙인다.** 흉내 내 보면 차이가 보인다.

```java
import java.util.*;
import java.util.regex.*;

public class Binding {
    static String bind(String sql, Map<String, String> in, List<String> values) {
        Matcher m = Pattern.compile("([#$])\\{(\\w+)}").matcher(sql);
        return m.replaceAll(r -> {
            String v = in.get(r.group(2));
            if (r.group(1).equals("$")) return Matcher.quoteReplacement(v);      // 그대로 붙인다
            values.add(v);                                                       // 값은 따로
            return "?";
        });
    }

    static final Map<String, String> SORT = Map.of("최신순", "created_at DESC", "이름순", "member_name ASC");
    static String orderBy(String asked) { return SORT.getOrDefault(asked, "id DESC"); }      // 정해 둔 것만

    public static void main(String[] args) {
        Map<String, String> in = Map.of("name", "x' OR '1'='1");
        List<String> values = new ArrayList<>();
        System.out.println(bind("WHERE name = #{name}", in, values) + " " + values);   // WHERE name = ? [x' OR '1'='1]
        System.out.println(bind("WHERE name = '${name}'", in, values));                // WHERE name = 'x' OR '1'='1'
        System.out.println(orderBy("이름순"));                                          // member_name ASC
        System.out.println(orderBy("1; DROP TABLE orders"));                           // id DESC
    }
}
```

둘째 줄은 조건이 늘 참이 되어 모두의 자료가 나온다. [SQL 인젝션](../Web/웹%20보안.md)이다.

컬럼 이름이나 정렬 방향은 `?`로 넣을 수 없어 `${}`가 필요하다. 그때는 위의 `orderBy`처럼 **코드가 정해 둔 것 중에서** 고른 글자만 넣는다.

### 여러 건을 담는 두 가지 함정
**N+1.** `<collection select="...">`로 주문마다 상품을 다시 조회하면 주문 100건에 쿼리가 101번 나간다. 조인해서 한 번에 가져오거나, 주문 번호를 모아 `IN`으로 한 번 더 조회한다.

**조인과 페이지 나누기.** 주문과 상품을 조인하면 주문 하나가 여러 줄이 된다. 여기에 20줄 제한을 걸면 주문 20건이 아니다. 주문 번호 20개를 먼저 뽑고 그것으로 조인한다.

### 많이 넣기
한 건씩 1만 번 보내면 오가는 시간이 쌓인다. `ExecutorType.BATCH`로 모아 보내거나, `<foreach>`로 한 문장에 여러 줄을 넣는다. Oracle은 버전에 따라 `VALUES (...), (...)`를 쓸 수 없으니 `BATCH`를 쓴다. 한 문장에 넣을 수 있는 값의 수에는 DB마다 한도가 있으니 500~1,000건씩 나누는 식으로 시작해 재 본다.

## 실무에서 자주 하는 실수
- **`<if>`가 모두 빠져 조건 없는 `UPDATE`나 `DELETE`가 된다.** 전체가 바뀐다. 바꾸는 SQL의 핵심 조건은 `<if>`로 감싸지 않는다.
- **`<if test="type == 'Y'">`가 맞지 않는다.** 한 글자는 문자(char)로 읽혀 글자열과 다를 수 있다. `'Y'.toString()`으로 쓰거나 바깥을 작은따옴표, 안을 큰따옴표로 쓴다.
- **`SELECT *`를 쓴다.** 컬럼이 늘면 쓰지 않는 큰 값까지 실어 온다.
- **한 SQL로 모든 화면을 처리한다.** `<if>`가 스무 개면 어떤 SQL이 나갈지 아무도 모른다. 화면별로 나눈다.
- **실제 나간 SQL을 보지 않는다.** 개발 환경에서 로그로 확인하고 [실행 계획](../Database/실행%20계획%20읽기.md)을 본다. 운영 로그에는 개인정보가 남지 않게 한다.

## 스스로 확인할 질문
1. `ORDER BY #{column}`은 왜 원하는 대로 정렬되지 않는가?
2. `LIKE '%${word}%'`를 안전하게 바꾸려면?
3. 목록 ids가 비었을 때 위의 SQL은 무엇을 돌려주는가? 그것이 맞는가?

<details>
<summary>해설 보기</summary>

1. 컬럼이 아니라 글자 값 하나로 들어간다. 모든 줄에 같은 값이라 순서가 정해지지 않거나, DB에 따라 오류가 난다. 정해 둔 컬럼 중에서 고른다.
2. `LIKE CONCAT('%', #{word}, '%')`처럼 값은 `#{}`로 넣는다. DB마다 붙이는 방법이 다르니 [DB마다 다른 SQL](../Database/DB마다%20다른%20SQL.md)을 본다. 앞에 `%`가 있으면 보통의 인덱스를 쓰기 어려운 것은 따로 생각한다.
3. `ids` 조건이 빠져 **전체**가 나온다. "고른 것이 없음"이라면 빈 결과가 맞다. 부르기 전에 비었는지 확인해 바로 빈 목록을 돌려준다.

</details>

## 이어서 읽기
- [JPA와 영속성 컨텍스트](JPA와%20영속성%20컨텍스트.md)
- [SQL 핵심](../Database/SQL%20핵심.md)
- [DB마다 다른 SQL](../Database/DB마다%20다른%20SQL.md)

## Reference
확인 날짜: 2026-12-27 (`Binding` 예시는 실행했다. MyBatis 매퍼는 라이브러리가 없어 실행하지 못하고 공식 문서와 대조했다)
- [MyBatis - Mapper XML](https://mybatis.org/mybatis-3/sqlmap-xml.html)
- [MyBatis - Dynamic SQL](https://mybatis.org/mybatis-3/dynamic-sql.html)
