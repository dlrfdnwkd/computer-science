# React

> **한 줄 요약**: React는 언어가 아니라 화면을 만드는 **JavaScript 라이브러리**다. "데이터가 이러면 화면은 이렇다"만 적으면, 데이터가 바뀔 때 React가 화면에서 달라진 곳을 고친다.

## 왜 필요한가
장바구니 개수가 바뀌면 머리말의 숫자, 목록, 합계를 모두 고쳐야 한다. 손으로 하나씩 고치면 꼭 하나를 빠뜨린다. React는 **화면 = 함수(데이터)** 로 생각한다. 데이터만 바꾸면 나머지는 따라온다.

먼저 [JavaScript](JavaScript.md)와 [HTML](HTML.md)을, 되도록 [TypeScript](TypeScript.md)까지 보고 온다. 아래의 `.tsx` 예시는 공식 문서와 맞춰 보았지만 직접 실행하지는 않았다. JavaScript 예시는 실행했다.

## 핵심 개념

### 1. 컴포넌트와 props
컴포넌트는 화면 조각을 돌려주는 함수다. 레고 블록처럼 작은 것을 모아 큰 것을 만든다. `props`는 밖에서 받는 값이고, **받은 쪽이 바꾸지 않는다.**

```tsx
type ProductProps = { name: string; price: number; onAdd: () => void };

function Product({ name, price, onAdd }: ProductProps) {
  return (
    <li>
      {name} {price.toLocaleString()}원
      <button type="button" onClick={onAdd}>담기</button>
    </li>
  );
}
```

HTML처럼 생긴 것은 JSX다. `{ }` 안에 JavaScript 식을 쓴다. `class` 대신 `className`, `for` 대신 `htmlFor`를 쓴다.

### 2. state: 기억하는 값
보통 변수는 함수가 끝나면 사라지고, 바뀌어도 화면이 모른다. `useState`는 값을 기억하고, 바뀌면 **다시 그리게** 한다.

```tsx
function Cart() {
  const [items, setItems] = useState<Item[]>([]);
  const total = items.reduce((sum, i) => sum + i.price, 0);      // 계산할 수 있는 것은 state로 두지 않는다

  function add(item: Item) {
    setItems(prev => [...prev, item]);                           // 새 배열을 만든다
  }
  return <p>{items.length}개, {total}원 <button type="button" onClick={() => add(apple)}>사과</button></p>;
}
```

`setItems`를 불러도 지금 함수 안의 `items`는 그대로다. **다음에 그릴 때** 바뀐다. 아주 작게 흉내 내면 이렇다.

```js
let saved;                                   // React가 컴포넌트 밖에 기억해 두는 값
function useState(first) {
  if (saved === undefined) saved = first;
  const set = next => { saved = typeof next === "function" ? next(saved) : next; };
  return [saved, set];
}

function Counter() {
  const [count, setCount] = useState(0);
  return { text: `${count}번`, addTwiceWrong() { setCount(count + 1); setCount(count + 1); },
           addTwice() { setCount(c => c + 1); setCount(c => c + 1); } };
}

let screen = Counter();
console.log(screen.text);          // 0번
screen.addTwiceWrong();
console.log(screen.text);          // 0번
screen = Counter();                // 다시 그린다
console.log(screen.text);          // 1번
screen.addTwice();
screen = Counter();
console.log(screen.text);          // 3번
```

`count + 1`을 두 번 해도 둘 다 "0 + 1"이라 1이다. 이전 값에 이어서 바꿀 때는 **함수를 넘긴다.**

### 3. 직접 고치지 않고 새로 만든다
React는 state가 **다른 객체인지** 보고 다시 그릴지 정한다. 안의 값만 고치면 모른다.

```js
const items = [{ id: 1, count: 1 }, { id: 2, count: 5 }];

const same = items;
same[0].count = 2;                                                        // 직접 고침
console.log(Object.is(items, same));                                      // true

const next = items.map(i => i.id === 1 ? { ...i, count: i.count + 1 } : i);
console.log(Object.is(items, next), next[0].count, items[0].count);       // false 3 2
console.log(Object.is(items[1], next[1]));                                // true
```

| 하려는 일 | 이렇게 | 피할 것 |
|---|---|---|
| 더하기 | `[...items, x]` | `push` |
| 빼기 | `items.filter(...)` | `splice` |
| 바꾸기 | `items.map(...)` | `items[0] = ...` |
| 정렬 | `items.toSorted(...)` | `sort` |

### 4. 목록에는 key
```tsx
<ul>{items.map(i => <CartRow key={i.id} item={i} />)}</ul>
```

`key`는 출석부의 이름표다. 어느 줄이 어느 줄인지 알아보게 한다. **순서 번호를 key로 쓰면**, 맨 앞을 지웠을 때 둘째 줄이 첫째의 이름표를 물려받아 입력하던 글이 엉뚱한 줄에 남는다. 데이터의 id를 쓴다.

