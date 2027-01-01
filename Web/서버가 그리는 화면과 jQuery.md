# 서버가 그리는 화면과 jQuery

> **한 줄 요약**: 서버가 HTML을 완성해 보내는 방식은 낡은 것이 아니라 **단순한 것**이다. 오래된 화면은 한 번에 갈아엎지 말고, 위험한 곳부터 막고 자주 바뀌는 곳부터 조금씩 바꾼다.

## 왜 필요한가
JSP, FreeMarker, Thymeleaf와 jQuery로 만든 화면은 지금도 많은 회사에서 돌고 있다. 새로 만들 기회보다 **고쳐야 할 일**이 더 많다. 두 방식의 차이를 알면 무엇을 두고 무엇을 바꿀지 정할 수 있다.

## 핵심 개념

### 화면을 그리는 두 곳
| | 서버가 그린다 | 브라우저가 그린다([React](../Language/React.md) 등) |
|---|---|---|
| 서버가 보내는 것 | 완성된 HTML | 빈 틀과 JavaScript, 그리고 JSON |
| 첫 화면 | 빠르고 단순하다 | JavaScript를 받아야 한다(서버에서 미리 그리면 나아진다) |
| 화면 안의 움직임 | 바꿀 때마다 코드를 붙인다 | 상태를 바꾸면 따라온다 |
| 알맞은 곳 | 글, 관리 화면, 단순한 입력 | 편집기, 대시보드처럼 많이 움직이는 화면 |

### 템플릿: 빈칸이 있는 HTML
```html
<#-- FreeMarker: orders.ftlh -->
<h1>${member.name}님의 주문</h1>
<ul>
<#list orders as order>
  <li>${order.product} - ${order.memo!"메모 없음"}</li>
<#else>
  <li>주문이 없습니다</li>
</#list>
</ul>
```

- FreeMarker는 값이 없으면 **오류를 낸다.** `!`로 대신할 값을 준다.
- 화면에는 보여 주는 일만 둔다. 할인 계산이 템플릿에 있으면 테스트할 수 없다.

**이스케이프**가 가장 중요하다. 사용자의 글에 든 `<`를 글자로 바꿔 스크립트가 실행되지 않게 하는 일이다.

```java
public class Escape {
    static String html(String s) {
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }
    public static void main(String[] args) {
        System.out.println("<li>" + html("<img src=x onerror=alert(1)>") + "</li>");      // <li>&lt;img src=x onerror=alert(1)&gt;</li>
    }
}
```

FreeMarker는 **파일 이름이 `.ftlh`이고 출력 형식을 알아보는 설정이 켜져 있을 때** 저절로 해 준다. 옛 `.ftl` 파일은 되지 않을 수 있다. JSP의 `${}`도 저절로 해 주지 않으므로 `<c:out>`이나 `fn:escapeXml`을 쓴다. HTML 본문용 이스케이프는 `<script>` 안에서는 통하지 않는다. 값은 `data-` 속성에 넣고 코드에서 읽는다.

### jQuery를 읽는 법
jQuery는 브라우저마다 다르던 것을 한 가지로 쓰게 해 준 도구다. 지금은 브라우저의 기본 기능으로 대부분 된다.

| jQuery | 지금의 JavaScript |
|---|---|
| `$(".item")` | `document.querySelectorAll(".item")` |
| `$("#name").val()` | `document.querySelector("#name").value` |
| `$(el).addClass("on")` | `el.classList.add("on")` |
| `$(el).text(s)` | `el.textContent = s` |
| `$(el).on("click", f)` | `el.addEventListener("click", f)` |
| `$.ajax(...)` | `fetch(...)` |

`fetch`는 `$.ajax`와 달리 404나 500도 성공으로 넘기므로 `response.ok`를 확인한다.

자주 막히는 것이 **나중에 더한 요소**다. `$(".delete").on("click", f)`는 그때 있던 버튼에만 붙는다. 부모에 걸면 나중에 생긴 것도 된다.

```js
$("#orders").on("click", ".delete", function () {
  remove($(this).data("id"));
});
```

`.html(사용자의 글)`은 스크립트를 실행할 수 있다. 글은 `.text()`로 넣는다.

### 조금씩 바꾸는 순서
전부 새로 만드는 동안에도 옛 화면에는 요구가 계속 온다. 둘 다 고치다 지친다.

1. **막는다.** 이스케이프가 빠진 곳과 오래된 jQuery의 알려진 취약점부터 고친다.
2. **재 본다.** 자주 바뀌는 화면, 문의가 많은 화면이 무엇인지 고른다.
3. **API를 나눈다.** 화면에 섞인 조회를 JSON API로 꺼낸다. 옛 화면도 그것을 부르게 한다.
4. **한 화면씩 바꾼다.** 주소 단위로 새 화면에 넘긴다. 문제가 나면 그 주소만 되돌린다.
5. **지운다.** 옛 코드를 지워야 끝난다.

거의 바뀌지 않는 화면은 **그대로 두어도 된다.** 새 기술이 목적이 아니다. 자세한 방법은 [레거시 코드 고치기](../Design/레거시%20코드%20고치기.md)에 있다.

## 실무에서 자주 하는 실수
- **한 요소를 jQuery와 React가 함께 고친다.** 서로 지우고 덮는다. 영역을 나누고 한쪽만 만지게 한다.
- **숨긴 칸(`<input type="hidden">`)을 믿는다.** 누구나 바꿀 수 있다. 가격과 권한은 서버가 다시 확인한다.
- **jQuery를 한 번에 최신으로 올린다.** 4.0에서는 오래된 기능들이 사라졌다. 옮기는 도구(jQuery Migrate)의 경고를 보며 올리고, 쓰는 플러그인이 되는지 확인한다.
- **저장한 뒤 바로 HTML을 돌려준다.** 새로 고치면 또 저장된다. 저장하고 다른 주소로 보낸다(POST 뒤 리다이렉트).

## 스스로 확인할 질문
1. 새로 추가한 줄의 삭제 버튼만 눌리지 않는다. 왜 그런가?
2. 사내 관리 화면을 새로 만든다. 표와 입력이 전부다. 꼭 React여야 하는가?
3. 화면 200개를 1년 안에 모두 새 기술로 바꾸자는 계획에 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. 이벤트를 걸 때 없던 버튼이다. 부모 요소에 걸고 선택자를 함께 넘기는 방식으로 바꾼다.
2. 아니다. 서버가 그리는 편이 만들 것도, 배포할 것도 적다. 팀이 아는 것과 앞으로 얼마나 움직일 화면인지를 보고 정한다.
3. 200개가 똑같이 중요하지는 않다. 쓰는 횟수와 바뀌는 횟수를 재서, 자주 바뀌는 것부터 바꾸고 나머지는 보안만 챙긴다. 매달 끝난 것이 실제로 쓰이게 나눈다.

</details>

## 이어서 읽기
- [JavaScript, jQuery, React, Laravel은 무엇이 다른가](../Language/언어와%20라이브러리와%20프레임워크.md)
- [HTML](../Language/HTML.md)
- [웹 보안](웹%20보안.md)
- [Web Server vs WAS](Web%20Server%20vs%20WAS.md)

## Reference
확인 날짜: 2026-12-27 (Java 예시는 실행했다. FreeMarker와 jQuery 예시는 실행하지 못하고 공식 문서와 대조했다)
- [FreeMarker - Auto-escaping](https://freemarker.apache.org/docs/dgui_misc_autoescaping.html)
- [jQuery 4.0 Upgrade Guide](https://jquery.com/upgrade-guide/4.0/)
- [jQuery API - .html()](https://api.jquery.com/html/)
