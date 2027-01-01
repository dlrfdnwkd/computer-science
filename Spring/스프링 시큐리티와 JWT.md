# 스프링 시큐리티와 JWT

> **한 줄 요약**: 스프링 시큐리티는 컨트롤러 앞에 늘어선 필터들이다. JWT는 서버가 도장을 찍은 신분증으로, **누구나 읽을 수 있지만 고칠 수는 없다.** 직접 만들지 말고 시큐리티의 검증 기능을 쓴다.

## 왜 필요한가
시큐리티를 처음 넣으면 모든 주소가 막히고, 검색으로 찾은 설정을 붙이다 보면 왜 열렸는지 모르게 된다. JWT도 "필터를 직접 만들어 넣는" 예제가 많은데, 검사 하나만 빠져도 누구나 관리자가 된다. 무엇이 무엇을 막는지 알아야 안전하게 줄일 수 있다.

세션과 JWT 중 무엇을 고를지는 [인증과 인가](../Backend/인증과%20인가.md)에서 먼저 본다. **화면과 서버가 하나인 서비스라면 세션이 더 단순하다.**

## 핵심 개념

### 필터 체인
공항과 같다. 신분 확인(인증)을 먼저 하고, 탑승권의 좌석 등급(인가)을 본다. 앞에서 막히면 뒤로 가지 못한다.

```mermaid
flowchart LR
    R[요청] --> A[인증 필터<br>누구인가] --> B[인가 필터<br>해도 되는가] --> C[컨트롤러]
    A -- 신분증이 틀림 --> X[401]
    B -- 로그인 안 함 --> X
    B -- 권한 없음 --> Y[403]
```

인증에 성공하면 결과를 `SecurityContext`에 넣어 두고, 뒤에서는 그것을 꺼내 쓴다. 기본으로 스레드마다 따로 보관하므로 **다른 스레드로 일을 넘기면 따라가지 않는다.**

### 규칙은 위에서부터, 마지막은 모두 막기
```java
@Configuration
@EnableWebSecurity
@EnableMethodSecurity
public class SecurityConfig {
    @Bean
    SecurityFilterChain api(HttpSecurity http) throws Exception {
        return http
            .authorizeHttpRequests(a -> a
                .requestMatchers("/health", "/login").permitAll()
                .requestMatchers("/admin/**").hasAuthority("SCOPE_admin")
                .anyRequest().authenticated())                     // 적지 않은 것은 모두 로그인 필요
            .oauth2ResourceServer(o -> o.jwt(Customizer.withDefaults()))
            .sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .csrf(c -> c.disable())                                // 아래 설명을 보고 정한다
            .build();
    }
}
```

**처음 맞는 규칙 하나만** 적용된다. `anyRequest()`를 위에 두면 그 아래는 쓸모가 없다. 좁은 것을 위에, 넓은 것을 아래에 둔다.

주소로 막는 것만으로는 남의 주문을 보는 일을 막지 못한다. 주인인지는 서비스에서 확인하거나 메서드에 건다.

```java
@PostAuthorize("returnObject.ownerId().toString() == authentication.name")
public OrderView find(long orderId) { ... }
```

`@PostAuthorize`는 **실행한 뒤** 검사한다. 조회에는 괜찮지만 바꾸는 메서드에는 늦다. 그때는 `@PreAuthorize`나 `WHERE id = ? AND owner_id = ?`를 쓴다.

### JWT의 모양
점(`.`)으로 나뉜 세 부분이다.

| 부분 | 내용 |
|---|---|
| 머리(header) | 어떤 방법으로 도장을 찍었는지 |
| 내용(payload) | 누구인지(`sub`), 누가 발급했는지(`iss`), 누구에게 주는지(`aud`), 언제까지인지(`exp`) |
| 서명(signature) | 앞의 두 부분에 찍은 도장 |

내용은 암호가 아니라 **글자 모양만 바꾼 것**(Base64URL)이다. 비밀번호나 주민번호를 넣으면 안 된다. 원리를 JDK만으로 본다.

