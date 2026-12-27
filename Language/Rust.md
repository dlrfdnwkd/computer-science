# Rust

> **한 줄 요약**: Rust는 C++만큼 빠르면서 **메모리 실수를 컴파일할 때 막는** 언어다. 비결은 "값의 주인은 하나"라는 소유권 규칙이다. 배우기는 어렵지만, 컴파일되면 많은 버그가 이미 없다.

## 왜 필요한가
C와 C++의 큰 보안 사고는 많은 수가 메모리 실수에서 나왔다. 가비지 컬렉션은 그것을 막아 주지만 메모리를 더 쓰고 가끔 멈춘다. Rust는 **둘 다 없이** 안전하게 만드는 길을 택했다. 리눅스 커널, 브라우저, 빠른 개발 도구에서 쓰임이 늘고 있고, JavaScript나 Python의 느린 부분을 바꾸는 데도 쓴다.

## 핵심 개념
`cargo new app`으로 프로젝트를 만들고 `cargo run`으로 돌린다. `cargo clippy`는 더 나은 쓰기를 알려 준다.

### 1. 기본 문법
```rust
fn add(a: i32, b: i32) -> i32 {
    a + b // 세미콜론이 없는 마지막 줄이 돌려주는 값
}

fn main() {
    let count = 3; // 기본은 바꿀 수 없다
    let mut total = 0; // 바꾸려면 mut
    for i in 1..=count {
        total += i;
    }
    println!("{total} {}", add(2, 3)); // 6 5

    let grade = if total > 5 { "높음" } else { "낮음" };
    println!("{grade}"); // 높음

    let prices = vec![100, 200, 300];
    let big: Vec<i32> = prices.iter().filter(|p| **p >= 200).map(|p| p * 2).collect();
    println!("{big:?}"); // [400, 600]
}
```

### 2. 소유권: 주인은 하나
책 한 권을 친구에게 **주면** 내게는 없다. 값도 그렇다. 주인이 사라지면 값도 정리된다. 그래서 두 번 정리하거나, 정리한 것을 쓰는 일이 생기지 않는다.

```rust
fn read(text: &str) -> usize {
    text.chars().count() // 빌려서 보기만 한다
}

fn append(text: &mut String) {
    text.push('!'); // 빌려서 고친다
}

fn take(text: String) -> usize {
    text.len() // 받아서 주인이 된다. 함수가 끝나면 정리된다
}

fn main() {
    let mut s = String::from("안녕");
    println!("{}", read(&s)); // 2
    append(&mut s);
    println!("{s}"); // 안녕!
    println!("{}", take(s)); // 7
    // println!("{s}");      // 컴파일 오류: 이미 넘겨줬다
}
```

`take`의 결과가 7인 것은 `len`이 글자 수가 아니라 **바이트 수**이기 때문이다(한글 한 글자는 UTF-8로 3바이트).

### 3. 빌리기 규칙
| | 여럿이 함께 | 바꾸기 |
|---|---|---|
| `&T` 보기만 | 된다 | 안 된다 |
| `&mut T` 고치기 | **하나만** | 된다 |

둘을 동시에 할 수 없다. 누가 읽는 동안에는 아무도 고치지 못한다. 이 규칙이 "반복하면서 지우기"와 "여러 스레드가 함께 고치기" 같은 버그를 컴파일할 때 막는다.

### 4. 없음과 실패를 타입으로
`null`도 예외도 없다. 없을 수 있으면 `Option`, 실패할 수 있으면 `Result`를 돌려준다. **확인하지 않으면 값을 꺼낼 수 없다.**

```rust
#[derive(Debug, PartialEq)]
enum OrderError {
    NotNumber(String),
    TooMany { asked: u32, left: u32 },
}

fn order(input: &str, left: u32) -> Result<u32, OrderError> {
    let asked: u32 = input.parse().map_err(|_| OrderError::NotNumber(input.to_string()))?; // 실패면 바로 돌아간다
    if asked > left {
        return Err(OrderError::TooMany { asked, left });
    }
    Ok(left - asked)
}

fn main() {
    println!("{:?}", order("3", 10)); // Ok(7)
    for input in ["많이", "30"] {
        match order(input, 10) {
            Ok(left) => println!("남은 수 {left}"),
            Err(OrderError::NotNumber(text)) => println!("숫자가 아님: {text}"), // 숫자가 아님: 많이
            Err(OrderError::TooMany { asked, left }) => println!("{asked}개는 안 됨, {left}개 남음"), // 30개는 안 됨, 10개 남음
        }
    }
    let first = Vec::<i32>::new().first().copied();
    println!("{:?} {}", first, first.unwrap_or(0)); // None 0
}
```

