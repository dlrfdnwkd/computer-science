# DispatcherServlet 깊이 보기

> **한 줄 요약**: 디스패처 서블릿은 모든 요청을 먼저 받는 **안내 데스크**다. 누가 처리할지 찾고(HandlerMapping), 부르는 일을 맡기고(HandlerAdapter), 결과나 예외를 응답으로 바꾸게 한다. 직접 하는 일은 적고 **맡기는 일**이 대부분이다.

## 왜 필요한가
`404`, `405`, `415`, `400`이 컨트롤러에 닿기도 전에 나올 때가 있다. 디스패처 서블릿의 어느 단계인지 알면 로그를 어디서부터 볼지 정해진다.

## 핵심 개념

### 서블릿이란
**서블릿**은 HTTP 요청을 받아 응답을 쓰는 자바 객체의 표준이고, 톰캣 같은 **서블릿 컨테이너**가 부른다. 스프링이 없던 때는 주소마다 서블릿을 하나씩 만들었다. 스프링 MVC는 **서블릿 하나가 모두 받아** 나눠 준다. 이런 모양을 프런트 컨트롤러라고 한다. 로그인 확인, 오류 처리 같은 공통 일을 한곳에서 할 수 있다.

### 요청 하나가 지나가는 순서
```mermaid
sequenceDiagram
    participant D as DispatcherServlet
    participant M as HandlerMapping
    participant A as HandlerAdapter
    participant C as 컨트롤러
    D->>M: 누가 처리하나요?
    M-->>D: 컨트롤러 메서드 + 인터셉터들
    D->>D: 인터셉터 preHandle
    D->>A: 이것을 불러 주세요
    A->>A: 매개변수 채우기 (JSON 읽기, 검증)
    A->>C: 호출
    C-->>A: 결과
    A->>A: 결과를 JSON으로 쓰기
    A-->>D: 끝
    D->>D: postHandle, afterCompletion
```

| 부품 | 하는 일 | 안 될 때 |
|---|---|---|
| **HandlerMapping** | 주소와 방식(GET 등)에 맞는 메서드를 찾는다 | `404`, `405` |
| **HandlerAdapter** | 찾은 것을 실제로 부른다 | |
| 매개변수 채우기(ArgumentResolver) | `@PathVariable`, `@RequestBody` 등의 값을 만든다 | `400` |
| **HttpMessageConverter** | JSON과 객체를 서로 바꾼다 | `400`, `415`, `406` |
| **HandlerExceptionResolver** | 예외를 응답으로 바꾼다 | 없으면 대개 `500` |
| **ViewResolver** | 이름을 화면(템플릿)으로 바꾼다 | 템플릿을 못 찾는 오류 |

Adapter가 따로 있는 까닭은 처리하는 쪽의 모양이 여러 가지이기 때문이다. 어노테이션을 붙인 메서드도, 함수로 적은 경로도, 정적 파일도 디스패처에게는 똑같이 "불러 달라"로 보인다. [어댑터 패턴](../Design/감싸고%20잇는%20패턴.md)의 좋은 예다.

### `@Controller`와 `@RestController`
| | 돌려준 글자 `"home"`의 뜻 | 일하는 부품 |
|---|---|---|
| `@Controller` | 이름이 `home`인 **화면** | ViewResolver |
| `@RestController` | 응답 본문에 쓸 **내용** | HttpMessageConverter |

`@RestController`는 `@Controller`에 `@ResponseBody`를 더한 것이다. 화면을 원했는데 글자 `home`만 보인다면 이것을 확인한다.

### 작게 만들어 보기
찾기, 채우기, 부르기, 예외 바꾸기만 남긴 것이다.

```java
import java.lang.annotation.*;
import java.lang.reflect.*;
import java.util.*;
import java.util.regex.*;

public class TinyDispatcher {
    @Retention(RetentionPolicy.RUNTIME) @interface Get { String value(); }
    @Retention(RetentionPolicy.RUNTIME) @interface Catch { Class<? extends Exception> value(); }

    record Route(Pattern path, Method method) {}
    private final List<Route> routes = new ArrayList<>();
    private final Object controller, advice;

    TinyDispatcher(Object controller, Object advice) {                     // 시작할 때 미리 표를 만든다
        this.controller = controller;
        this.advice = advice;
        for (Method m : controller.getClass().getDeclaredMethods()) {
            Get get = m.getAnnotation(Get.class);
            if (get != null) routes.add(new Route(Pattern.compile(get.value().replaceAll("\\{\\w+}", "([^/]+)")), m));
        }
    }
    String handle(String uri) throws Exception {
        for (Route r : routes) {
            Matcher m = r.path().matcher(uri);
            if (!m.matches()) continue;                                     // 1. 찾기
            Object[] args = new Object[r.method().getParameterCount()];
            try {
                for (int i = 0; i < args.length; i++) {                     // 2. 채우기
                    Class<?> type = r.method().getParameterTypes()[i];
                    args[i] = type == long.class ? (Object) Long.parseLong(m.group(i + 1)) : m.group(i + 1);
                }
            } catch (NumberFormatException e) {
                return "400";
            }
            try {
                return "200 " + r.method().invoke(controller, args);        // 3. 부르기
            } catch (InvocationTargetException e) {                         // 4. 예외 바꾸기
                for (Method h : advice.getClass().getDeclaredMethods()) {
                    Catch c = h.getAnnotation(Catch.class);
                    if (c != null && c.value().isInstance(e.getCause())) return (String) h.invoke(advice, e.getCause());
                }
                throw e;                                                    // 맡을 사람이 없으면 밖으로
            }
        }
        return "404";
    }
    static class Orders {
        @Get("/orders/{id}") String one(long id) {
            if (id > 100) throw new NoSuchElementException("주문 " + id);
            return "주문 " + id;
        }
    }
    static class Errors {
        @Catch(NoSuchElementException.class) String missing(Exception e) { return "404 " + e.getMessage() + " 없음"; }
    }
    public static void main(String[] args) throws Exception {
        TinyDispatcher d = new TinyDispatcher(new Orders(), new Errors());
        for (String uri : List.of("/orders/7", "/orders/999", "/orders/abc", "/members/1"))
            System.out.println(uri + " -> " + d.handle(uri));
        // /orders/7 -> 200 주문 7
        // /orders/999 -> 404 주문 999 없음
        // /orders/abc -> 400
        // /members/1 -> 404
    }
}
```

