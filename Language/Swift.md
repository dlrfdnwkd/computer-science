# Swift

> **한 줄 요약**: Swift는 Apple이 만든, iPhone과 Mac 앱의 기본 언어다. **값을 복사하는 struct**를 중심에 두고, 없음(nil)과 동시성 실수를 컴파일할 때 잡으려 한다.

## 왜 필요한가
iOS 앱을 만들거나, 앱 개발자와 함께 일하는 백엔드 개발자라면 읽을 줄 아는 것이 도움이 된다. 옵셔널이나 액터처럼 요즘 언어의 생각이 잘 담겨 있어 배울 거리도 많다. 리눅스에서도 돌아간다.

## 핵심 개념

### 1. 기본 문법
```swift
let name = "사과"                 // 바꿀 수 없다
var count = 1                     // 바꿀 수 있다
count += 2
print("\(name) \(count)개")       // 사과 3개

func price(of item: String, count: Int = 1) -> Int { 1000 * count }
print(price(of: "사과", count: 2))      // 2000

let prices = [100, 200, 300]
print(prices.filter { $0 >= 200 }.reduce(0, +))      // 500

switch count {
case 0: print("없음")
case 1...5: print("적음")         // 적음
default: print("많음")
}
```

부를 때 `of:`처럼 이름표를 적는다. 문장처럼 읽히라는 뜻이다. `switch`는 모든 경우를 다뤄야 하고 `break`가 필요 없다.

### 2. 옵셔널: 없을 수도 있음
```swift
let stock = ["사과": 3]

func left(_ item: String) -> String {
    guard let n = stock[item] else { return "없는 상품" }      // 없으면 여기서 나간다
    return "\(n)개"                                            // 아래에서는 확실히 있다
}
print(left("사과"))                // 3개
print(left("배"))                  // 없는 상품
print(stock["배"] ?? 0)            // 0
```

`stock["배"]!`처럼 `!`를 붙이면 없을 때 **앱이 죽는다.** 되도록 쓰지 않는다.

### 3. struct와 class
```swift
struct Point { var x: Int }
final class Box { var x: Int; init(x: Int) { self.x = x } }

let p1 = Point(x: 1); var p2 = p1; p2.x = 9
let b1 = Box(x: 1); let b2 = b1; b2.x = 9
print(p1.x, b1.x)                 // 1 9
```

`struct`는 복사되고 `class`는 함께 가리킨다. **먼저 struct**를 쓰고, 여럿이 같은 하나를 봐야 할 때만 class를 쓴다. 배열과 문자열도 struct다. 통째로 복사하면 느릴 것 같지만, 배열과 문자열은 실제 복사를 바꿀 때까지 미룬다.

### 4. enum에 값 담기와 오류
```swift
enum Payment {
    case card(last4: String)
    case point(Int)
}
enum OrderError: Error { case soldOut, tooMany(max: Int) }

func label(_ p: Payment) -> String {
    switch p {
    case .card(let last4): return "카드 \(last4)"
    case .point(let n): return "포인트 \(n)"
    }
}
func order(_ n: Int) throws -> Int {
    if n > 10 { throw OrderError.tooMany(max: 10) }
    return n * 1000
}

print(label(.card(last4: "1234")))      // 카드 1234
do {
    print(try order(3))                 // 3000
    print(try order(99))
} catch OrderError.tooMany(let max) {
    print("최대 \(max)개")               // 최대 10개
} catch {
    print("다른 오류")
}
```

던질 수 있는 함수에는 부르는 쪽에도 `try`가 보인다. 어디서 실패할 수 있는지 숨지 않는다.

### 5. 프로토콜과 확장
```swift
protocol Priced { var price: Int { get } }
extension Priced {
    var label: String { "\(price)원" }        // 기본 동작
}
struct Book: Priced { let price = 12000 }
print(Book().label)                            // 12000원

extension Int {
    var isEvenNumber: Bool { self % 2 == 0 }   // 있던 타입에 더하기
}
print(4.isEvenNumber)                          // true
```

### 6. 메모리: 세어서 정리한다(ARC)
가비지 컬렉션이 없다. 가리키는 수를 세다가 **0이 되면 바로** 정리한다. 둘이 서로를 가리키면 0이 되지 않아 샌다. 한쪽을 `weak`로 둔다.

```swift
final class Parent {
    var child: Child?
    deinit { print("부모 정리") }
}
final class Child {
    weak var parent: Parent?              // weak를 빼면 아무것도 정리되지 않는다
    deinit { print("자식 정리") }
}
do {
    let p = Parent(), c = Child()
    p.child = c
    c.parent = p
}
print("끝")
// 부모 정리
// 자식 정리
// 끝
```

화면(ViewController)이 클로저를 갖고, 클로저가 다시 `self`를 잡는 것이 흔한 누수다. `[weak self]`로 끊는다.

### 7. 동시성: async와 actor
`actor`는 한 번에 한 명만 들어가는 방이다. 밖에서는 `await`로만 다가갈 수 있어 동시에 고치다 깨지지 않는다.

```swift
actor Counter {
    private var n = 0
    func add() { n += 1 }
    func value() -> Int { n }
}

let counter = Counter()
await withTaskGroup(of: Void.self) { group in
    for _ in 0..<1000 { group.addTask { await counter.add() } }
}
print(await counter.value())              // 1000
```

## 실무에서 자주 하는 실수
- **`!`로 급하게 연다.** 서버가 값을 하나 빠뜨리면 앱이 죽는다. `guard let`을 쓴다.
- **`self`가 갖고 있는 클로저에서 `self`를 그냥 잡는다.** 화면을 닫아도 메모리에 남는다.
- **화면을 다른 스레드에서 고친다.** 화면은 `@MainActor`에서만 고친다.
- **actor 안에서 `await` 앞뒤의 값이 같다고 믿는다.** 기다리는 동안 다른 일이 끼어들 수 있다. 다시 확인한다.

## 스스로 확인할 질문
1. 함수에 배열을 넘기고 함수 안에서 고치면 원래 배열도 바뀌는가?
2. `weak`를 빼면 위의 예에서 무엇이 출력되는가?
3. `guard let`과 `if let`은 언제 나눠 쓰는가?

<details>
<summary>해설 보기</summary>

1. 바뀌지 않는다. 배열은 struct라 복사된다. 원본을 바꾸려면 `inout`으로 받고 `&`를 붙여 넘긴다.
2. "끝"만 나온다. 서로를 가리켜 수가 0이 되지 않으므로 둘 다 정리되지 않는다.
3. 없으면 더 할 일이 없을 때 `guard let`으로 일찍 나간다. 있을 때만 잠깐 할 일이 있으면 `if let`을 쓴다.

</details>

## 이어서 읽기
- [Kotlin](Kotlin.md)
- [Dart](Dart.md)
- [Rust](Rust.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Swift 6.4에서 실행)
- [The Swift Programming Language](https://docs.swift.org/swift-book/)
- [Swift.org](https://www.swift.org/)
