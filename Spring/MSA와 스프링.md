# MSA와 스프링

> **한 줄 요약**: MSA(Microservices Architecture, 마이크로서비스 아키텍처)는 서비스를 업무별로 나눠 **팀이 따로 배포하게** 하는 방법이다. 얻는 것은 독립이고, 내는 값은 네트워크와 운영의 복잡함이다. 나눌 이유가 분명할 때만 쓴다.

## 왜 필요한가
한 덩어리(모놀리스)를 50명이 함께 고치면 배포 한 번에 모두가 기다린다. 결제만 고쳤는데 상품까지 다시 띄워야 한다. MSA는 이 문제를 푼다. 하지만 5명이 만드는 서비스를 열 개로 나누면, 없던 문제만 열 배가 된다. **무엇을 풀려는지**부터 분명해야 한다.

나누는 때와 기준은 [계층과 아키텍처](../Design/계층과%20아키텍처.md)에서 다뤘다. 이 글은 나누기로 했을 때 무엇이 필요하고 스프링으로 어떻게 하는지를 본다.

## 핵심 개념

### 얻는 것과 내는 것
| 얻는 것 | 내는 것 |
|---|---|
| 팀마다 따로 배포한다 | 서로의 약속(API)을 깨지 않게 관리해야 한다 |
| 바쁜 서비스만 늘린다 | 메서드 호출이 네트워크 호출이 된다. 느리고 실패한다 |
| 하나가 죽어도 나머지는 산다 | 그렇게 되도록 **직접 만들어야** 한다 |
| 서비스마다 알맞은 기술을 쓴다 | 배포, 감시, 보안을 서비스 수만큼 해야 한다 |

셋째 줄을 숫자로 본다. 주문 하나가 여러 서비스를 차례로 부르고, 각각 99.9% 살아 있다고 하자.

```java
public class ChainAvailability {
    public static void main(String[] args) {
        for (int services : new int[]{1, 5, 10, 30}) {
            double up = Math.pow(0.999, services);
            System.out.printf("%d개: %.2f%%, 한 달에 %.0f분 멈춤%n", services, up * 100, (1 - up) * 30 * 24 * 60);
        }
        // 1개: 99.90%, 한 달에 43분 멈춤
        // 5개: 99.50%, 한 달에 216분 멈춤
        // 10개: 99.00%, 한 달에 430분 멈춤
        // 30개: 97.04%, 한 달에 1277분 멈춤
    }
}
```

나누기만 하면 **오히려 더 자주 멈춘다.** (서로 따로 고장 난다고 보고 어림한 값이다.) 그래서 "하나가 죽어도 나머지가 버티는" 장치가 꼭 필요하다.

### 가장 중요한 규칙: DB를 나눠 가진다
서비스를 나누고 DB를 함께 쓰면 **나누지 않은 것만 못하다.** 표 하나를 바꿀 때 모든 서비스가 함께 배포해야 하기 때문이다. 남의 데이터는 API로 묻거나, 이벤트를 받아 필요한 만큼만 내 쪽에 복사해 둔다.

그 대가로 한 트랜잭션으로 묶을 수 없다. [사가와 아웃박스](../Backend/아웃박스와%20사가%20만들기.md)가 필요해진다.

### 필요한 부품
```mermaid
flowchart LR
    U[앱, 웹] --> G[API 게이트웨이] --> O[주문] & P[상품]
    O -- 바로 답이 필요 --> P
    O -- 알리기만 --> Q[(메시지 브로커)] --> N[알림] & S[배송]
```

| 부품 | 하는 일 | 스프링 쪽 도구 | 쿠버네티스를 쓴다면 |
|---|---|---|---|
| 게이트웨이 | 들어오는 문을 하나로. 로그인 확인, 요청 수 제한 | Spring Cloud Gateway | Ingress, Gateway API로도 가능 |
| 서비스 찾기 | 주소가 바뀌어도 이름으로 부른다 | Spring Cloud LoadBalancer, Eureka | **Service가 이미 해 준다** |
| 설정 모으기 | 여러 서비스의 설정을 한곳에서 | Spring Cloud Config | ConfigMap, Secret |
| 차단기 | 아픈 서비스를 그만 부른다 | Spring Cloud Circuit Breaker | 서비스 메시로도 가능 |
| 추적 | 요청 하나가 지나간 길을 잇는다 | Micrometer Tracing | 그대로 쓴다 |

쿠버네티스가 이미 해 주는 것을 스프링으로 또 만들지 않는다.

### 다른 서비스 부르기
인터페이스만 적으면 스프링이 부르는 코드를 만들어 준다.

```java
@HttpExchange("/products")
public interface ProductClient {
    @GetExchange("/{id}")
    Product find(@PathVariable long id);
}

@Configuration
class ClientConfig {
    @Bean
    ProductClient productClient(RestClient.Builder builder) {
        var http = new JdkClientHttpRequestFactory(HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(1)).build());
        http.setReadTimeout(Duration.ofSeconds(2));                // 꼭 정한다
        RestClient client = builder.baseUrl("http://product").requestFactory(http).build();
        return HttpServiceProxyFactory.builderFor(RestClientAdapter.create(client)).build().createClient(ProductClient.class);
    }
}
```

부트 4에서는 `spring-boot-starter-restclient`를 더해야 `RestClient.Builder`를 받을 수 있다. `RestTemplate`은 이제 `RestClient`를 쓰라고 안내하며 사용 중단(deprecated)으로 표시되어 있다. 새 코드에는 쓰지 않는다.

