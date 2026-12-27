# Go

> **한 줄 요약**: Go는 **서버를 단순하게 만들려고** 나온 언어다. 문법이 적어 금방 배우고, 가벼운 동시 실행(고루틴)이 언어에 들어 있고, 실행 파일 하나로 배포한다. 오류는 예외가 아니라 값으로 돌려준다.

## 왜 필요한가
Docker와 쿠버네티스, Terraform이 Go로 쓰였다. 클라우드 도구를 다루거나 가볍고 빠른 API 서버를 만들 때 자주 만난다. 다른 사람의 코드가 내 코드와 비슷하게 생겨 읽기 쉽다는 것도 큰 장점이다.

## 핵심 개념
`go run main.go`로 바로 돌리고, `go build`로 실행 파일을 만든다. `go fmt`가 모양을 맞춰 주므로 줄 맞춤으로 다투지 않는다.

### 1. 기본 문법
```go
package main

import "fmt"

func main() {
	name := "사과"                    // := 는 만들면서 넣기. 타입은 알아서 정한다
	var count int                     // 값을 주지 않으면 0
	fmt.Println(name, count)          // 사과 0

	prices := []int{100, 200}         // 슬라이스: 늘어나는 배열
	prices = append(prices, 300)
	for i, p := range prices {
		if i == 0 {
			continue
		}
		fmt.Println(i, p)
		// 1 200
		// 2 300
	}

	stock := map[string]int{"사과": 3}
	n, ok := stock["감"]              // ok로 있는지 확인한다
	fmt.Println(n, ok)                // 0 false

	switch {
	case count > 0:
		fmt.Println("있음")
	default:
		fmt.Println("없음")           // 없음
	}
}
```

반복문은 `for` 하나뿐이다. 쓰지 않는 변수나 import가 있으면 **컴파일되지 않는다.**

### 2. 구조체와 메서드
클래스와 상속이 없다. 데이터(구조체)에 메서드를 붙인다.

```go
package main

import "fmt"

type Account struct {
	Owner   string // 대문자로 시작하면 다른 패키지에서도 보인다
	balance int    // 소문자는 이 패키지 안에서만
}

func (a *Account) Deposit(amount int) { a.balance += amount } // 원본을 바꾸려면 *
func (a Account) Broken(amount int)   { a.balance += amount } // 복사본만 바뀐다

func main() {
	acc := Account{Owner: "민수"}
	acc.Broken(100)
	fmt.Println(acc.balance) // 0
	acc.Deposit(100)
	fmt.Println(acc.balance) // 100
}
```

### 3. 인터페이스: 선언하지 않아도 맞으면 된다
`implements`를 적지 않는다. **메서드만 갖추면** 그 인터페이스로 쓸 수 있다. 쓰는 쪽에서 필요한 만큼만 작게 정의한다.

```go
package main

import "fmt"

type Sender interface{ Send(to string) string }

type Email struct{}

func (Email) Send(to string) string { return "메일 → " + to }

type Fake struct{}

func (Fake) Send(to string) string { return "가짜 → " + to }

func Welcome(s Sender, to string) string { return s.Send(to) }

func main() {
	fmt.Println(Welcome(Email{}, "민수")) // 메일 → 민수
	fmt.Println(Welcome(Fake{}, "민수"))  // 가짜 → 민수
}
```

### 4. 오류는 값이다
실패할 수 있는 함수는 결과와 오류를 함께 돌려준다. 부른 쪽이 **그 자리에서** 어떻게 할지 정한다.

```go
package main

import (
	"errors"
	"fmt"
)

var ErrNotFound = errors.New("없는 상품")

func price(id int) (int, error) {
	if id != 1 {
		return 0, fmt.Errorf("상품 %d 조회: %w", id, ErrNotFound) // %w로 원인을 감싼다
	}
	return 1000, nil
}

func main() {
	if p, err := price(1); err == nil {
		fmt.Println(p) // 1000
	}
	_, err := price(9)
	fmt.Println(err)                          // 상품 9 조회: 없는 상품
	fmt.Println(errors.Is(err, ErrNotFound))  // true
}
```

`if err != nil`이 자주 나와 길어 보이지만, 어디서 실패할 수 있는지 숨지 않는다. `panic`은 고칠 수 없는 버그에만 쓴다.