`/orders/999`와 `/members/1`은 모두 `404`지만 뜻이 다르다. 앞은 **컨트롤러가 불렸고** 주문이 없는 것, 뒤는 **맡을 메서드가 없는 것**이다.

### 상태 코드로 자리 짚기
| 코드 | 어디서 | 먼저 볼 것 |
|---|---|---|
| `401`, `403` | 대개 디스패처 **앞의** 시큐리티 필터 | 컨트롤러 로그가 없으면 시큐리티 설정 |
| `404` | HandlerMapping이나 정적 파일 담당, 또는 내 코드 | 컨트롤러가 불렸는지 |
| `405` | HandlerMapping | 주소는 맞고 GET, POST가 다르다 |
| `415` | 본문을 읽는 변환기. `consumes`를 적었다면 HandlerMapping | 요청의 `Content-Type` |
| `406` | 응답을 쓰는 변환기. `produces`를 적었다면 HandlerMapping | 요청의 `Accept` |
| `400` | 매개변수 채우기, 검증 | 요청 JSON의 모양, `@Valid` |

시작할 때 어떤 주소가 어느 메서드로 이어졌는지 보려면 `org.springframework.web` 로그를 `TRACE`로 잠시 올린다. `DEBUG`에서는 개수만 나온다.

### 스레드는 어떻게 쓰나
전통적인 방식에서는 요청 하나를 **톰캣의 스레드 하나가** 필터부터 응답까지 맡는다. 컨트롤러 안에서 10초를 기다리면 스레드도 10초 동안 묶인다. 모두 묶이면 새 요청은 줄을 선다([프로세스와 스레드](../OS/프로세스와%20스레드.md)).

Java 21부터는 가상 스레드를 켜서 기다리는 값을 줄일 수 있다(`spring.threads.virtual.enabled=true`). DB 연결 수 같은 다른 한도는 그대로다.

WebFlux는 `DispatcherServlet`이 아니라 `DispatcherHandler`를 쓰는 다른 길이다. 생각은 비슷하지만 이 글의 필터, 인터셉터와 클래스가 다르다.

## 실무에서 자주 하는 실수
- **컨트롤러에 `try-catch`를 되풀이한다.** `@RestControllerAdvice`에 모은다.
- **`@ExceptionHandler(Exception.class)` 하나로 모두 `200`에 담는다.** 부르는 쪽과 감시 도구가 실패를 모른다. 알맞은 상태 코드를 쓴다. 이렇게 모두 잡으면 없는 주소의 `NoResourceFoundException`(404)과 `@PreAuthorize`의 거절(403)까지 삼켜 `500`이 되기도 한다. 스프링의 예외는 `ResponseEntityExceptionHandler`에 맡기고, `AccessDeniedException`은 다시 던진다.
- **오류의 `getMessage()`를 그대로 내보낸다.** SQL이나 안쪽 주소가 샌다. 자세한 것은 로그에만 남긴다.
- **`/orders/{id}`와 `/orders/new`가 부딪칠까 걱정해 이상한 주소를 만든다.** 스프링은 더 구체적인 쪽을 고른다. 같은 정도로 맞는 둘이 있으면 오류로 알린다.

## 스스로 확인할 질문
1. 컨트롤러 첫 줄에 중단점을 걸었는데 멈추지 않고 `415`가 온다. 무엇을 보는가?
2. 디스패처 서블릿이 컨트롤러 메서드를 직접 부르지 않고 어댑터를 두는 까닭은?
3. 앞으로 온 요청이 `403`인데 `@RestControllerAdvice`에 넣은 처리가 불리지 않는다. 왜인가?

<details>
<summary>해설 보기</summary>

1. 요청의 `Content-Type`이 `application/json`인지 본다. 본문을 객체로 바꿀 변환기를 찾지 못한 것이다.
2. 처리하는 쪽의 모양이 여러 가지라서다. 새로운 모양이 생겨도 어댑터만 더하면 디스패처는 그대로다.
3. 시큐리티 필터가 디스패처 서블릿보다 앞에서 막았기 때문이다. 시큐리티의 `AccessDeniedHandler`에서 응답을 정한다. `@PreAuthorize`에서 난 거절은 다르다. 디스패처 안쪽이라 advice가 먼저 받는다.

</details>

## 이어서 읽기
- [필터와 인터셉터의 차이](필터와%20인터셉터의%20차이.md)
- [스프링이 요청을 처리하는 과정](스프링이%20요청을%20처리하는%20과정.md)
- [예외 처리](../Design/예외%20처리.md)

## Reference
확인 날짜: 2027-01-01 (예시는 원리를 흉내 낸 것이고 Java 17에서 실행)
- [Spring MVC - DispatcherServlet](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-servlet.html)
- [Spring MVC - 함께 일하는 부품들](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-servlet/special-bean-types.html)
- [Spring MVC - 처리 순서](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-servlet/sequence.html)
- [Spring MVC - 예외](https://docs.spring.io/spring-framework/reference/web/webmvc/mvc-servlet/exceptionhandlers.html)
