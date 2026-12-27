# C#

> **한 줄 요약**: C#은 Microsoft가 만든, Java와 닮았지만 더 빨리 바뀌는 언어다. Windows 프로그램에서 시작해 지금은 리눅스 서버(.NET)와 Unity 게임까지 쓴다.

## 왜 필요한가
Unity로 게임을 만들거나, 회사의 업무 시스템이 .NET이라면 꼭 만난다. Java를 안다면 며칠이면 읽을 수 있다. 다른 언어들이 따라 한 `async`/`await`를 널리 알린 언어이기도 하다.

## 핵심 개념
.NET SDK를 설치하고 `dotnet new console`로 만들어 `dotnet run`으로 돌린다. 예전의 Windows 전용은 ".NET Framework", 지금의 여러 운영체제용은 그냥 ".NET"이다. **새로 배운다면 .NET**이고, 지원 중인 버전(확인일 기준 10 LTS나 11)을 고른다. Unity(6.3 기준)는 C# 9까지라서 아래 예시의 일부(클래스 이름 옆 생성자 등)가 안 될 수 있다.

### 1. 기본 문법
```csharp
using System;
using System.Collections.Generic;

var name = "사과";                       // 타입은 컴파일러가 알아낸다
int count = 3;
Console.WriteLine($"{name} {count}개");  // 사과 3개

var stock = new Dictionary<string, int> { ["사과"] = 3 };
if (!stock.TryGetValue("배", out var pears)) Console.WriteLine($"배 없음 {pears}");      // 배 없음 0

string size = count switch               // 값이 되는 switch
{
    > 5 => "많음",
    > 0 => "적음",
    _ => "없음"
};
Console.WriteLine(size);                 // 적음

string? memo = null;                     // ?가 있어야 null을 넣을 수 있다
Console.WriteLine(memo?.Length ?? -1);   // -1
```

`stock["배"]`처럼 없는 것을 바로 읽으면 예외가 난다. `string?`의 null 검사는 **경고**라서, 무시하면 실행 중에 터진다. 경고를 오류로 바꾸는 설정을 켠다.

### 2. 클래스, 속성, record
```csharp
using System;

var a = new Point(1, 2);
var b = a with { Y = 5 };                          // 하나만 바꾼 새 값
Console.WriteLine(b);                              // Point { X = 1, Y = 5 }
Console.WriteLine(a == new Point(1, 2));           // True

var acc = new Account("민수");
acc.Deposit(100);
Console.WriteLine($"{acc.Owner} {acc.Balance}");   // 민수 100

record Point(int X, int Y);                        // 값을 담는 타입. 내용으로 비교한다

class Account(string owner)                        // 클래스 이름 옆에 생성자
{
    public string Owner { get; } = owner;          // 속성: 필드처럼 쓰는 메서드
    public int Balance { get; private set; }       // 밖에서는 읽기만

    public void Deposit(int amount)
    {
        if (amount <= 0) throw new ArgumentException("0보다 커야 합니다");
        Balance += amount;
    }
}
```

Java의 `getX()`, `setX()` 대신 **속성**을 쓴다.

### 3. struct: 값으로 다니는 타입
`class`는 가리키고, `struct`는 **통째로 복사**된다. Java에는 없던 구분이라 자주 헷갈린다.

```csharp
using System;

var c1 = new CBox { N = 1 }; var c2 = c1; c2.N = 9;
var s1 = new SBox { N = 1 }; var s2 = s1; s2.N = 9;
Console.WriteLine($"{c1.N} {s1.N}");      // 9 1

class CBox { public int N; }
struct SBox { public int N; }
```

작고 바뀌지 않는 값(좌표, 금액)에만 `struct`를 쓴다.