### 5. useEffect는 바깥과 맞출 때만
가장 많이 잘못 쓰는 기능이다. React **바깥**의 것(채팅 연결, 지도, 브라우저 이벤트)과 맞출 때만 쓴다.

```tsx
useEffect(() => {
  const connection = connect(roomId);
  return () => connection.close();        // 방이 바뀌거나 사라질 때 정리한다
}, [roomId]);                              // 이 값이 바뀌면 다시 맞춘다
```

| 하고 싶은 일 | useEffect 대신 |
|---|---|
| 합계, 걸러낸 목록 | 그리면서 바로 계산 |
| 버튼을 누르면 주문 | `onClick` 안에서 |
| 서버 자료 불러오기 | 프레임워크의 기능이나 TanStack Query. 직접 하면 늦게 온 옛 답이 새 답을 덮는 문제를 스스로 막아야 한다 |

### 6. state는 어디에 두나
```mermaid
flowchart TD
    A[값이 필요하다] --> B{계산할 수 있나}
    B -- 예 --> C[그리면서 계산]
    B -- 아니오 --> D{서버의 자료인가}
    D -- 예 --> E[서버 자료 도구]
    D -- 아니오 --> F{여러 곳에서 쓰나}
    F -- 아니오 --> G[그 컴포넌트]
    F -- 예 --> H[함께 가진 부모로 올린다]
```

검색어나 쪽 번호는 주소(URL)에 두면 새로 고치거나 남에게 보내도 그대로다. 멀리 떨어진 여러 곳에서 쓰는 테마나 로그인 정보는 Context에 둔다.

### 7. 요즘의 React
- **React 컴파일러**: 다시 계산하지 않도록 `useMemo`, `useCallback`, `memo`를 손으로 붙이던 일을 대신해 준다. 켜면 대부분 직접 쓸 필요가 없다.
- **서버 컴포넌트**: 서버에서만 실행되는 컴포넌트다. DB를 바로 읽고, 그 코드는 브라우저로 가지 않는다. Next.js 같은 프레임워크와 함께 쓴다.
- **서버로 부르는 함수는 공개된 API다.** 화면에 버튼이 없어도 누구나 부를 수 있으므로, 안에서 로그인과 권한을 꼭 확인한다.

## 실무에서 자주 하는 실수
- **서버에서 받은 값을 state에 복사한다.** 원본과 어긋난다. 필요한 곳에서 계산한다.
- **조건문 안에서 훅을 부른다.** React는 부른 **순서**로 어느 state인지 구분한다. 늘 맨 위에서 부른다.
- **컴포넌트 안에서 컴포넌트를 정의한다.** 그릴 때마다 새 것으로 여겨 입력하던 내용이 사라진다.
- **`dangerouslySetInnerHTML`에 사용자의 글을 넣는다.** React가 막아 주던 [XSS](../Web/웹%20보안.md)를 스스로 연다.
- **비밀 열쇠를 화면 코드에 둔다.** 브라우저로 간 것은 모두 공개된 것이다.

## 스스로 확인할 질문
1. `items.push(x); setItems(items);`를 했는데 화면이 그대로다. 왜 그런가?
2. `fullName`을 state로 두고 `useEffect`로 성과 이름을 합치고 있다. 어떻게 고치는가?
3. 화면에서 관리자 버튼을 숨겼다. 이것으로 충분한가?

<details>
<summary>해설 보기</summary>

1. 같은 배열이라 바뀐 것이 없다고 여긴다. `setItems([...items, x])`처럼 새 배열을 준다.
2. `const fullName = last + first;`로 그릴 때 계산한다. state와 effect가 모두 사라지고, 두 번 그리는 일도 없어진다.
3. 아니다. 버튼이 없어도 API는 부를 수 있다. 서버에서 권한을 확인해야 한다. 화면에서 숨기는 것은 편의다.

</details>

## 이어서 읽기
- [JavaScript, jQuery, React, Laravel은 무엇이 다른가](언어와%20라이브러리와%20프레임워크.md)
- [TypeScript](TypeScript.md)
- [Next.js](Next.js.md)
- [CSS](CSS.md)
- [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)
- [브라우저에 주소를 입력하면](../Network/브라우저에%20주소를%20입력하면.md)

## Reference
확인 날짜: 2026-12-27
- [React - Versions (확인한 버전 19.3)](https://react.dev/versions)
- [React - State as a Snapshot](https://react.dev/learn/state-as-a-snapshot)
- [React - Rendering Lists](https://react.dev/learn/rendering-lists)
- [React - You Might Not Need an Effect](https://react.dev/learn/you-might-not-need-an-effect)
- [React - Server Components](https://react.dev/reference/rsc/server-components)
- [React - 'use server' (보안 주의)](https://react.dev/reference/rsc/use-server)
- [React - React Compiler](https://react.dev/learn/react-compiler/introduction)
