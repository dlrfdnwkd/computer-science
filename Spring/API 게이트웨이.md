# API 게이트웨이

> **한 줄 요약**: 게이트웨이는 여러 서비스 앞에 세운 **하나의 정문**이다. 주소를 보고 알맞은 서비스로 보내고, 모든 요청에 똑같이 필요한 일을 한 번에 한다. 업무 규칙을 넣기 시작하면 모두가 기다리는 병목이 된다.

## 왜 필요한가
서비스가 다섯 개면 앱은 주소 다섯 개를 알아야 하고, 로그인 확인과 요청 수 제한도 다섯 번 만든다. 서비스를 합치거나 나누면 앱도 고쳐야 한다. 정문을 하나 두면 안쪽이 바뀌어도 밖에서는 모른다.

**서비스가 하나라면 대개 필요 없다.** 나눌지 말지는 [MSA와 스프링](MSA와%20스프링.md)에서 먼저 본다.

## 핵심 개념

### 비슷한 것과 견주기
| | 보는 것 | 잘하는 일 |
|---|---|---|
| **로드 밸런서** | 어느 서버가 한가하고 살아 있나 | **같은** 서비스의 여러 서버에 나누기 |
| **리버스 프록시**(Nginx 등) | 주소와 호스트 | HTTPS 끝내기, 정적 파일, 전달 |
| **API 게이트웨이** | 주소, 헤더, 토큰 등 API의 사정 | **다른** 서비스로 나누기, 토큰 확인, 요청 수 제한, 주소 바꾸기 |
| **DispatcherServlet** | 주소와 방식 | **한 앱 안에서** 메서드 고르기 |

경계는 흐리다. Nginx로도 게이트웨이의 많은 일을 할 수 있다. 이름보다 **무엇을 시킬지**로 고른다.

### Spring Cloud Gateway의 세 낱말
```mermaid
flowchart LR
    R[요청] --> M{Predicate<br>조건에 맞나} -- 맞는 Route --> A[Filter<br>보내기 전] --> S[서비스] --> B[Filter<br>받은 뒤] --> O[응답]
```

| 말 | 뜻 |
|---|---|
| **Route** | 길 하나. 이름, 보낼 주소, 조건들, 필터들 |
| **Predicate** | 이 길로 보낼 조건. 주소, 방식, 헤더, 시간 등 |
| **Filter** | 보내기 전이나 받은 뒤에 요청과 응답을 고치는 일 |

여기의 필터는 **게이트웨이의 필터**다. [서블릿 필터](필터와%20인터셉터의%20차이.md)와 생각은 같지만 다른 클래스다.

```yaml
spring:
  cloud:
    gateway:
      server:
        webflux:
          routes:
            - id: orders
              uri: http://order-service:8080
              predicates:
                - Path=/api/orders/**
              filters:
                - RemoveRequestHeader=X-User-Id     # 밖에서 지어낸 값을 버린다
                - StripPrefix=1                     # /api/orders/7 → /orders/7
```

`X-User-Id`를 지우는 일은 **모든 길에** 필요하다. 길을 더할 때 빠뜨리지 않도록 모든 길에 걸리는 `default-filters`에 두는 편이 낫다. 위의 `routes`와 같은 높이(`spring.cloud.gateway.server.webflux.default-filters`)에 적는다. 공식 문서의 예시에는 옛 위치가 남아 있는데, 5.1.1 소스에서 확인한 이름은 이것이다.

위는 WebFlux판의 설정이다. 버전에 따라 설정 이름이 바뀌었다. 옛 글의 `spring.cloud.gateway.routes`를 그대로 옮기지 말고 쓰는 버전의 문서를 본다.

두 가지 종류가 있다. **WebFlux**판(`spring-cloud-starter-gateway-server-webflux`)은 Netty에서 돌고 서블릿 컨테이너에서는 돌지 않는다. **WebMVC**판(`spring-cloud-starter-gateway-server-webmvc`)은 익숙한 서블릿 방식이다. 둘의 스타터와 설정 이름이 다르므로 하나를 고르고 섞지 않는다.