### 4. LINQ: 목록 다루기
```csharp
using System;
using System.Collections.Generic;
using System.Linq;

var orders = new List<(string Name, int Price)> { ("민수", 100), ("지영", 300), ("민수", 200) };

var totals = orders.GroupBy(o => o.Name)
                   .Select(g => $"{g.Key}={g.Sum(o => o.Price)}");
Console.WriteLine(string.Join(", ", totals));      // 민수=300, 지영=300

var big = orders.Where(o => o.Price >= 200);       // 아직 실행되지 않았다
orders.Add(("하늘", 500));
Console.WriteLine(big.Count());                    // 3
```

마지막 줄이 2가 아니라 3인 까닭은 **꺼낼 때 계산**하기 때문이다. 지금 결과를 굳히려면 `ToList()`를 붙인다. DB와 이어진 LINQ(Entity Framework)라면 꺼낼 때마다 쿼리가 나간다.

### 5. async와 await
```csharp
using System;
using System.Threading.Tasks;

async Task<string> Load(string name, int ms)
{
    await Task.Delay(ms);                 // 기다리는 동안 스레드를 놓아준다
    return name;
}

var a = Load("주문", 100);                // 둘을 함께 시작한다
var b = Load("쿠폰", 100);
var done = await Task.WhenAll(a, b);
Console.WriteLine(string.Join("+", done));      // 주문+쿠폰
```

끝까지 `await`로 잇는다. `.Result`나 `.Wait()`로 막으면 화면 프로그램에서는 영영 멈출 수 있고, 서버에서는 스레드가 모자라진다.

### 6. 자원 정리
`using var file = File.OpenRead("a.txt");`라고 적으면 범위를 벗어날 때 닫힌다. Java의 `try-with-resources`다.

### Java와 비교
| | C# | Java |
|---|---|---|
| 값 타입을 직접 만들기 | `struct` | 클래스만(`record`도 참조) |
| 제네릭 | 실행 중에도 타입을 안다 | 실행 중에는 지워진다 |
| 예외 | 모두 unchecked | checked 예외가 있다 |
| 서버 프레임워크 | ASP.NET Core | 스프링 |

## 실무에서 자주 하는 실수
- **`async void`를 쓴다.** 예외를 잡을 수 없다. 이벤트 처리기 말고는 `async Task`를 쓴다.
- **`HttpClient`를 요청마다 만들고 버린다.** 포트가 바닥날 수 있다. `IHttpClientFactory`로 돌려 쓴다.
- **금액을 `double`로 계산한다.** `decimal`을 쓴다(`0.1m`).
- **LINQ 결과를 여러 번 돈다.** 돌 때마다 다시 계산한다.

## 스스로 확인할 질문
1. `var b = a;` 뒤에 `b`를 바꾸면 `a`도 바뀌는가?
2. `big.Count()`를 2로 만들려면 어떻게 하는가?
3. Unity에서 매 프레임 LINQ를 쓰면 왜 끊길 수 있는가?

<details>
<summary>해설 보기</summary>

1. `class`면 같은 것을 가리켜 함께 바뀌고, `struct`면 복사본이라 그대로다.
2. `orders.Where(...).ToList()`로 그때의 결과를 굳힌다.
3. 돌 때마다 작은 객체가 생기고 버려져, 쌓이면 가비지 컬렉션이 돌며 잠깐 멈춘다. 자주 도는 곳은 `for`로 쓴다.

</details>

## 이어서 읽기
- [Java](Java.md)
- [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)
- [언어 고르기](언어%20고르기.md)

## Reference
확인 날짜: 2026-12-27 (예시는 .NET 9에서 실행. .NET 9는 2026-11-10에 지원이 끝났다)
- [.NET 지원 정책](https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core)
- [Unity - C# compiler](https://docs.unity3d.com/6000.3/Documentation/Manual/csharp-compiler.html)
- [C# 문서](https://learn.microsoft.com/en-us/dotnet/csharp/)
- [C# 14의 새 기능](https://learn.microsoft.com/en-us/dotnet/csharp/whats-new/csharp-14)