### 실패를 번지지 않게
1. **시간 제한**: 가장 먼저, 모든 호출에 둔다. 없으면 상대가 느려질 때 우리 스레드가 모두 기다리다 함께 멈춘다.
2. **재시도**: 조회처럼 두 번 해도 되는 것만, 조금씩 늘려 기다리며 한다. 층마다 3번씩 **다시** 부르면(처음까지 4번) 세 층에서 최대 64번이 된다. 한 층에서만 한다.
3. **차단기**: 계속 실패하면 잠시 부르지 않고 바로 실패시킨다. 상대가 쉴 틈을 준다.
4. **대신할 답**: 추천이 죽었으면 인기 상품을 보여 준다. 결제처럼 대신할 답이 없으면 솔직하게 실패를 알린다.

자세한 것은 [확장과 장애 대비](../Backend/확장과%20장애%20대비.md)에 있다.

### 부를까, 알릴까
| | 바로 부르기(HTTP, gRPC) | 이벤트로 알리기 |
|---|---|---|
| 알맞은 때 | 답이 있어야 다음을 한다 | 상대가 나중에 해도 된다 |
| 상대가 죽으면 | 나도 못 한다 | 살아난 뒤 처리한다 |
| 어려운 점 | 줄줄이 느려진다 | 순서, 중복, 흐름 따라가기 |

주문이 끝난 뒤의 알림, 적립, 배송 요청은 이벤트가 맞다. 줄줄이 부르는 사슬이 길어질수록 위의 표처럼 약해진다.

### 서비스 사이의 로그인
- 게이트웨이에서 확인했다고 안쪽이 그냥 믿으면, 안쪽 하나만 뚫려도 전부 열린다. **각 서비스도 토큰을 확인한다.** [JWT](스프링%20시큐리티와%20JWT.md)의 공개 열쇠 방식이 여기에 맞는다.
- `X-User-Id` 같은 헤더는 밖에서 지어낼 수 있다. 게이트웨이가 지우고 새로 넣게 한다.

### 나누기 전에: 모듈러 모놀리스
배포는 하나로 두고 안에서 업무별로 벽을 세우는 방법이다. Spring Modulith는 벽을 넘는 코드를 테스트에서 잡아 준다. 경계가 맞는지 싸게 확인해 볼 수 있고, 정말 필요할 때 한 부분만 떼어 낸다.

## 실무에서 자주 하는 실수
- **"요즘은 MSA라서" 나눈다.** 서비스를 나누면 화면 하나를 고치는 데 저장소 다섯 개를 바꾸기도 한다. 함께 배포해야 한다면 나눈 것이 아니다.
- **엔티티가 담긴 공통 라이브러리를 나눠 쓴다.** 라이브러리를 올릴 때마다 모두 배포해야 한다.
- **추적 없이 시작한다.** 느린 요청의 원인을 찾으려고 서비스 열 개의 로그를 눈으로 맞춘다.
- **내 PC에서 모두 띄워야 개발할 수 있다.** 약속(API)만으로 따로 시험할 수 있게 계약 테스트를 둔다.
- **표 하나마다 서비스를 만든다.** 업무가 아니라 데이터로 나누면 무엇을 해도 여럿을 불러야 한다.

## 스스로 확인할 질문
1. 5명이 만드는 쇼핑몰이다. MSA로 시작하자는 의견에 어떻게 답하겠는가?
2. 주문 화면에 상품 이름이 필요하다. 상품 서비스를 매번 부르는 것 말고 어떤 방법이 있는가?
3. 상품 서비스가 느려지자 주문 서비스까지 멈췄다. 가장 먼저 무엇을 확인하는가?

<details>
<summary>해설 보기</summary>

1. 지금 겪는 문제가 무엇인지 묻는다. 배포를 서로 기다리지 않는 5명이라면 얻을 것이 적고 운영할 것만 는다. 모듈로 벽을 세운 한 덩어리로 시작하고, 특정 부분만 자주 배포하거나 크게 늘려야 할 때 그곳을 뗀다.
2. 주문할 때의 이름을 주문에 함께 저장한다. 나중에 상품 이름이 바뀌어도 주문 내역은 그때의 이름이 맞으므로 오히려 옳은 설계다. 최신 이름이 필요하면 상품 변경 이벤트를 받아 복사해 둔다.
3. 상품을 부르는 곳에 시간 제한이 있는지 본다. 없으면 주문의 스레드와 연결이 모두 상품을 기다리느라 묶인다. 그다음 차단기와 대신할 답을 둔다.

</details>

## 이어서 읽기
- [API 게이트웨이](API%20게이트웨이.md)
- [계층과 아키텍처](../Design/계층과%20아키텍처.md)
- [분산 시스템 기초](../Backend/분산%20시스템%20기초.md)
- [아웃박스와 사가 만들기](../Backend/아웃박스와%20사가%20만들기.md)
- [쿠버네티스 기초](../Backend/쿠버네티스%20기초.md)

## Reference
확인 날짜: 2026-12-27
- [Martin Fowler - Microservices](https://martinfowler.com/articles/microservices.html)
- [Martin Fowler - Microservice Trade-Offs](https://martinfowler.com/articles/microservice-trade-offs.html)
- [Spring Framework - REST Clients](https://docs.spring.io/spring-framework/reference/integration/rest-clients.html)
- [Spring Cloud Gateway](https://docs.spring.io/spring-cloud-gateway/reference/)
- [Spring Cloud Circuit Breaker](https://docs.spring.io/spring-cloud-circuitbreaker/reference/)
- [Spring Modulith](https://docs.spring.io/spring-modulith/reference/verification.html)
