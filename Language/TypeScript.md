# TypeScript: 특징과 문법

> **한 줄 요약**: TypeScript는 JavaScript에 타입을 더한 언어다. 타입은 **실수를 미리 찾는 데만** 쓰이고, 실행할 때는 지워진다.

## 어떤 언어인가
| 특징 | 뜻 | 덕분에 / 대신 |
|---|---|---|
| JavaScript를 포함한다 | JS 문법을 그대로 쓴다 | 있는 코드에 조금씩 더할 수 있다 / JS의 함정도 그대로다 |
| 타입은 실행 때 사라진다 | 검사가 끝나면 지운다 | 실행은 JS와 같다 / **밖에서 온 값은 검사해 주지 않는다** |
| 모양으로 비교한다 | 이름이 달라도 모양이 같으면 같은 타입 | 가볍게 쓴다 / Java와 다르게 느껴진다 |
| 타입을 추측한다 | 적지 않아도 대부분 안다 | 적을 것이 적다 |

**어디에 쓰나**: 브라우저 화면(React, Vue), Node.js 서버, 화면과 서버를 한 언어로 만들 때.

**버전**: 2026년 12월 기준 최신은 7.1이다. 7부터 검사기를 Go로 다시 만들어 전체 빌드가 보통 8~12배 빨라졌다고 발표했다. 6부터는 엄격한 검사(`strict`)가 기본으로 켜진다.

```mermaid
flowchart LR
    A[order.ts] -- "tsc: 타입 검사" --> B{오류가 있나?}
    B -- 있음 --> C[실행 전에 고친다]
    B -- 없음 --> D["타입을 지운 JavaScript"] --> E[브라우저, Node.js]
```

## 실행하기
```typescript
const message: string = "안녕";
console.log(message); // 안녕
```

`hello.ts`로 저장한다. 최신 Node.js는 `node hello.ts`로 바로 실행한다. 이때는 **타입을 지우기만 하고 검사하지 않는다.** 검사는 따로 한다.

```bash
npm install -D typescript
npx tsc --noEmit hello.ts     # tsconfig.json이 없는 연습 폴더
npx tsc --noEmit              # tsconfig.json이 있는 프로젝트
```

연습 파일 끝에는 `export {};`를 한 줄 둔다. 없으면 `name`처럼 브라우저가 이미 쓰는 이름과 겹쳐 검사 오류가 나거나, 파일 맨 바깥에서 `await`를 쓰지 못할 수 있다.

## 문법

### 1. 변수와 타입
```typescript
const name = "kim";              // 다시 넣을 수 없다. 기본으로 쓴다
let count: number = 3;           // 바꿀 수 있다
count += 1;
const ok: boolean = true;
const big: bigint = 9007199254740993n;
let nothing: string | null = null;

console.log(typeof name, count, ok);   // string 4 true
console.log(7 / 2, Math.trunc(7 / 2)); // 3.5 3
console.log(0.1 + 0.2);                // 0.30000000000000004
console.log(big);                      // 9007199254740993n
```

- 숫자는 `number` 하나다. 정수와 소수를 나누지 않는다. 9007조(2⁵³)를 넘는 정수는 틀릴 수 있어 `bigint`를 쓴다.
- `var`는 쓰지 않는다. 이유는 [JavaScript의 호이스팅](JavaScript.md)에 있다.

### 2. 비교와 글자열
```typescript
const a: unknown = 1;
console.log(a == "1", a === "1");         // true false
const empty = [null, 0];                  // null이거나 숫자인 값들
console.log(empty[0] ?? "기본값", empty[1] ?? 5, empty[1] || 5);   // 기본값 0 5

const user = "kim";
console.log(`${user}님, ${(5000).toLocaleString("ko-KR")}원`);   // kim님, 5,000원
console.log("a,b,c".split(",").join("-"));   // a-b-c
```

- 늘 **`===`** 를 쓴다. `==`는 타입을 바꿔 가며 비교한다.
- `??`는 `null`과 `undefined`일 때만, `||`는 `0`과 빈 글자열일 때도 뒤의 값을 쓴다.

### 3. 조건과 반복
```typescript
const score = 85;
if (score >= 90) console.log("A");
else if (score >= 80) console.log("B");   // B

for (const x of ["가", "나"]) console.log(x);
// 가
// 나
for (let i = 0; i < 2; i++) console.log(i);
// 0
// 1

const day: string = "토";
switch (day) {
  case "토":
  case "일":
    console.log("주말");   // 주말
    break;                 // 빠뜨리면 다음 줄로 이어진다
  default:
    console.log("평일");
}
```

배열을 돌 때는 `for...of`를 쓴다. `for...in`은 값이 아니라 **키**를 돈다.

### 4. 함수
```typescript
function add(a: number, b = 1): number {   // b는 기본값이 있다
  return a + b;
}
const double = (n: number) => n * 2;       // 화살표 함수
const greet = (name: string, title?: string) => `${title ?? ""}${name}`;   // ?는 없어도 된다

console.log(add(1), add(1, 2), double(4)); // 2 3 8
console.log(greet("kim"), greet("lee", "Dr. "));   // kim Dr. lee
```

