# Scala

> **한 줄 요약**: Scala는 JVM에서 도는, **객체지향과 함수형을 함께 쓰는** 언어다. 대용량 데이터 처리 도구 Apache Spark가 Scala로 쓰였다. 짧고 강력하지만 배울 것이 많다.

## 왜 필요한가
데이터 엔지니어링에서 Spark를 깊이 다루면 만난다. 그렇지 않더라도 "바꾸지 않는 값", "패턴 매칭", "값으로 다루는 실패" 같은 생각을 배우기 좋다. 이 생각들은 Java, Kotlin에도 많이 옮겨 왔다.

## 핵심 개념
지금은 **Scala 3**이다. 중괄호 대신 들여쓰기로 쓸 수 있다. 오래된 코드와 Spark에는 Scala 2가 많으니 버전을 먼저 확인한다.

### 1. 기본 문법
```scala
def add(a: Int, b: Int = 10): Int = a + b      // 마지막 식이 결과다

@main def run(): Unit =
  val name = "사과"                             // 바꿀 수 없다. 먼저 이것을 쓴다
  var count = 1                                 // 바꿀 수 있다. 되도록 쓰지 않는다
  count += 2
  println(s"$name ${count}개")                  // 사과 3개
  println(add(1))                               // 11

  val size = if count > 5 then "많음" else "적음"      // if도 값이다
  println(size)                                 // 적음
```

### 2. 케이스 클래스와 패턴 매칭
```scala
enum Shape:
  case Circle(r: Double)
  case Rect(w: Double, h: Double)

import Shape.*

def area(s: Shape): Double = s match            // 빠진 경우가 있으면 경고한다
  case Circle(r)            => 3.14 * r * r
  case Rect(w, h) if w == h => w * w
  case Rect(w, h)           => w * h

case class Order(id: Int, status: String)

@main def run(): Unit =
  println(area(Circle(1)))                      // 3.14
  println(area(Rect(2, 3)))                     // 6.0
  val a = Order(1, "접수")
  println(a.copy(status = "배송"))               // Order(1,배송)
  println(a == Order(1, "접수"))                 // true
```

### 3. 컬렉션
바꾸지 않는 것이 기본이다. 더하면 새 목록이 생긴다.

```scala
@main def run(): Unit =
  val orders = List(("민수", 100), ("지영", 300), ("민수", 200))
  val totals = orders.groupMapReduce(_._1)(_._2)(_ + _)
  println(totals("민수"))                        // 300

  val base = List(1, 2)
  val more = base :+ 3
  println(s"$base $more")                       // List(1, 2) List(1, 2, 3)

  val pairs = for
    x <- List(1, 2)
    y <- List("a", "b")
    if x == 2
  yield s"$x$y"
  println(pairs)                                // List(2a, 2b)
```

### 4. 없음과 실패를 값으로
```scala
def parse(s: String): Either[String, Int] =
  s.toIntOption.toRight(s"숫자가 아님: $s")

def check(n: Int, left: Int): Either[String, Int] =
  if n <= left then Right(left - n) else Left(s"$left 개뿐")

def order(input: String): Either[String, Int] =
  for                                           // 하나라도 실패하면 거기서 멈춘다
    n    <- parse(input)
    rest <- check(n, 10)
  yield rest

@main def run(): Unit =
  println(order("3"))                           // Right(7)
  println(order("많이"))                         // Left(숫자가 아님: 많이)
  println(order("30"))                          // Left(10 개뿐)
  println(Map("사과" -> 3).get("배").getOrElse(0))      // 0
```

성공은 `Right`, 실패는 `Left`에 담는다. [Rust](Rust.md)의 `Result`와 `?`에 해당한다.

### 5. given과 using: 알아서 넘겨 주는 값
```scala
trait Show[A]:
  def show(a: A): String

given Show[Int] with
  def show(a: Int): String = s"${a}원"
given Show[Boolean] with
  def show(a: Boolean): String = if a then "예" else "아니오"

def display[A](a: A)(using s: Show[A]): String = s.show(a)

@main def run(): Unit =
  println(display(1000))                        // 1000원
  println(display(true))                        // 예
```

타입에 맞는 `given`을 컴파일러가 찾아 넣는다. 강력하지만 많이 쓰면 "이 값이 어디서 왔지?"가 된다.

### Spark에서
Spark를 쓴다고 꼭 Scala를 배울 필요는 없다. 표 모양(DataFrame)으로 다루면 Python으로 써도 실제 계산은 JVM에서 한다. 직접 만든 Python 함수를 줄마다 부를 때는 오가는 비용이 생긴다.

## 실무에서 자주 하는 실수
- **짧게 쓰는 데 빠진다.** `_`와 기호 메서드가 이어지면 쓴 사람도 못 읽는다. 이름을 붙인다.
- **`Option`에 `.get`을 부른다.** 비었으면 예외다. `getOrElse`나 `match`를 쓴다.
- **`List`의 뒤에 계속 붙인다.** 뒤에 붙일 때마다 전체를 복사한다. 앞에 붙이거나 `Vector`를 쓴다.
- **같은 라이브러리의 2.13용과 3용을 함께 넣는다.** 이름 뒤의 `_2.13`, `_3`이 Scala 버전이다. 하나로 맞춘다.

## 스스로 확인할 질문
1. `val list = List(1)`에서 `list :+ 2`를 한 뒤 `list`는 무엇인가?
2. 데이터 분석을 시작하는 팀이 Spark를 쓴다. Scala와 Python 중 무엇을 권하겠는가?
3. `Either`와 예외는 언제 나눠 쓰는가?

<details>
<summary>해설 보기</summary>

1. 여전히 `List(1)`이다. 새 목록이 만들어질 뿐이다.
2. 대개 Python이다. 배우기 쉽고 분석 도구가 많다. Spark의 안쪽을 넓히거나 JVM 서비스와 한 몸으로 만들 때 Scala를 생각한다.
3. 입력이 틀림, 재고 부족처럼 **예상한 실패**는 `Either`로 돌려주어 부른 쪽이 다루게 한다. 연결이 끊기거나 코드의 버그처럼 그 자리에서 할 일이 없는 것은 예외로 둔다.

</details>

## 이어서 읽기
- [Kotlin](Kotlin.md)
- [Java](Java.md)
- [언어 고르기](언어%20고르기.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Scala 3.9에서 실행)
- [Scala 3 Book](https://docs.scala-lang.org/scala3/book/introduction.html)
- [Apache Spark](https://spark.apache.org/docs/latest/)
