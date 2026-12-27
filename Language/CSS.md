# CSS

> **한 줄 요약**: CSS는 HTML의 **모양과 배치**를 정하는 언어다. "내 스타일이 왜 안 먹지?"는 대부분 **우선순위** 문제이고, 배치는 대부분 Flexbox와 Grid로 끝난다.

## 왜 필요한가
CSS는 틀려도 오류가 나지 않는다. 조용히 무시된다. 그래서 규칙을 모르면 이것저것 바꿔 보며 시간을 쓴다. 박스, 우선순위, 배치 세 가지만 제대로 알면 대부분 예측할 수 있다.

## 핵심 개념

### 1. 기본 문법과 고르는 방법
```css
.card { color: #333; padding: 16px; }
```

`.card`가 어디에(선택자), `color`가 무엇을(속성), `#333`이 어떻게(값)다.

| 선택자 | 고르는 것 |
|---|---|
| `button` | 모든 `button` 태그 |
| `.card` | `class="card"` |
| `#top` | `id="top"` |
| `.card p` | `.card` 안의 모든 `p` |
| `.card > p` | 바로 아래의 `p`만 |
| `a:hover`, `button:focus-visible` | 마우스를 올렸을 때, 키보드로 왔을 때 |
| `.card:has(img)` | `img`를 가진 `.card` |

### 2. 박스 모델
모든 요소는 상자다. 택배 상자로 보면 내용물(content), 완충재(padding), 상자(border), 상자 사이 거리(margin)다.

`width: 200px`는 기본으로 **내용물만의** 너비다. padding과 border가 밖으로 더해져 상자가 생각보다 커진다. 그래서 대부분 맨 위에 이것을 적고 시작한다.

```css
*, *::before, *::after { box-sizing: border-box; }      /* width에 padding과 border까지 넣는다 */
```

| `width: 200px; padding: 20px; border: 1px` | 실제 너비 |
|---|---|
| 기본(`content-box`) | 242px |
| `border-box` | 200px |

### 3. 우선순위: 왜 내 스타일이 안 먹지
같은 속성을 여러 곳에서 정하면 하나만 이긴다. 대략 이 차례로 따진다.

1. `!important`가 붙었는가
2. 태그에 직접 적은 `style="..."`인가
3. 어느 레이어(`@layer`)인가
4. 선택자 점수(명시도)가 높은가: `#id` > `.class` > `태그`
5. 점수가 같으면 **나중에 적은 것**

| 선택자 | id | class | 태그 |
|---|---|---|---|
| `p` | 0 | 0 | 1 |
| `.card p` | 0 | 1 | 1 |
| `.card .title` | 0 | 2 | 0 |
| `#top` | 1 | 0 | 0 |

왼쪽 칸부터 비교한다. class가 열 개여도 id 하나를 못 이긴다. 그래서 **id로 꾸미지 않고 class 하나로 꾸미면** 싸움이 거의 없다. `!important`는 다음 사람도 `!important`를 쓰게 만든다.

레이어를 쓰면 점수와 상관없이 순서를 정할 수 있다. 외부 라이브러리를 이길 때 편하다.

```css
@layer library, app;                                /* 뒤에 적은 레이어가 이긴다 */
@layer library { #menu .item { color: gray; } }
@layer app     { .item { color: blue; } }            /* 점수가 낮아도 blue */
```

**레이어에 넣지 않은 스타일은 모든 레이어를 이긴다.** 그러니 라이브러리도 레이어에 넣어야 한다: `@import "library.css" layer(library);`. `@import`는 파일 맨 위에 적는다. `!important`끼리는 레이어 순서가 거꾸로다.

### 4. Flexbox: 한 줄로 놓기
```css
.toolbar {
  display: flex;
  justify-content: space-between;      /* 놓이는 방향으로 */
  align-items: center;                 /* 그와 직각인 방향으로 (가로로 놓였다면 세로) */
  gap: 12px;
  flex-wrap: wrap;                     /* 좁으면 다음 줄로 */
}
.toolbar .search { flex: 1; min-width: 0; }      /* 남는 자리를 차지한다 */
```

`flex-direction: column`으로 바꾸면 두 속성의 방향도 함께 바뀐다. 안의 긴 글이 상자를 뚫고 나가면 `min-width: 0`을 준다. flex 항목은 기본으로 내용보다 작아지지 않으려 하기 때문이다.

### 5. Grid: 가로세로로 놓기
```css
.products {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(200px, 1fr));
  gap: 16px;
}
```

"한 칸은 적어도 200px, 들어가는 만큼 넣고 남는 자리는 똑같이 나눈다"는 뜻이다. 화면 크기별 규칙 없이도 칸 수가 바뀐다.

