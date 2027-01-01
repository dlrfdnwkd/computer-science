# JavaScript

> **한 줄 요약**: JavaScript는 브라우저가 실행하는 유일한 주류 언어이고, Node.js 덕분에 서버에서도 쓴다. 자유로운 만큼 뜻밖의 동작이 있으니 **`const`, `===`, 새로 만들기** 세 습관부터 들인다.

## 목록
   * [값과 변수](#값과-변수)
   * [같음 비교와 참 거짓](#같음-비교와-참-거짓)
   * [객체와 배열](#객체와-배열)
   * [함수와 클로저](#함수와-클로저)
   * [this](#this)
   * [비동기](#비동기)
   * [모듈](#모듈)
   * [호이스팅](#호이스팅hoisting)
   * [자주 하는 실수](#자주-하는-실수)
   * [스스로 확인할 질문](#스스로-확인할-질문)

타입을 더한 [TypeScript](TypeScript.md)를 쓰더라도 실행되는 것은 JavaScript다.

## 값과 변수
```js
const name = "사과";                       // 먼저 const. 다시 넣을 일이 있을 때만 let
let count = 3;
count += 1;
console.log(`${name} ${count}개`);         // 사과 4개

let memo;
console.log(memo, typeof memo);            // undefined undefined
console.log(typeof null);                  // object
console.log(0.1 + 0.2 === 0.3);            // false
```

`undefined`는 "아직 넣지 않음", `null`은 "일부러 비움"이다. `typeof null`이 `object`인 것은 오래된 실수가 굳은 것이다. 숫자는 모두 실수라 돈은 원 단위 정수로 다룬다. `var`는 쓰지 않는다. 까닭은 아래 [호이스팅](#호이스팅hoisting)에 있다.

## 같음 비교와 참 거짓
```js
console.log(1 == "1", 1 === "1");          // true false
console.log([] == false, null == 0);       // true false
console.log(Boolean("0"), Boolean([]));    // true true

const stock = 0;
console.log(stock || 10);                  // 10
console.log(stock ?? 10);                  // 0
```

`==`는 타입을 멋대로 바꿔 비교한다. **늘 `===`** 를 쓴다. 거짓은 `false`, `0`, `-0`, `0n`, `""`, `null`, `undefined`, `NaN`이다(브라우저의 `document.all`이라는 옛 예외가 하나 있다). `||`는 0과 빈 글자도 "없음"으로 보므로, 기본값에는 `??`를 쓴다.

## 객체와 배열
```js
const order = { id: 1, member: { name: "민수" }, items: ["책", "펜"] };
const { id, member: { name }, items: [first] } = order;
console.log(id, name, first);              // 1 민수 책
console.log(order.coupon?.code);           // undefined

const copy = { ...order, id: 2 };
copy.items.push("컵");
console.log(order.id, order.items.length); // 1 3

const deep = structuredClone(order);
deep.items.push("공");
console.log(order.items.length);           // 3

const prices = [100, 25, 3];
console.log(prices.toSorted());                    // [ 100, 25, 3 ]
console.log(prices.toSorted((a, b) => a - b));     // [ 3, 25, 100 ]
console.log(prices.filter(p => p > 10).map(p => p * 2).reduce((a, b) => a + b, 0));      // 250
```

`...`는 **한 겹만** 복사한다. 안쪽의 배열은 함께 쓰므로 원본도 바뀌었다. 정렬은 기본이 글자 순서라 숫자에는 비교 함수를 꼭 준다.

## 함수와 클로저
함수는 값처럼 담고 넘길 수 있다. 만들어질 때 주변의 변수를 **기억**하는데, 이것이 클로저다. 가방을 메고 나온 함수라고 생각하면 된다.

```js
function counter() {
  let n = 0;                               // 밖에서는 만질 수 없다
  return { add: () => ++n, get: () => n };
}
const a = counter(), b = counter();
a.add(); a.add(); b.add();
console.log(a.get(), b.get());             // 2 1

const late = [];
for (var i = 0; i < 3; i++) late.push(() => i);
console.log(late.map(f => f()));           // [ 3, 3, 3 ]
const good = [];
for (let j = 0; j < 3; j++) good.push(() => j);
console.log(good.map(f => f()));           // [ 0, 1, 2 ]
```

`var`는 하나를 함께 기억하고, `let`은 돌 때마다 새로 만든다.

## this
`this`는 어디서 만들었는지가 아니라 **어떻게 불렀는지**로 정해진다. 화살표 함수는 자기 `this`가 없어 바깥 것을 쓴다.

```js
class Cart {
  total = 100;
  normal() { return this?.total; }
  arrow = () => this.total;
}
const cart = new Cart();
const { normal, arrow } = cart;            // 메서드만 떼어 냈다
console.log(cart.normal(), normal(), arrow());      // 100 undefined 100
```

버튼에 `cart.normal`을 그대로 넘기면 같은 문제가 난다. `() => cart.normal()`로 감싼다.

## 비동기
```js
const wait = (ms, value) => new Promise(done => setTimeout(done, ms, value));

const both = await Promise.all([wait(20, "주문"), wait(20, "쿠폰")]);
console.log(both.join("+"));               // 주문+쿠폰

try {
  await Promise.reject(new Error("통신 오류"));
} catch (e) {
  console.log(e.message);                  // 통신 오류
}
```

`fetch`는 **404나 500에도 실패로 치지 않는다.** `if (!response.ok)`를 직접 본다. 실행 순서는 [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)에 있다.

## 모듈
```js
// price.js
export const tax = p => Math.round(p * 0.1);
// main.js
import { tax } from "./price.js";
```

지금의 표준은 `import`(ESM)다. 오래된 Node 코드에는 `require`(CommonJS)가 있다. 패키지는 `package.json`에 적고, 잠금 파일(`package-lock.json`)을 함께 커밋해 모두 같은 버전을 쓴다.

## 호이스팅(Hoisting)
  > 현재 스코프에 있는 **모든 선언(변수 or 함수)** 을 **현재 스코프의 최상단**으로 옮겨주는 동작(=**현재 컨텍스트에 등록**하는 행위)
  
  * ### 대상
  **변수(var, let, const)** 와 **함수 선언식**
  
  * ### 이유
    자바스크립트 엔진은 해석 - 등록 - 실행순으로 진행되는데 등록과정에서 **변수와 함수선언을 현재 콘텍스트에 등록**한다.  
    그래서 호출문이 선언문보다 위에 존재하더라도 **호출이 가능**하다.
  
  * ### TDZ(Temporal Dead Zone)  일시적 사각지대
    const, let 같은 변수들도 **호이스팅이 되기는 하지만** 초기화 하기 전 **값을 참조하면 에러**가 나온다.(ReferenceError)
    그래서 현재 스코프 시작부터 변수 초기화 단계까지의 구간을 **TDZ**라고 한다.
  
  * ### 코드
    * #### var
      ```javascript
        console.log(name);  //undefined
        name = "Hoisting";
        console.log(name);  //Hoisting
        var name;
      ```

    * #### function
      ```javascript
        printName("Hoisting");  //Name is Hoisting
        function  printName(name){
          console.log("Name is "+name);
        }
      ```
    
    * #### let, const
      > 초기화 하기 전 참조에러
      ```javascript
        console.log(name);  //ReferenceError
        name = "Hoisting"; //ReferenceError
        let name;
      ```
      
  * ## Reference
    - https://developer.mozilla.org/ko/docs/Glossary/Hoisting
    - https://www.w3schools.com/js/js_hoisting.asp
    - https://kimmeh1.tistory.com/375
    - https://noogoonaa.tistory.com/78

## 자주 하는 실수
- **`await`를 빠뜨린다.** 값 대신 `Promise`가 나오고, 실패해도 잡지 못한다.
- **`forEach` 안에서 `await`한다.** 기다려 주지 않는다. `for...of`나 `Promise.all`을 쓴다.
- **`JSON.parse`를 그냥 부른다.** 글이 깨져 있으면 예외가 난다. 큰 정수는 값이 달라질 수도 있다([문자와 숫자와 시간](문자와%20숫자와%20시간.md)).
- **사용자의 글을 `innerHTML`에 넣는다.** [XSS](../Web/웹%20보안.md)가 된다. `textContent`를 쓴다.

## 스스로 확인할 질문
1. `const list = []; list.push(1);`은 오류인가?
2. 수량이 0일 수 있다. `input.count || 1`은 무엇이 문제인가?
3. `for (const id of ids) await load(id);`가 느리다. 어떻게 바꾸는가?

<details>
<summary>해설 보기</summary>

1. 아니다. `const`는 변수에 다른 것을 다시 넣지 못하게 할 뿐, 안의 내용은 바꿀 수 있다.
2. 0을 "없음"으로 보고 1로 바꾼다. `input.count ?? 1`을 쓴다.
3. 서로 기다릴 필요가 없다면 `await Promise.all(ids.map(id => load(id)))`로 함께 보낸다. 아주 많으면 상대 서버에 몰리므로 몇 개씩 나눠 보낸다.

</details>

## 이어서 읽기
- [JavaScript, jQuery, React, Laravel은 무엇이 다른가](언어와%20라이브러리와%20프레임워크.md)
- [TypeScript](TypeScript.md)
- [비동기와 이벤트 루프](비동기와%20이벤트%20루프.md)
- [React](React.md)

확인 날짜: 2026-12-27 (새로 더한 부분. 예시는 Node 26에서 실행)
- [MDN - Closures](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Closures)
- [MDN - Equality comparisons and sameness](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Guide/Equality_comparisons_and_sameness)
- [MDN - this](https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Operators/this)
