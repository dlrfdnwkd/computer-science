# Kotlin

> **한 줄 요약**: Kotlin은 Java와 함께 쓸 수 있으면서 더 짧고, **null을 타입으로 구분하는** 언어다. 안드로이드의 기본 언어이고, 스프링에서도 쓴다.

## 왜 필요한가
Java를 안다면 가장 적은 힘으로 배울 수 있는 다음 언어다. 같은 JVM에서 돌고 Java 라이브러리를 그대로 부른다. 한 프로젝트에서 Java 파일과 섞어 쓸 수 있어 조금씩 옮길 수 있다.

## 핵심 개념

### 1. 기본 문법
```kotlin
fun add(a: Int, b: Int = 10) = a + b          // 기본값, 한 줄 함수

fun main() {
    val name = "사과"                          // 바꿀 수 없다. 먼저 이것을 쓴다
    var count = 1                              // 바꿀 수 있다
    count += 2
    println("$name ${count}개")                // 사과 3개
    println(add(1))                            // 11
    println(add(b = 2, a = 1))                 // 3

    val size = when {                          // 값이 되는 조건문
        count > 5 -> "많음"
        count > 0 -> "적음"
        else -> "없음"
    }
    println(size)                              // 적음

    val prices = listOf(100, 200, 300)
    println(prices.filter { it >= 200 }.sumOf { it * 2 })      // 1000
}
```

### 2. null을 타입으로 나눈다
`String`에는 null을 넣을 수 없다. 없을 수 있으면 `String?`로 적는다. 확인하지 않고 쓰면 **컴파일되지 않는다.**

```kotlin
data class Address(val city: String?)
data class Member(val name: String, val address: Address?)

fun cityOf(m: Member): String = m.address?.city ?: "주소 없음"      // 중간에 null이면 오른쪽 값

fun main() {
    println(cityOf(Member("민수", Address("서울"))))      // 서울
    println(cityOf(Member("지영", Address(null))))        // 주소 없음
    println(cityOf(Member("하늘", null)))                 // 주소 없음
}
```

| 쓰기 | 뜻 |
|---|---|
| `a?.b` | `a`가 null이면 전체가 null |
| `a ?: b` | `a`가 null이면 `b` |
| `a!!` | "절대 null이 아니다". 틀리면 예외. **되도록 쓰지 않는다** |

Java 코드가 돌려준 값은 null인지 알 수 없어 이 보호가 약해진다. 경계에서 `?`로 받아 확인한다.

### 3. 데이터 클래스와 봉인 클래스
```kotlin
data class Order(val id: Long, val status: String)

sealed interface PayResult
data class Paid(val amount: Int) : PayResult
data class Failed(val reason: String) : PayResult

fun message(r: PayResult) = when (r) {        // 빠진 경우가 있으면 컴파일 오류
    is Paid -> "${r.amount}원 결제"            // 여기서는 Paid로 다뤄진다
    is Failed -> "실패: ${r.reason}"
}

fun main() {
    val a = Order(1, "접수")
    val b = a.copy(status = "배송")            // 하나만 바꾼 새 객체
    println(b)                                 // Order(id=1, status=배송)
    println(a == Order(1, "접수"))             // true
    println(message(Paid(5000)))               // 5000원 결제
    println(message(Failed("한도 초과")))       // 실패: 한도 초과
}
```

Kotlin의 `==`는 `equals`를 부른다. `String`이나 `data class`는 내용을 비교하지만, `equals`를 만들지 않은 보통 클래스는 같은 객체일 때만 `true`다. 배열은 `contentEquals`를 쓴다. 같은 객체인지는 `===`로 본다. Java의 `==`는 객체에서 Kotlin의 `===`와 같다.

### 4. 확장 함수
남의 클래스에 메서드를 더한 것처럼 쓴다. 실제로 클래스를 바꾸지는 않는다.

```kotlin
fun String.maskName(): String = if (length < 2) this else first() + "*".repeat(length - 1)

fun main() {
    println("홍길동".maskName())      // 홍**
}
```

### 5. 코루틴
기다리는 동안 스레드를 놓아주는 가벼운 동시 실행이다. 함수에 `suspend`를 붙이고, 코드는 차례로 쓴 것처럼 읽힌다. `kotlinx-coroutines` 라이브러리가 필요하다. (이 예시는 실행하지 못했다. 다른 예시는 실행했다.)

```kotlin
suspend fun orderPage(id: Long): Page = coroutineScope {
    val order = async { orderApi.find(id) }          // 둘을 함께 시작하고
    val coupons = async { couponApi.list(id) }
    Page(order.await(), coupons.await())             // 둘 다 기다린다. 하나가 실패하면 나머지도 취소된다
}
```

### 스프링에서 쓸 때
- 클래스가 기본으로 `final`이라 [프록시](../Backend/스프링%20핵심.md)를 만들 수 없다. `kotlin-spring` 플러그인이 필요한 클래스를 열어 준다.
- JPA 엔티티에는 `data class`를 쓰지 않는다. 자동으로 생기는 `equals`와 `toString`이 지연 로딩을 건드린다. 빈 생성자는 `kotlin-jpa` 플러그인이 만들어 준다.

## 실무에서 자주 하는 실수
- **`!!`로 오류를 없앤다.** 컴파일은 되지만 실행 중에 죽는다.
- **`let`, `apply`, `run`을 겹쳐 쓴다.** `it`과 `this`가 무엇인지 알 수 없다. 한 겹까지만 쓴다.
- **`List` 타입이면 절대 안 바뀐다고 믿는다.** 읽기 전용으로 보일 뿐이다. `MutableList`를 `List`로 받았다면 원본이 바뀔 때 함께 바뀐다. 끊으려면 `toList()`로 복사한다.
- **짧은 것이 좋은 것이라 여긴다.** 한 줄에 다섯 가지를 하면 아무도 못 고친다.

## 스스로 확인할 질문
1. `val list = mutableListOf(1)`에서 `list.add(2)`는 되는가?
2. Java 메서드가 돌려준 `String`을 Kotlin에서 `String`으로 받았다. 안전한가?
3. Java 팀이 Kotlin으로 옮긴다면 어디부터 시작하겠는가?

<details>
<summary>해설 보기</summary>

1. 된다. `val`은 변수가 **다른 것을 가리키지 못한다**는 뜻이지, 안의 내용이 안 바뀐다는 뜻이 아니다.
2. 아니다. 실제로 null이 오면 그 자리에서 예외가 난다. 없을 수 있다면 `String?`로 받는다.
3. 테스트 코드나 새로 만드는 작은 클래스부터 한다. 운영 코드를 한꺼번에 바꾸지 않고, 둘을 함께 두면서 팀이 익숙해지는지 본다.

</details>

## 이어서 읽기
- [Java](Java.md)
- [Java 동시성](Java%20동시성.md)
- [세 언어 비교](세%20언어%20비교.md)

## Reference
확인 날짜: 2026-12-27
- [Kotlin - Releases (확인한 버전 2.5.0)](https://kotlinlang.org/docs/releases.html)
- [Kotlin - Null Safety](https://kotlinlang.org/docs/null-safety.html)
- [Kotlin - Coroutines](https://kotlinlang.org/docs/coroutines-overview.html)
- [Kotlin - All-open 플러그인](https://kotlinlang.org/docs/all-open-plugin.html)