`match`는 **모든 경우를 다뤄야** 컴파일된다. 오류 종류를 하나 더하면 고칠 곳을 컴파일러가 모두 짚어 준다.

### 5. 트레이트: 할 수 있는 일의 약속
```rust
trait Price {
    fn price(&self) -> u32;
    fn label(&self) -> String {
        format!("{}원", self.price()) // 기본 동작
    }
}

struct Book;
struct Pen {
    count: u32,
}

impl Price for Book {
    fn price(&self) -> u32 { 12000 }
}
impl Price for Pen {
    fn price(&self) -> u32 { self.count * 500 }
}

fn main() {
    let items: Vec<Box<dyn Price>> = vec![Box::new(Book), Box::new(Pen { count: 3 })];
    for item in &items {
        println!("{}", item.label());
        // 12000원
        // 1500원
    }
}
```

### 6. 겁 없이 동시에
여러 스레드가 함께 고치는 값은 안전한 도구로 감싸야 컴파일된다. 가장 흔한 것이 `Arc`(여럿이 나눠 가짐)와 `Mutex`(한 번에 하나)다. 잠그는 것을 **잊을 수 없다.**

```rust
use std::sync::{Arc, Mutex};
use std::thread;

fn main() {
    let count = Arc::new(Mutex::new(0));
    let workers: Vec<_> = (0..4)
        .map(|_| {
            let count = Arc::clone(&count);
            thread::spawn(move || {
                for _ in 0..1000 {
                    *count.lock().unwrap() += 1;
                }
            })
        })
        .collect();
    for w in workers {
        w.join().unwrap();
    }
    println!("{}", count.lock().unwrap()); // 4000
}
```

막아 주는 것은 **데이터 경쟁**이다. 서로를 기다리는 [교착상태](../OS/동기화와%20교착상태.md)나 업무 규칙의 실수는 여전히 사람이 막는다.

### 언제 고를까
| 잘 맞는다 | 다른 것이 낫다 |
|---|---|
| 메모리와 속도가 정말 중요한 부분 | 빨리 만들어 확인해야 하는 새 서비스 |
| 안전해야 하는 바닥 프로그램 | 대부분 DB를 기다리는 보통의 API |
| 다른 언어의 느린 한 부분 | 팀에 아는 사람이 없고 일정이 급할 때 |

## 실무에서 자주 하는 실수
- **막힐 때마다 `.clone()`을 붙인다.** 배울 때는 괜찮다. 나중에 정말 복사가 필요한지 다시 본다.
- **`.unwrap()`을 운영 코드에 남긴다.** 실패하면 그 자리에서 멈춘다. `?`나 `match`로 바꾼다.
- **`unsafe`로 규칙을 피한다.** 컴파일러의 보호가 사라진다. 꼭 필요하면 작게 감싸고 이유를 적는다.
- **처음부터 서로를 가리키는 구조를 만든다.** 소유권과 잘 맞지 않는다. 목록에 넣고 번호로 가리키는 편이 쉽다.

## 스스로 확인할 질문
1. `let b = a;` 뒤에 `a`를 쓸 수 있는 경우와 없는 경우는?
2. 목록을 돌면서 그 목록에 더하는 코드가 왜 컴파일되지 않는가?
3. 컴파일되면 버그가 없는 것인가?

<details>
<summary>해설 보기</summary>

1. `i32`처럼 작고 단순한 값(`Copy`)은 복사되어 계속 쓸 수 있다. `String`이나 `Vec`은 주인이 `b`로 넘어가 쓸 수 없다.
2. 도는 동안 목록을 보기만으로 빌렸는데, 더하려면 고치기로 빌려야 한다. 둘은 함께할 수 없다. 더할 것을 따로 모은 뒤 끝나고 넣는다.
3. 아니다. 메모리 실수와 데이터 경쟁은 대부분 막지만, 할인율을 잘못 적은 것은 모른다. 테스트가 필요하다.

</details>

## 이어서 읽기
- [C++](C++.md)
- [Go](Go.md)
- [동기화와 교착상태](../OS/동기화와%20교착상태.md)
- [문자와 숫자와 시간](문자와%20숫자와%20시간.md)

## Reference
확인 날짜: 2026-12-27
- [The Rust Programming Language - Ownership](https://doc.rust-lang.org/book/ch04-01-what-is-ownership.html)
- [Rust Blog - Releases (확인한 버전 1.101)](https://blog.rust-lang.org/releases/)
- [Rust by Example](https://doc.rust-lang.org/rust-by-example/)