```java
import java.nio.charset.StandardCharsets;
import java.security.*;
import java.util.*;
import java.util.regex.*;
import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;

public class JwtDemo {
    static final byte[] KEY = new byte[32];
    static { new SecureRandom().nextBytes(KEY); }                 // 연습용. 실제 열쇠는 비밀 저장소에 둔다

    static String b64(byte[] b) { return Base64.getUrlEncoder().withoutPadding().encodeToString(b); }
    static String text(String b) { return new String(Base64.getUrlDecoder().decode(b), StandardCharsets.UTF_8); }

    static byte[] sign(String data) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(KEY, "HmacSHA256"));
            return mac.doFinal(data.getBytes(StandardCharsets.UTF_8));
        } catch (GeneralSecurityException e) { throw new IllegalStateException(e); }
    }

    static String issue(String user, long exp) {
        String head = b64("{\"alg\":\"HS256\"}".getBytes(StandardCharsets.UTF_8));
        String body = b64(("{\"sub\":\"" + user + "\",\"exp\":" + exp + "}").getBytes(StandardCharsets.UTF_8));
        return head + "." + body + "." + b64(sign(head + "." + body));
    }

    static String check(String token, long now) {
        try {
            String[] p = token.split("\\.", -1);
            if (p.length != 3) return "거절: 모양이 다름";
            if (!text(p[0]).equals("{\"alg\":\"HS256\"}")) return "거절: 정해 둔 방법이 아님";      // 토큰이 말하는 방법을 따르지 않는다
            if (!MessageDigest.isEqual(sign(p[0] + "." + p[1]), Base64.getUrlDecoder().decode(p[2]))) return "거절: 서명이 다름";
            Matcher exp = Pattern.compile("\"exp\":(\\d+)").matcher(text(p[1]));
            if (!exp.find() || Long.parseLong(exp.group(1)) <= now) return "거절: 기한이 지남";
            return "통과";
        } catch (IllegalArgumentException e) { return "거절: 모양이 다름"; }        // Base64가 깨진 토큰
    }

    public static void main(String[] args) {
        String token = issue("7", 1_000);
        String[] p = token.split("\\.");
        System.out.println(text(p[1]));                                             // {"sub":"7","exp":1000}
        System.out.println(check(token, 500));                                      // 통과
        System.out.println(check(token, 1_000));                                    // 거절: 기한이 지남

        String admin = b64("{\"sub\":\"1\",\"exp\":1000}".getBytes(StandardCharsets.UTF_8));
        System.out.println(check(p[0] + "." + admin + "." + p[2], 500));            // 거절: 서명이 다름

        String none = b64("{\"alg\":\"none\"}".getBytes(StandardCharsets.UTF_8));
        System.out.println(check(none + "." + admin + ".", 500));                   // 거절: 정해 둔 방법이 아님
        System.out.println(check("a.b.c", 500));                                    // 거절: 모양이 다름
    }
}
```

첫 줄처럼 열쇠 없이도 내용이 읽힌다. `none` 줄은 실제로 있었던 공격이다. "서명 안 함"이라고 적힌 토큰을 믿어 버린 라이브러리들이 있었다. 이 코드는 발급자(`iss`)와 대상(`aud`)도 확인하지 않는다. **실제 서비스에서는 쓰지 말고** 시큐리티에 맡긴다.

### 시큐리티에 맡기기
부트 4에서는 `spring-boot-starter-security-oauth2-resource-server`를 더한다. 예전 이름은 `spring-boot-starter-oauth2-resource-server`다. 로그인 서버(인증 서버)가 따로 있다면 주소만 적는다. 그러면 공개 열쇠를 받아 와 서명, 기한, 발급자를 확인하고, 토큰의 `scope`를 `SCOPE_` 권한으로 바꿔 준다.

```yaml
spring:
  security:
    oauth2:
      resourceserver:
        jwt:
          issuer-uri: https://login.example.com
          audiences: order-api          # 다른 서비스용 토큰을 받지 않는다
```

| 서명 방법 | 열쇠 | 알맞은 곳 |
|---|---|---|
| HS256 | 만드는 쪽과 확인하는 쪽이 **같은 열쇠** | 서버 하나. 확인만 하는 쪽도 위조할 수 있게 된다 |
| RS256, ES256 | 비밀 열쇠로 만들고 **공개 열쇠로 확인** | 여러 서비스. [암호화 기초](../Web/암호화%20기초.md) |

### 로그아웃이 어려운 이유
JWT는 서버에 묻지 않고 확인하므로, 한번 준 토큰은 기한까지 통한다. 그래서 둘로 나눈다.

- **접근 토큰**: 몇 분에서 몇십 분만 쓴다. 훔쳐 가도 금방 못 쓴다.
- **갱신 토큰**: 새 접근 토큰을 받을 때만 쓴다. 서버에 기록해 두고 **쓸 때마다 새것으로 바꾼다.** 이미 쓴 것이 또 오면 도둑맞은 것으로 보고 모두 끊는다.

