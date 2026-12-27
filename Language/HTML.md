# HTML

> **한 줄 요약**: HTML은 화면의 **뜻과 뼈대**를 적는 언어다. "크고 굵은 글씨"가 아니라 "이것은 제목이다"를 적는다. 모양은 [CSS](CSS.md), 동작은 [JavaScript](JavaScript.md)가 맡는다.

## 목록
  * [왜 필요한가](#왜-필요한가)
  * [문서의 뼈대](#문서의-뼈대)
  * [뜻이 있는 태그](#뜻이-있는-태그)
  * [폼](#폼)
  * [그림과 스크립트](#그림과-스크립트)
  * [div태그 vs span태그](#div태그-vs-span태그)
  * [실무에서 자주 하는 실수](#실무에서-자주-하는-실수)
  * [스스로 확인할 질문](#스스로-확인할-질문)

## 왜 필요한가
React를 써도 브라우저가 받는 것은 결국 HTML이다. 검색 엔진, 화면을 읽어 주는 프로그램, 키보드만 쓰는 사람은 **태그의 뜻**에 기댄다. 뜻에 맞는 태그를 쓰면 키보드 조작처럼 직접 만들기 어려운 기능이 공짜로 따라온다.

## 문서의 뼈대
```html
<!DOCTYPE html>
<html lang="ko">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>주문 내역</title>
  <link rel="stylesheet" href="style.css">
</head>
<body>
  <header><nav><a href="/">홈</a></nav></header>
  <main>
    <h1>주문 내역</h1>
    <article>
      <h2>주문 1번</h2>
      <p>사과 3개 · <time datetime="2026-12-27">12월 27일</time></p>
    </article>
  </main>
  <footer>문의: 고객센터</footer>
</body>
</html>
```

- `lang`은 읽어 주는 프로그램의 발음과 번역에 쓰인다.
- `viewport`가 없으면 휴대폰에서 PC 화면을 줄여 놓은 것처럼 작게 보인다.
- 브라우저는 이 글을 나무 모양(DOM)으로 바꿔 화면을 그린다. 과정은 [브라우저에 주소를 입력하면](../Network/브라우저에%20주소를%20입력하면.md)에 있다.

## 뜻이 있는 태그
| 하고 싶은 일 | 쓰는 태그 | 흔한 잘못 |
|---|---|---|
| 다른 곳으로 이동 | `<a href>` | `<div onclick>` |
| 동작을 실행 | `<button type="button">` | `<a href="#">` |
| 제목 | `<h1>`~`<h6>`, 차례대로 | 글씨 크기를 맞추려고 고른다 |
| 목록 | `<ul>`, `<ol>` | `<br>`로 줄만 바꾼다 |
| 표로 된 자료 | `<table>`, `<th>` | 화면 배치에 표를 쓴다 |

`<div onclick>`은 마우스로는 눌리지만 **Tab 키로 갈 수 없고 Enter도 듣지 않는다.** `<button>`은 모두 된다.

## 폼
```html
<form action="/orders" method="post">
  <label for="email">이메일</label>
  <input id="email" name="email" type="email" autocomplete="email" required>

  <label for="count">수량</label>
  <input id="count" name="count" type="number" min="1" max="10" value="1">

  <button type="submit">주문</button>
</form>
```

- `label`의 `for`와 `input`의 `id`를 맞추면 글자를 눌러도 칸이 선택되고, 무엇을 적는 칸인지 읽어 준다.
- 서버로 가는 이름은 `id`가 아니라 **`name`** 이다. 빠뜨리면 값이 가지 않는다.
- `required`나 `min`은 **편의일 뿐 보안이 아니다.** 브라우저를 거치지 않고도 요청을 보낼 수 있으므로 서버에서 꼭 다시 확인한다.

## 그림과 스크립트
```html
<img src="apple.jpg" alt="빨간 사과 세 개" width="400" height="300" loading="lazy">
<script src="app.js" defer></script>
```

- `alt`는 그림을 못 볼 때 대신하는 글이다. 꾸미기만 하는 그림은 `alt=""`로 비운다.
- `width`와 `height`를 적으면 그림이 늦게 와도 글이 밀려 내려가지 않는다.
- `defer`는 HTML을 다 읽은 뒤 순서대로 실행하게 한다. 화면이 멈춰 보이는 것을 막는다.

## div태그 vs span태그
  * 공통점      
  > 둘 다 레이아웃을 설정하는 태그
  * 차이점
  > + div는 줄바꿈O, span는 줄바꿈X  
  > + div는 박스 형태로 영역이 설정, span는 줄 단위로 영역이 설정
  > + div는 block 속성, span는 inline 속성

글의 뜻이 있다면 `div`와 `span`보다 위의 태그를 먼저 찾는다. 줄바꿈은 기본값일 뿐이라 CSS의 `display`로 바꿀 수 있다.

## 실무에서 자주 하는 실수
- **`<button>`에 `type`을 적지 않는다.** 폼 안에서는 기본이 `submit`이라 누르면 폼이 보내진다.
- **`placeholder`를 이름표로 쓴다.** 적기 시작하면 사라져 무슨 칸인지 잊는다. `label`을 쓴다.
- **같은 `id`를 여러 번 쓴다.** 한 문서에 하나여야 한다. 여러 곳에는 `class`를 쓴다.
- **사용자가 쓴 글을 HTML로 그대로 넣는다.** 스크립트가 실행된다([XSS](../Web/웹%20보안.md)).

## 스스로 확인할 질문
1. 폼을 보냈는데 서버에 이메일이 없다. 무엇부터 보는가?
2. "더 보기"를 눌러 같은 화면에 목록을 늘린다. `a`와 `button` 중 무엇인가?
3. `<input type="number" max="10">`이면 서버는 10 이하라고 믿어도 되는가?

<details>
<summary>해설 보기</summary>

1. `input`에 `name`이 있는지 본다. `id`만 있으면 값이 가지 않는다. `disabled`인 칸도 보내지지 않는다.
2. `button`이다. 주소가 바뀌지 않고 동작만 한다. 다음 쪽의 주소로 옮겨 간다면 `a`다.
3. 안 된다. 개발자 도구나 다른 프로그램으로 아무 값이나 보낼 수 있다. 서버에서 다시 검사한다.

</details>

## 이어서 읽기
- [웹 접근성](../Web/웹%20접근성.md)
- [CSS](CSS.md)
- [JavaScript](JavaScript.md)
- [React](React.md)
- [브라우저에 주소를 입력하면](../Network/브라우저에%20주소를%20입력하면.md)

## Reference
확인 날짜: 2026-12-27
- [MDN - Semantics](https://developer.mozilla.org/en-US/docs/Glossary/Semantics)
- [MDN - label](https://developer.mozilla.org/en-US/docs/Web/HTML/Reference/Elements/label)
- [HTML Living Standard](https://html.spec.whatwg.org/multipage/)