### 5. 고루틴과 채널
함수 앞에 `go`를 붙이면 동시에 실행된다. 운영체제 스레드보다 훨씬 가벼워 수만 개도 띄운다. 결과는 **채널**이라는 통로로 주고받는다.

```go
package main

import (
	"context"
	"fmt"
	"sync"
	"time"
)

func fetch(ctx context.Context, id int) string {
	select {
	case <-time.After(time.Duration(id) * 200 * time.Millisecond): // 느린 일을 흉내 낸다
		return fmt.Sprintf("%d번 완료", id)
	case <-ctx.Done(): // 시간이 다 되면 그만둔다
		return fmt.Sprintf("%d번 포기", id)
	}
}

func main() {
	ctx, cancel := context.WithTimeout(context.Background(), 500*time.Millisecond)
	defer cancel() // 함수가 끝날 때 실행된다

	results := make([]string, 3)
	var wg sync.WaitGroup
	for i := range 3 {
		wg.Go(func() { results[i] = fetch(ctx, i+1) }) // 각자 자기 칸에만 쓴다
	}
	wg.Wait()
	fmt.Println(results) // [1번 완료 2번 완료 3번 포기]
}
```

`context`는 "그만하라"는 신호와 시간 제한을 함께 넘기는 도구다. 서버 코드에서는 첫 번째 매개변수로 늘 넘긴다. `wg.Go`는 Go 1.25부터 있다.

### Java와 비교
| | Go | Java |
|---|---|---|
| 배포 | 실행 파일 하나 | JVM + jar (네이티브 이미지도 가능) |
| 오류 | 값으로 돌려준다 | 예외 |
| 인터페이스 | 갖추면 맞는 것 | `implements`로 선언 |
| 동시성 | 고루틴 | 스레드, [가상 스레드](Java%20동시성.md) |
| 생태계 | 표준 라이브러리로 많이 해결 | 스프링 등 큰 프레임워크 |

## 실무에서 자주 하는 실수
- **고루틴을 띄우고 잊는다.** 끝날 조건이 없으면 계속 쌓인다. `context`로 멈출 수 있게 한다.
- **여러 고루틴이 같은 map에 쓴다.** 프로그램이 죽는다. `sync.Mutex`로 막고 `go test -race`로 찾는다.
- **`err`를 `_`로 버린다.** 실패가 사라진다.
- **슬라이스를 자르면 복사된다고 믿는다.** `a[:2]`는 같은 배열을 함께 본다. 복사하려면 `slices.Clone`을 쓴다.
- **Java처럼 인터페이스와 계층을 미리 만든다.** 구현이 하나면 구조체를 그냥 쓴다.

## 스스로 확인할 질문
1. `Broken`은 왜 잔액을 바꾸지 못했는가?
2. 채널에 보내는 고루틴이 있는데 아무도 받지 않으면 어떻게 되는가?
3. `errors.Is` 대신 `err == ErrNotFound`로 비교하면 위 예에서 어떻게 되는가?

<details>
<summary>해설 보기</summary>

1. 받는 쪽이 `a Account`라서 복사본이다. 원본을 바꾸려면 `*Account`로 받는다.
2. 버퍼가 없거나 꽉 찼다면 받을 사람이 올 때까지 멈춰 있다. 아무도 오지 않으면 영영 남아 메모리가 샌다. `select`와 `ctx.Done()`으로 빠져나갈 길을 만든다.
3. `false`다. `%w`로 감싸 다른 오류가 되었기 때문이다. `errors.Is`는 감싼 안쪽까지 살펴본다.

</details>

## 이어서 읽기
- [Rust](Rust.md)
- [Java 동시성](Java%20동시성.md)
- [컨테이너와 배포](../Backend/컨테이너와%20배포.md)
- [예외 처리](../Design/예외%20처리.md)

## Reference
확인 날짜: 2026-12-27
- [Go - Release History (확인한 버전 1.27)](https://go.dev/doc/devel/release)
- [Go 1.25 Release Notes (`WaitGroup.Go`)](https://go.dev/doc/go1.25)
- [Effective Go](https://go.dev/doc/effective_go)
- [Go Blog - Error handling and Go](https://go.dev/blog/error-handling-and-go)