### 5. 객체와 배열
```typescript
type User = {
  readonly id: number;
  name: string;
  email?: string;          // 없을 수 있다
};

const user: User = { id: 1, name: "kim" };
const { name, email = "없음" } = user;              // 꺼내기(구조 분해)
const renamed = { ...user, name: "lee" };           // 복사하면서 하나만 바꾼다
console.log(name, email, renamed.name, user.name);  // kim 없음 lee kim
console.log(user.email?.length);                    // undefined

const prices: number[] = [3000, 1000, 500];
console.log(prices.filter(p => p >= 1000).map(p => p / 1000));   // [ 3, 1 ]
console.log(prices.reduce((sum, p) => sum + p, 0));              // 4500
console.log([10, 9, 1].toSorted(), [10, 9, 1].toSorted((a, b) => a - b));   // [ 1, 10, 9 ] [ 1, 9, 10 ]

const stock = new Map<string, number>([["사과", 3]]);
console.log(stock.get("사과"), stock.get("배") ?? 0);   // 3 0
```

- **정렬은 기본이 글자 순서**라 `10`이 `9`보다 앞에 온다. 숫자는 비교 함수를 넣는다.
- `{ ...user }`는 **겉만 복사**한다. 안쪽 객체는 함께 쓴다. 깊게 복사하려면 `structuredClone`을 쓴다.

### 6. 타입 만들기
```typescript
type Status = "대기" | "완료";                    // 유니언: 이 가운데 하나
interface Shape { area(): number }                // 객체의 모양

const square = { side: 3, area() { return this.side ** 2; } };
const shape: Shape = square;                      // implements가 없어도 모양이 맞으면 된다
const status: Status = "완료";
console.log(shape.area(), status);                // 9 완료

function first<T>(items: T[]): T | undefined {    // 제네릭: 넣은 타입 그대로 나온다
  return items[0];
}
console.log(first([1, 2]), first(["a"]));         // 1 a

type User = { id: number; name: string };
type NewUser = Omit<User, "id">;                  // id를 뺀 타입
const draft: Partial<NewUser> = {};               // 모두 없어도 되는 타입
console.log(Object.keys(draft).length);           // 0

const stock: Record<string, number> = { 사과: 3 };  // 키는 글자열, 값은 숫자
console.log(stock["사과"]);                        // 3
```

`type`과 `interface`는 대부분 바꿔 쓸 수 있다. 유니언은 `type`으로만 만든다. 팀에서 하나로 정한다.

### 7. 좁히기: 확인하면 타입이 정해진다
```typescript
function size(x: string | number): number {
  if (typeof x === "string") return x.length;   // 여기서 x는 글자열
  return x;                                      // 여기서 x는 숫자
}
console.log(size("abc"), size(10));              // 3 10
```

객체는 **구분하는 필드**를 하나 두고 그 값으로 나눈다.

```typescript
type Result =
  | { ok: true; amount: number }
  | { ok: false; reason: string };

function show(r: Result): string {
  if (r.ok) return `${r.amount}원`;      // 여기서는 amount가 있다
  return `실패: ${r.reason}`;             // 여기서는 reason이 있다
}
console.log(show({ ok: true, amount: 5000 }));          // 5000원
console.log(show({ ok: false, reason: "잔액 부족" }));   // 실패: 잔액 부족

type Pay = "card" | "bank";
function fee(p: Pay): number {
  switch (p) {
    case "card": return 30;
    case "bank": return 0;
    default: {
      const missing: never = p;          // 종류를 더하고 처리하지 않으면 여기서 검사 오류가 난다
      throw new Error(`모르는 값: ${missing}`);
    }
  }
}
console.log(fee("card"));                // 30
```

공통 필드(`ok`)로 구분하는 이 모양이 TypeScript에서 가장 쓸모 있는 도구다. "성공인데 이유가 있다" 같은 **말이 안 되는 상태를 만들 수 없게** 한다.

### 8. 밖에서 온 값은 `unknown`
API 응답, 사용자 입력, 파일은 TypeScript가 모른다. `as User`는 "내가 맞다고 우기는 것"이지 검사가 아니다.

```typescript
type User = { id: number; name: string };

function isUser(x: unknown): x is User {
  return typeof x === "object" && x !== null
    && "id" in x && typeof x.id === "number"
    && "name" in x && typeof x.name === "string";
}

const wrong = JSON.parse('{"id": "1"}') as User;
console.log(typeof wrong.id);                          // string
console.log(isUser(JSON.parse('{"id": "1"}')));        // false
console.log(isUser(JSON.parse('{"id": 1, "name": "kim"}')));   // true
```

`id`는 `number`라고 적었지만 실제로는 글자열이 들어 있다. 실무에서는 Zod 같은 검증 라이브러리를 많이 쓴다.

| | 뜻 |
|---|---|
| `any` | 검사를 끈다. 옆으로 번진다. 쓰지 않는다 |
| `unknown` | 아직 모른다. 확인해야 쓸 수 있다 |
| `never` | 있을 수 없다 |