### 작게 만들어 보기
```java
import java.util.*;
import java.util.function.*;

public class TinyGateway {
    record Request(String path, Map<String, String> headers) {}
    record Route(String id, String uri, Predicate<Request> when, List<UnaryOperator<Request>> filters) {}

    static Predicate<Request> path(String prefix) {                // "/api/orders"와 그 아래만
        return r -> r.path().equals(prefix) || r.path().startsWith(prefix + "/");
    }
    static UnaryOperator<Request> strip(int parts) {
        return r -> {
            String[] p = r.path().substring(1).split("/");
            return new Request("/" + String.join("/", Arrays.copyOfRange(p, Math.min(parts, p.length), p.length)), r.headers());
        };
    }
    static UnaryOperator<Request> removeHeader(String name) {      // 헤더 이름은 대소문자를 가리지 않는다
        return r -> {
            Map<String, String> h = new TreeMap<>(r.headers());
            h.keySet().removeIf(k -> k.equalsIgnoreCase(name));
            return new Request(r.path(), h);
        };
    }
    static String send(List<Route> routes, Request request) {
        for (Route route : routes) {                               // 위에서부터 처음 맞는 길
            if (!route.when().test(request)) continue;
            Request r = request;
            for (UnaryOperator<Request> f : route.filters()) r = f.apply(r);
            return route.id() + " -> " + route.uri() + r.path() + " " + r.headers();
        }
        return "404";
    }
    public static void main(String[] args) {
        List<Route> routes = List.of(
            new Route("orders", "http://order-service:8080", path("/api/orders"), List.of(removeHeader("X-User-Id"), strip(1))),
            new Route("products", "http://product-service:8080", path("/api/products"), List.of(removeHeader("X-User-Id"), strip(1))));
        System.out.println(send(routes, new Request("/api/orders/7", Map.of("x-user-id", "admin", "Accept", "json"))));
        System.out.println(send(routes, new Request("/api/products", Map.of())));
        System.out.println(send(routes, new Request("/api/orders-old", Map.of())));
        // orders -> http://order-service:8080/orders/7 {Accept=json}
        // products -> http://product-service:8080/products {}
        // 404
    }
}
```

### 무엇을 맡기고 무엇을 맡기지 않나
| 맡긴다 | 맡기지 않는다 |
|---|---|
| 길 나누기, 주소 바꾸기 | 할인 계산, 주문 상태 확인 같은 업무 규칙 |
| 토큰의 서명과 만료 확인 | "이 주문이 이 사람 것인가" |
| [요청 수 제한](../Backend/요청%20수%20제한.md) | DB 조회 |
| 시간 제한, 요청 번호 붙이기 | 여러 서비스의 답을 복잡하게 합치기 |

화면에 맞춰 여러 답을 합쳐야 한다면 게이트웨이보다 **화면용 서버(BFF)** 를 따로 둔다.

### 꼭 챙길 것
1. **안쪽 서비스도 토큰을 확인한다.** 게이트웨이를 거치지 않고 들어오는 길이 하나만 있어도 뚫린다. 안쪽 서비스는 밖에서 바로 닿지 않게 네트워크로도 막는다.
2. **게이트웨이를 여러 대 둔다.** 하나가 죽으면 모두 멈춘다.
3. **시간 제한을 둔다.** 느린 서비스 하나가 게이트웨이의 연결을 모두 붙잡으면 멀쩡한 서비스까지 막힌다. 바깥의 제한은 안쪽보다 조금 길게 둔다.
4. **다시 시도는 조심한다.** 결제 같은 POST를 다시 보내면 두 번 처리될 수 있다([확장과 장애 대비](../Backend/확장과%20장애%20대비.md)).
5. **`X-Forwarded-For`를 아무에게서나 믿지 않는다.** 누구나 지어낼 수 있다. 믿는 프록시를 `spring.cloud.gateway.server.webflux.trusted-proxies`에 정규식으로 정한다.

