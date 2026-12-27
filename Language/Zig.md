# Zig

> **한 줄 요약**: Zig는 [C](C.md)의 자리를 노리는 작은 언어다. **숨은 것이 없다**가 원칙이라, 메모리를 어디서 얻고 언제 돌려주는지, 어디서 실패할 수 있는지가 코드에 모두 보인다. 아직 1.0 전이라 버전마다 문법이 바뀐다.

## 어디에 쓰는가
작고 빠른 도구, 운영체제에 가까운 프로그램, C 라이브러리를 이어 쓰는 일에 쓴다. 금융 거래용 DB인 TigerBeetle이 Zig로 만들어졌다. C와 C++ 코드를 다른 기계용으로 컴파일하는 도구로만 쓰는 곳도 있다.

지금 업무용으로 고르기보다는 **메모리와 컴파일을 이해하려고** 배우기에 좋다.

## 핵심 문법

### 1. 값, 조건, 반복
```zig
const std = @import("std");

pub fn main() void {
    const name = "apple";                      // 바뀌지 않는다
    var sum: u32 = 0;
    for ([_]u32{ 1, 2, 3 }) |n| {
        if (n == 2) continue;
        sum += n;
    }
    std.debug.print("{s} {d}\n", .{ name, sum });      // apple 4

    const size = if (sum > 3) "big" else "small";
    std.debug.print("{s}\n", .{size});                 // big
}
```

쓰지 않는 변수가 있거나, 바꾸지 않는데 `var`로 적으면 컴파일이 안 된다.

### 2. 없을 수 있는 값과 실패할 수 있는 일
```zig
const std = @import("std");

fn find(items: []const u32, want: u32) ?usize {        // ? = 없을 수 있다
    for (items, 0..) |x, i| if (x == want) return i;
    return null;
}

const PayError = error{ NotEnough, Closed };
fn pay(balance: u32, price: u32) PayError!u32 {        // ! = 실패할 수 있다
    if (balance < price) return error.NotEnough;
    return balance - price;
}

pub fn main() !void {
    const items = [_]u32{ 10, 20, 30 };
    if (find(&items, 20)) |i| std.debug.print("at {d}\n", .{i});        // at 1
    std.debug.print("{d}\n", .{find(&items, 99) orelse 999});           // 999

    std.debug.print("{d}\n", .{try pay(100, 30)});                      // 70
    _ = pay(10, 30) catch |err| {
        std.debug.print("{s}\n", .{@errorName(err)});                   // NotEnough
        return;
    };
}
```

예외가 없다. 실패는 돌려주는 값이고, 못 본 척하면 컴파일이 안 된다. `try`는 "실패하면 나도 그대로 돌려준다"이다.

### 3. 메모리는 건네받는다
```zig
const std = @import("std");

fn repeat(allocator: std.mem.Allocator, text: []const u8, times: usize) ![]u8 {
    const out = try allocator.alloc(u8, text.len * times);      // 메모리를 얻는 곳이 보인다
    for (0..times) |i| @memcpy(out[i * text.len ..][0..text.len], text);
    return out;                                                 // 부른 쪽이 돌려준다
}

pub fn main() !void {
    var buffer: [64]u8 = undefined;
    var fixed = std.heap.FixedBufferAllocator.init(&buffer);
    const allocator = fixed.allocator();

    const s = try repeat(allocator, "ab", 3);
    defer allocator.free(s);                                    // 이 함수를 나갈 때 반드시 한다
    std.debug.print("{s}\n", .{s});                             // ababab

    if (repeat(allocator, "ab", 100)) |_| {} else |err| {
        std.debug.print("{s}\n", .{@errorName(err)});           // OutOfMemory
    }
}
```

메모리가 필요한 함수는 **할당자(allocator)를 인자로 받는다.** 함수의 모양만 보고 메모리를 쓰는지 알 수 있다. 위처럼 64바이트만 주고 모자랄 때를 시험하기도 쉽다. `defer`는 정리할 일을 얻은 자리 바로 옆에 적게 한다.

### 4. 컴파일할 때 셈하기
```zig
const std = @import("std");

fn Pair(comptime T: type) type {                 // 타입을 받아 타입을 돌려주는 함수
    return struct {
        a: T,
        b: T,
        fn sum(self: @This()) T { return self.a + self.b; }
    };
}

const table = blk: {                             // 표를 컴파일할 때 만들어 둔다
    var t: [5]u32 = undefined;
    for (&t, 0..) |*x, i| x.* = i * i;
    break :blk t;
};

pub fn main() void {
    const p = Pair(u32){ .a = 3, .b = 4 };
    std.debug.print("{d} {any}\n", .{ p.sum(), table });      // 7 { 0, 1, 4, 9, 16 }
}
```

제네릭과 매크로를 따로 배우지 않는다. 같은 언어를 **컴파일할 때** 돌릴 뿐이다.

## C, Rust와 견주기
| | C | Zig | Rust |
|---|---|---|---|
| 메모리 돌려주기 | 사람이 기억한다 | 사람이 하되 `defer`와 검사 도구가 돕는다 | 컴파일러가 확인한다 |
| 배열 밖을 읽으면 | 무슨 일이든 생긴다 | 검사가 켜진 빌드에서는 멈춘다 | 멈춘다 |
| 배우기 | 문법은 작고 함정이 많다 | 작다 | 소유권이 어렵다 |
| 안정 | 오래되었다 | 1.0 전 | 안정판이 있다 |

Zig는 이미 돌려준 메모리를 쓰는 실수를 컴파일할 때 막아 주지 않는다. 그 안전이 가장 중요하면 [Rust](Rust.md)를 본다.

## 실무에서 자주 하는 실수
- **인터넷의 예시가 컴파일되지 않는다.** 버전이 달라서일 때가 많다. 특히 입출력은 크게 바뀌었다. 프로젝트마다 버전을 고정하고 그 버전의 문서를 본다.
- **`ReleaseFast`로만 시험한다.** 이 빌드는 안전 검사를 끈다. 개발할 때는 `Debug`, 내보낼 때는 `ReleaseSafe`부터 견준다.
- **지역 배열의 주소를 돌려준다.** 함수가 끝나면 사라지는 자리다.

## 스스로 확인할 질문
1. 함수가 할당자를 인자로 받으면 무엇이 좋은가?
2. `defer`를 메모리를 얻은 바로 다음 줄에 적는 까닭은?
3. 회사의 새 결제 서버를 Zig로 만들자는 제안에 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. 메모리를 쓰는 함수인지 보이고, 부르는 쪽이 상황에 맞는 방법(한꺼번에 버리기, 고정된 크기 등)을 고를 수 있고, 모자랄 때를 시험할 수 있다.
2. 중간에 실패로 나가도 실행되고, 얻는 곳과 돌려주는 곳이 붙어 있어 빠뜨리기 어렵다.
3. 말리는 쪽이다. 1.0 전이라 올릴 때마다 코드를 고칠 수 있고, 라이브러리와 할 줄 아는 사람이 적다. 작은 내부 도구에서 먼저 써 본다.

</details>

## 이어서 읽기
- [C](C.md)
- [Rust](Rust.md)
- [컴파일러](컴파일러.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Compiler Explorer의 Zig 0.17.1에서 실행)
- [Zig - 받기와 버전](https://ziglang.org/download/)
- [Zig 언어 문서](https://ziglang.org/documentation/master/)
- [Zig 살펴보기](https://ziglang.org/learn/overview/)
- [TigerBeetle](https://github.com/tigerbeetle/tigerbeetle)