### 9. 클래스와 오류
```typescript
class Account {
  #balance = 0;                       // 실행할 때도 밖에서 못 본다
  readonly owner: string;
  constructor(owner: string) { this.owner = owner; }

  deposit(amount: number) {
    if (amount <= 0) throw new RangeError("0보다 커야 한다");
    this.#balance += amount;
    return this.#balance;
  }
}

const a = new Account("kim");
console.log(a.deposit(1000));         // 1000
try {
  a.deposit(-1);
} catch (e) {                         // e는 무엇이든 될 수 있다
  console.log(e instanceof Error ? e.message : String(e));   // 0보다 커야 한다
}
```

TypeScript의 `private`는 검사할 때만 막는다. 실행할 때도 막으려면 `#`을 쓴다.

### 10. 기다리기: async와 await
```typescript
const load = async (id: number): Promise<string> => {
  if (id < 0) throw new Error("없는 번호");
  return `주문 ${id}`;
};

console.log(await load(1));                             // 주문 1
console.log(await Promise.all([load(1), load(2)]));     // [ '주문 1', '주문 2' ]
const results = await Promise.allSettled([load(1), load(-1)]);
console.log(results.map(r => r.status));                // [ 'fulfilled', 'rejected' ]
```

`await`를 빠뜨리면 값이 아니라 `Promise`가 나온다. 순서와 원리는 [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)에 있다.

### 11. 파일 나누기
`export function add() {}`로 내보내고 `import { add } from "./math.ts"`로 가져온다. 타입만 가져올 때는 `import type { User } from "./user.ts"`로 적는다.

| 실행하는 방법 | 적는 확장자 |
|---|---|
| Node.js로 `.ts`를 바로 실행 | `./math.ts`. 검사하려면 `tsconfig.json`에서 `allowImportingTsExtensions`를 켠다 |
| `tsc`로 JavaScript를 만들어 Node.js에서 실행 | 보통 `./math.js` |
| Vite 같은 화면용 도구 | 도구의 설정을 따른다 |

## 실무에서 자주 하는 실수
- **`as`로 오류를 없앤다.** 검사를 끈 것이다. 확인하는 함수를 만든다.
- **`strict`를 끈다.** `null` 때문에 생기는 오류를 다시 놓친다.
- **`map(parseInt)`를 쓴다.** `map`은 순번도 넘겨서 `["1","2"].map(parseInt)`가 `[1, NaN]`이 된다. `map(Number)`나 `map(x => parseInt(x, 10))`으로 쓴다.
- **`forEach` 안에서 `await`한다.** 기다리지 않고 지나간다. `for...of`를 쓴다.
- **`enum`을 습관처럼 쓴다.** Node.js가 바로 실행할 때는 지원하지 않는다. 글자열 유니언이면 대부분 충분하다.

## 스스로 확인할 질문
1. 서버 응답을 `as User`로 받았는데 `user.name.length`에서 오류가 났다. 타입이 있는데 왜 막지 못했나?
2. `type A = { x: number }`를 받는 함수에 `{ x: 1, y: 2 }`를 담은 변수를 넘길 수 있는가? Java와 어떻게 다른가?
3. 주문 상태를 `{ paid: boolean; shipped: boolean; canceled: boolean }`으로 적었다. 무엇이 문제인가?

<details>
<summary>해설 보기</summary>

1. `as`는 검사를 하지 않고, 타입은 실행할 때 사라진다. 서버가 `name`을 빼고 보내면 `undefined`가 된다. 받는 곳에서 모양을 확인한 뒤에 쓴다.
2. 넘길 수 있다. 필요한 `x`가 있으면 된다. Java는 이름으로 비교하므로 `implements A`라고 적어야 한다. 단, 변수에 담지 않고 `{ x: 1, y: 2 }`를 바로 넘기면 오타를 막으려고 오류를 낸다.
3. "취소됐는데 배송됨" 같은 말이 안 되는 조합까지 8가지가 생긴다. `status: "pending" | "paid" | "shipped" | "canceled"`처럼 하나의 유니언으로 적으면 가능한 상태만 남는다.

</details>

## 이어서 읽기
- [세 언어 비교](세%20언어%20비교.md)
- [JavaScript](JavaScript.md)
- [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)
- [문자와 숫자와 시간](문자와%20숫자와%20시간.md)
- [React](React.md)

## Reference
확인 날짜: 2026-12-27
- [TypeScript Handbook - Everyday Types](https://www.typescriptlang.org/docs/handbook/2/everyday-types.html)
- [TypeScript Handbook - Narrowing](https://www.typescriptlang.org/docs/handbook/2/narrowing.html)
- [TypeScript Handbook - Type Compatibility](https://www.typescriptlang.org/docs/handbook/type-compatibility.html)
- [Announcing TypeScript 7.0](https://devblogs.microsoft.com/typescript/announcing-typescript-7-0/)
- [Announcing TypeScript 6.0](https://devblogs.microsoft.com/typescript/announcing-typescript-6-0/)
- [Node.js - TypeScript](https://nodejs.org/api/typescript.html)