"지금 바로 모든 기기에서 내보내기"가 꼭 필요하다면 결국 서버에 기록을 두어야 한다. 그렇다면 세션이 더 나은 답일 수 있다.

### CSRF를 꺼도 되는가
CSRF는 브라우저가 쿠키를 **알아서 붙이는** 점을 노린다. 물어볼 것은 "세션을 쓰는가"가 아니라 **"인증 정보가 자동으로 붙는가"** 다.

| 토큰을 보내는 방법 | CSRF 보호 |
|---|---|
| `Authorization` 헤더에 코드로 넣는다 | 꺼도 된다 |
| 쿠키에 담는다. JWT여도 마찬가지다 | **켜 둔다** |

위의 설정은 첫째 경우로, 앱이나 다른 서버가 부르는 API에 맞는다. 브라우저라면 토큰을 `localStorage`에 두지 않는다([이유](../Backend/인증과%20인가.md)). 갱신 토큰만 쿠키에 담아도 그 주소에는 CSRF 보호가 필요하다.

## 실무에서 자주 하는 실수
- **내용만 풀어 보고 믿는다.** 서명을 확인하지 않는 `decode`와 확인하는 `verify`를 헷갈린다.
- **모든 주소를 열어 두고 위험한 것만 막는다.** 새 주소를 만들 때마다 구멍이 생긴다. 반대로 한다.
- **권한을 토큰에만 둔다.** 관리자에서 빠진 사람이 기한까지 관리자다. 중요한 일은 DB에서 다시 확인한다.
- **401과 403을 섞는다.** 401은 "누구인지 모르겠다", 403은 "누구인지 알지만 안 된다"다.
- **열쇠를 코드에 적거나 짧은 글자로 만든다.** 짧으면 맞혀 볼 수 있다. HS256은 무작위 32바이트 이상을 쓴다.

## 스스로 확인할 질문
1. JWT의 내용을 고쳐 `"sub":"1"`로 바꾸면 왜 통하지 않는가?
2. 서비스 다섯 개가 HS256 열쇠 하나를 나눠 가졌다. 하나가 뚫리면 어떻게 되는가?
3. `.anyRequest().permitAll()` 아래에 `/admin/**` 규칙을 적으려 한다. 무엇이 문제인가?

<details>
<summary>해설 보기</summary>

1. 서명은 머리와 내용 전체로 계산한다. 내용이 바뀌면 서명도 달라져야 하는데, 열쇠가 없으니 맞는 서명을 만들 수 없다.
2. 그 열쇠로 누구의 토큰이든 만들어 다섯 서비스에 모두 들어갈 수 있다. 공개 열쇠 방식이면 확인만 하는 서비스에는 만들 열쇠가 없다.
3. 위에서부터 처음 맞는 규칙만 쓰므로 관리자 주소도 이미 열린 셈이다. 시큐리티는 `anyRequest()` 뒤에 규칙을 더하면 시작할 때 오류를 낸다. 좁은 규칙을 위에 둔다.

</details>

## 이어서 읽기
- [권한 설계](../Backend/권한%20설계.md)
- [시큐리티가 인증하는 과정](시큐리티가%20인증하는%20과정.md)
- [인증과 인가](../Backend/인증과%20인가.md)
- [웹 보안](../Web/웹%20보안.md)
- [암호화 기초](../Web/암호화%20기초.md)
- [스프링이 요청을 처리하는 과정](스프링이%20요청을%20처리하는%20과정.md)

## Reference
확인 날짜: 2026-12-27
- [Spring Security - Architecture](https://docs.spring.io/spring-security/reference/servlet/architecture.html)
- [Spring Security - Authorize HTTP Requests](https://docs.spring.io/spring-security/reference/servlet/authorization/authorize-http-requests.html)
- [Spring Security - Method Security](https://docs.spring.io/spring-security/reference/servlet/authorization/method-security.html)
- [Spring Security - OAuth 2.0 Resource Server JWT](https://docs.spring.io/spring-security/reference/servlet/oauth2/resource-server/jwt.html)
- [Spring Security - CSRF](https://docs.spring.io/spring-security/reference/features/exploits/csrf.html)
- [RFC 7519 - JSON Web Token](https://www.rfc-editor.org/rfc/rfc7519.html)
- [RFC 8725 - JWT Best Current Practices](https://www.rfc-editor.org/rfc/rfc8725.html)
