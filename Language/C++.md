# C++

> **한 줄 요약**: C++는 C의 빠르기에 클래스와 표준 라이브러리를 더한 언어다. 요즘 C++의 핵심은 **반납을 사람이 하지 않는 것**이다. 객체가 사라질 때 저절로 정리되게 한다(RAII).

## 왜 필요한가
게임 엔진, 브라우저, 영상 인식, AI 프레임워크의 안쪽은 대부분 C++다. Python으로 AI를 쓰더라도 실제 계산은 C++ 코드가 한다. 오래된 언어라 옛 방식과 새 방식이 섞여 있으므로 **새 방식부터** 배우는 것이 중요하다.

## 핵심 개념

### 1. 기본 문법
아래 예시는 C++23이다. `g++ -std=c++23 -Wall -Wextra main.cpp`로 만든다. `<print>`는 GCC 14부터 있고, Windows에서는 명령 끝에 `-lstdc++exp`를 붙인다. 컴파일러가 없다면 [Compiler Explorer](https://godbolt.org/)에서 돌려 본다.

```cpp
#include <print>
#include <string>
#include <unordered_map>
#include <vector>

int main() {
    std::vector<int> scores{90, 80, 70};              // 크기가 늘어나는 배열
    scores.push_back(60);
    int total = 0;
    for (int s : scores) total += s;
    std::println("{} {}", scores.size(), total);      // 4 300

    std::unordered_map<std::string, int> stock{{"사과", 3}};
    stock["배"] = 5;
    if (auto it = stock.find("감"); it == stock.end()) std::println("감 없음");      // 감 없음
    std::println("{}", stock.at("배"));               // 5
}
```

`auto`는 타입을 컴파일러가 알아내게 한다. `stock["감"]`은 없으면 **0을 만들어 넣으므로**, 있는지 볼 때는 `find`를 쓴다.

### 2. 복사, 참조, 이동
Java와 가장 다른 곳이다. C++의 변수는 객체를 가리키는 것이 아니라 **객체 자체**다. `=`는 통째로 복사한다.

| 넘기는 방법 | 뜻 | 쓰는 때 |
|---|---|---|
| `f(Order o)` | 복사본을 준다 | 작은 값 |
| `f(const Order& o)` | 원본을 보기만 한다 | **큰 객체의 기본** |
| `f(Order& o)` | 원본을 바꾼다 | 바꾸는 것이 목적일 때 |
| `f(std::move(o))` | 내 것을 넘겨준다 | 더는 쓰지 않을 때 |

```cpp
#include <print>
#include <string>
#include <utility>
#include <vector>

void addCopy(std::vector<int> v) { v.push_back(9); }
void addRef(std::vector<int>& v) { v.push_back(9); }

int main() {
    std::vector<int> a{1, 2};
    std::vector<int> b = a;                    // 통째로 복사
    b.push_back(3);
    std::println("{} {}", a.size(), b.size()); // 2 3

    addCopy(a);
    std::println("{}", a.size());              // 2
    addRef(a);
    std::println("{}", a.size());              // 3

    std::vector<int> c = std::move(a);         // 내용물을 옮긴다. 복사하지 않아 빠르다
    std::println("{}", c.size());              // 3
}
```

옮긴 뒤의 `a`는 새 값을 넣기 전까지 쓰지 않는다.

### 3. RAII: 사라질 때 저절로 정리한다
호텔 방의 카드 키와 같다. 뽑고 나가면 불이 꺼진다. 객체가 만들어질 때 자원을 얻고, **범위를 벗어나 사라질 때** 놓는다. 중간에 예외가 나도 지켜진다.

```cpp
#include <memory>
#include <print>
#include <stdexcept>
#include <string>

struct Connection {
    std::string name;
    explicit Connection(std::string n) : name(std::move(n)) { std::println("{} 열기", name); }
    ~Connection() { std::println("{} 닫기", name); }           // 사라질 때 저절로 불린다
    Connection(const Connection&) = delete;                    // 복사하면 두 번 닫으므로 막는다
    Connection& operator=(const Connection&) = delete;
};

int main() {
    try {
        Connection a{"A"};                                     // A 열기
        auto b = std::make_unique<Connection>("B");            // B 열기
        throw std::runtime_error("문제 발생");
    } catch (const std::exception& e) {
        std::println("{}", e.what());
        // B 닫기
        // A 닫기
        // 문제 발생
    }
}
```

만든 순서의 반대로 닫힌다. Java의 `try-with-resources`를 모든 객체에 해 주는 셈이다.

### 4. 스마트 포인터: 주인을 정한다
| 종류 | 뜻 | 쓰는 때 |
|---|---|---|
| 그냥 값 | 변수가 곧 주인 | **먼저 이것부터** |
| `std::unique_ptr` | 주인이 하나 | 실행 중에 만들어야 할 때 |
| `std::shared_ptr` | 주인이 여럿. 마지막이 떠나면 정리 | 정말 함께 가져야 할 때 |
| `T*`, `T&` | 주인이 아니다. 잠깐 빌려 본다 | 함수에 보여 줄 때 |

**`new`와 `delete`를 직접 쓰지 않는다.** 두 객체가 `shared_ptr`로 서로를 가지면 영영 정리되지 않으므로 한쪽은 `std::weak_ptr`로 둔다.

### 5. 클래스와 다형성
```cpp
#include <memory>
#include <print>
#include <vector>

struct Shape {
    virtual ~Shape() = default;                    // 부모로 지울 때 자식도 제대로 정리하려면 꼭 필요하다
    virtual double area() const = 0;
};
struct Square : Shape {
    double side;
    explicit Square(double s) : side(s) {}
    double area() const override { return side * side; }
};
struct Circle : Shape {
    double r;
    explicit Circle(double v) : r(v) {}
    double area() const override { return 3.14 * r * r; }
};

int main() {
    std::vector<std::unique_ptr<Shape>> shapes;
    shapes.push_back(std::make_unique<Square>(2));
    shapes.push_back(std::make_unique<Circle>(1));
    for (const auto& s : shapes) std::println("{:.2f}", s->area());
    // 4.00
    // 3.14
}
```

Java와 달리 `virtual`을 붙여야 자식의 메서드가 불린다. `override`를 적으면 이름을 잘못 썼을 때 컴파일러가 알려 준다.

### 6. 템플릿
타입만 다른 같은 코드를 한 번만 쓴다. Java의 제네릭과 비슷해 보이지만, C++는 쓰는 **타입마다 코드를 따로 만든다.** 그래서 빠르고, 대신 컴파일이 느리다.

```cpp
#include <concepts>
#include <print>

template <std::totally_ordered T>              // 크기를 비교할 수 있는 타입만
T larger(T a, T b) { return a < b ? b : a; }

int main() {
    std::println("{} {}", larger(3, 5), larger(2.5, 1.5));      // 5 2.5
}
```

## 실무에서 자주 하는 실수
- **`vector`에 넣으면서 그 안의 주소를 쥐고 있는다.** 자리가 모자라면 통째로 이사하므로 옛 주소는 쓸 수 없다.
- **큰 객체를 값으로 넘긴다.** 모르는 사이 매번 복사한다.
- **부모 클래스에 `virtual` 소멸자를 빠뜨린다.**
- **`v[i]`가 범위를 확인해 준다고 믿는다.** 확인하지 않는다. 확인이 필요하면 `v.at(i)`를 쓴다.
- **모든 기능을 다 쓰려 한다.** 팀에서 쓸 범위를 정한다. C++ Core Guidelines가 좋은 출발점이다.

## 스스로 확인할 질문
1. `unique_ptr`를 `=`로 복사하면 왜 컴파일되지 않는가?
2. 함수 안에서 만든 `vector`의 참조를 돌려주면 무엇이 문제인가?
3. C++의 소멸자와 Java의 가비지 컬렉션은 무엇이 다른가?

<details>
<summary>해설 보기</summary>

1. 주인이 둘이 되면 두 번 정리하게 된다. 그래서 막아 두었다. 넘겨주려면 `std::move`를 쓴다.
2. 함수가 끝나면 `vector`가 사라져 없는 것을 가리킨다. 값으로 돌려주면 된다. 대부분 복사 없이 처리된다.
3. 소멸자는 **언제 불리는지 정해져 있다.** 그래서 메모리뿐 아니라 파일, 잠금, 연결도 맡길 수 있다. 가비지 컬렉션은 메모리만, 언제일지 모르게 치운다.

</details>

## 이어서 읽기
- [C](C.md)
- [Rust](Rust.md)
- [객체지향](../Design/객체지향.md)
- [JVM과 가비지 컬렉션](JVM과%20가비지%20컬렉션.md)

## Reference
확인 날짜: 2026-12-27
- [C++ Core Guidelines](https://isocpp.github.io/CppCoreGuidelines/CppCoreGuidelines)
- [GCC 14 - Changes](https://gcc.gnu.org/gcc-14/changes.html)
- [cppreference - C++](https://en.cppreference.com/cpp)