| | Flexbox | Grid |
|---|---|---|
| 방향 | 한 줄 | 가로세로 |
| 알맞은 곳 | 메뉴, 버튼 줄 | 상품 목록, 전체 화면 배치 |

### 6. 화면 크기에 맞추기
작은 화면을 먼저 만들고 넓어질 때 더한다.

```css
.page { padding: 16px; }
@media (min-width: 768px) { .page { padding: 32px; } }       /* 화면이 넓으면 */

.sidebar { container-type: inline-size; }
@container (min-width: 400px) { .card { display: flex; } }   /* 담긴 상자가 넓으면 */
```

`@container`는 화면이 아니라 **담긴 상자**의 너비를 본다. 같은 카드를 넓은 곳과 좁은 곳에 함께 쓸 때 좋다.

글자 크기는 `px`보다 `rem`을 쓴다. 사용자가 브라우저에서 키운 글자 크기를 따라간다.

### 7. 변수와 중첩
```css
:root { --brand: #2563eb; }
@media (prefers-color-scheme: dark) { :root { --brand: #93c5fd; } }

.button {
  background: var(--brand);
  &:hover { opacity: 0.9; }            /* .button:hover */
}
```

색을 변수로 모으면 어두운 화면을 쉽게 만든다. 예전에는 Sass로 하던 중첩도 이제 CSS만으로 된다.

### 요즘 쓰는 방법
| 방법 | 특징 |
|---|---|
| CSS Modules | 파일마다 class 이름이 겹치지 않게 바꿔 준다 |
| Tailwind CSS | `class="flex gap-4 p-2"`처럼 정해진 조각을 조합한다 |
| 그냥 CSS | 변수, 중첩, 레이어 덕분에 예전보다 훨씬 쓸 만하다 |

무엇을 쓰든 결과는 CSS다. 위의 원리를 모르면 도구를 써도 막힌다.

## 실무에서 자주 하는 실수
- **`height`를 고정한다.** 글이 길어지면 넘친다. `min-height`를 쓴다.
- **`outline: none`만 적는다.** 키보드를 쓰는 사람은 지금 어디인지 알 수 없다. `:focus-visible`로 대신할 모양을 준다.
- **`z-index: 9999`를 준다.** 부모가 새 쌓임 맥락을 만들었다면 그 안에서만 비교되어 소용없다. 부모부터 본다.
- **움직임에 `top`이나 `width`를 바꾼다.** 배치를 매번 다시 계산한다. `transform`과 `opacity`가 가볍다.
- **색만으로 뜻을 나타낸다.** 빨강과 초록을 가르기 어려운 사람이 있다. 글이나 그림을 함께 둔다.

## 스스로 확인할 질문
1. `#menu a { color: gray }`가 있는데 `.link { color: blue }`가 듣지 않는다. 어떻게 고치는가?
2. `width: 100%`인 칸에 padding을 줬더니 화면 밖으로 나간다. 왜 그런가?
3. 상품 목록을 Flexbox의 `flex-wrap`으로 만들었더니 마지막 줄의 상품만 커졌다. 무엇이 나은가?

<details>
<summary>해설 보기</summary>

1. id의 점수가 높아서다. `#menu a`를 `.menu-link`처럼 **class 하나로** 바꾸고 `.link`를 그보다 뒤에 적는다. `.menu a`로만 낮추면 (0,1,1)이라 아직 `.link`(0,1,0)를 이긴다. 우리가 고칠 수 없는 코드라면 레이어에 넣어 낮춘다. `!important`는 마지막 방법이다.
2. 기본은 padding이 너비 밖에 더해지기 때문이다. `box-sizing: border-box`를 준다.
3. Grid가 낫다. Flexbox는 줄마다 따로 남는 자리를 나누므로 마지막 줄이 커진다. Grid는 칸의 너비가 모든 줄에서 같다.

</details>

## 이어서 읽기
- [HTML](HTML.md)
- [React](React.md)
- [브라우저에 주소를 입력하면](../Network/브라우저에%20주소를%20입력하면.md)

## Reference
확인 날짜: 2026-12-27
- [MDN - Specificity](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Cascade/Specificity)
- [MDN - @layer](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/At-rules/@layer)
- [MDN - Flexbox](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Flexible_box_layout/Basic_concepts)
- [MDN - Container queries](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Containment/Container_queries)
- [MDN - box-sizing](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Properties/box-sizing)
- [MDN - CSS nesting](https://developer.mozilla.org/en-US/docs/Web/CSS/Guides/Nesting/Using)