WebFlux판에서는 적은 수의 스레드가 많은 요청을 번갈아 맡는다. 필터 안에서 **기다리는 코드**(JDBC 조회, `Thread.sleep`)를 쓰면 다른 요청까지 함께 멈춘다.

### 꼭 스프링이어야 하나
| 상황 | 먼저 볼 것 |
|---|---|
| 쿠버네티스에서 길만 나눈다 | Ingress나 Gateway API |
| 클라우드를 쓰고 운영을 줄이고 싶다 | 클라우드의 게이트웨이 서비스. 요청 수에 따른 비용을 확인 |
| 팀이 Java를 잘 알고 자바로 고칠 일이 많다 | Spring Cloud Gateway |

## 실무에서 자주 하는 실수
- **게이트웨이 배포를 한 팀만 할 수 있다.** 모든 팀이 길 하나 더하려고 기다린다. 길 설정을 각 팀이 고칠 수 있게 나눈다.
- **조건이 넓은 길을 앞에 둔다.** `/api/**`가 먼저 맞아 뒤의 길이 쓰이지 않는다. 좁은 것을 앞에 둔다.
- **CORS를 게이트웨이와 서비스 양쪽에서 켠다.** 같은 헤더가 두 번 붙어 브라우저가 막는다. 한쪽에서만 한다.

## 스스로 확인할 질문
1. 서비스가 하나이고 서버만 세 대다. 게이트웨이가 필요한가?
2. 게이트웨이에서 토큰을 확인했다. 주문 서비스는 `X-User-Id`만 믿어도 되는가?
3. 상품 서비스가 느려졌더니 주문 API까지 느려졌다. 게이트웨이에서 무엇을 보는가?

<details>
<summary>해설 보기</summary>

1. 대개 필요 없다. 같은 서비스를 나누는 일은 로드 밸런서가 한다.
2. 위험하다. 게이트웨이를 거치지 않는 길이 있으면 누구나 그 헤더를 지어낼 수 있다. 토큰을 함께 넘겨 다시 확인한다.
3. 길마다 시간 제한이 있는지, 상품으로 가는 연결이 전체를 다 차지하지 않는지 본다. 계속 느리면 차단기로 바로 실패시킨다.

</details>

## 이어서 읽기
- [MSA와 스프링](MSA와%20스프링.md)
- [시큐리티가 인증하는 과정](시큐리티가%20인증하는%20과정.md)
- [요청 수 제한](../Backend/요청%20수%20제한.md)

## Reference
확인 날짜: 2027-01-01 (순수 자바 예시는 Java 17에서 실행, 게이트웨이 설정은 실행하지 못해 공식 문서와 대조)
- [Spring Cloud Gateway (확인한 버전 5.1.1)](https://spring.io/projects/spring-cloud-gateway)
- [Spring Cloud Gateway - 낱말](https://docs.spring.io/spring-cloud-gateway/reference/spring-cloud-gateway-server-webflux/glossary.html)
- [Spring Cloud Gateway - 동작 방식](https://docs.spring.io/spring-cloud-gateway/reference/spring-cloud-gateway-server-webflux/how-it-works.html)
- [Spring Cloud Gateway - 조건](https://docs.spring.io/spring-cloud-gateway/reference/spring-cloud-gateway-server-webflux/request-predicates-factories.html)
- [Spring Cloud Gateway - 모든 길에 거는 필터](https://docs.spring.io/spring-cloud-gateway/reference/spring-cloud-gateway-server-webflux/gatewayfilter-factories/default-filters.html)
- [Spring Cloud Gateway - 전달 헤더](https://docs.spring.io/spring-cloud-gateway/reference/spring-cloud-gateway-server-webflux/httpheadersfilters.html)
