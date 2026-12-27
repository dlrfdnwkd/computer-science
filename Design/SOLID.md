# SOLID: 바꾸기 쉬운 코드를 만드는 다섯 가지 원칙

> **한 줄 요약**: SOLID는 다섯 원칙의 영어 첫 글자를 모은 말이다. 다섯 가지 모두 목표는 하나, **"한 곳을 고쳤는데 엉뚱한 곳이 깨지는 일"을 줄이는 것**이다.

## SOLID라는 말
`solid`는 영어로 "단단한"이라는 뜻이다. 다섯 원칙의 첫 글자를 이으면 마침 이 단어가 된다.

| 글자 | 영어 이름 | 단어의 뜻 | 우리말 이름 | 한 문장으로 |
|---|---|---|---|---|
| **S** | **S**ingle Responsibility Principle (SRP) | single 하나의, responsibility 책임 | 단일 책임 원칙 | 바뀌는 이유가 하나인 것끼리 모은다 |
| **O** | **O**pen-Closed Principle (OCP) | open 열린, closed 닫힌 | 개방-폐쇄 원칙 | 기능을 더할 때 있던 코드를 고치지 않게 한다 |
| **L** | **L**iskov Substitution Principle (LSP) | Liskov 사람 이름, substitution 바꿔 넣기 | 리스코프 치환 원칙 | 같은 타입이면 무엇을 넣어도 약속대로 동작한다 |
| **I** | **I**nterface Segregation Principle (ISP) | interface 접점, segregation 나누기 | 인터페이스 분리 원칙 | 쓰지 않는 기능에 기대지 않게 작게 나눈다 |
| **D** | **D**ependency Inversion Principle (DIP) | dependency 의존, inversion 뒤집기 | 의존 역전 원칙 | 중요한 규칙이 세부 기술에 기대지 않게 한다 |

**누가 만들었나**: 로버트 C. 마틴이 1990년대 중반부터 정리해 온 설계 원칙들이다. 첫 글자를 모아 SOLID라고 부른 사람은 마이클 페더스이고, 2004년 무렵이라고 알려져 있다. 원칙 하나하나는 더 오래됐다. 개방-폐쇄는 버트런드 마이어가 1988년 책에서 말했고, 리스코프 치환은 컴퓨터 과학자 바버라 리스코프의 연구에서 왔다.

## 왜 필요한가
코드는 한 번 쓰고 끝나지 않는다. 할인 규칙이 바뀌고, 결제사가 늘고, 메일이 문자로 바뀐다. 그때마다 관계없는 기능까지 깨진다면 아무도 코드를 고치고 싶어 하지 않는다. SOLID는 **바뀔 것을 미리 갈라 두는 방법**이다.

## S: 단일 책임 원칙
> 바뀌는 이유가 같은 것은 모으고, 다른 것은 나눈다.

"한 가지 일만 해야 한다"로 외우면 어디까지가 한 가지인지 알 수 없다. **"누가 바꿔 달라고 하는가?"** 를 물으면 쉽다. 마틴도 이 원칙은 사람에 관한 것이라고 설명한다.

**비유**: 식당에서 한 사람이 요리와 회계를 같은 공책에 적는다. 회계 담당자가 양식을 바꾸자 요리법이 지워진다.

```java
// 어긴 코드: 급여 규칙(재무팀)과 보고서 모양(인사팀)이 한 클래스에 있다
class EmployeeBad {
    int hours = 45;

    int regularHours() { return Math.min(hours, 40); }      // 둘이 함께 쓴다
    int pay()          { return regularHours() * 10_000; }  // 재무팀이 바꾼다
    String report()    { return "근무 " + regularHours() + "시간"; }  // 인사팀이 바꾼다
}
```

재무팀이 "기본 근무는 35시간까지"라고 해서 `regularHours`를 고치면, **인사팀의 보고서 숫자까지 조용히 바뀐다.**

```java
// 고친 코드: 바꿔 달라는 사람에 따라 나눈다
record WorkTime(int hours) {}

class PayCalculator {
    int pay(WorkTime t) { return Math.min(t.hours(), 35) * 10_000; }
}

class HourReport {
    String print(WorkTime t) { return "근무 " + Math.min(t.hours(), 40) + "시간"; }
}
```

두 클래스에 `Math.min`이 비슷하게 있지만, 바뀌는 이유가 다르므로 [우연히 닮은 것](읽기%20좋은%20코드.md)이다.

## O: 개방-폐쇄 원칙
> 기능을 더하는 데는 열려 있고, 있던 코드를 고치는 데는 닫혀 있다.

"열려 있으면서 닫혀 있다"는 말이 이상하게 들리지만, 서로 다른 대상에 대한 말이다. **새 코드를 더하는 것은 쉽고, 잘 돌던 코드는 건드리지 않아도 된다**는 뜻이다.

**비유**: 멀티탭에 새 가전을 꽂는다. 벽을 뜯어 배선을 바꾸지 않는다.

```java
// 어긴 코드: 배송 방법이 늘 때마다 이 메서드를 고친다
class ShippingBad {
    int fee(String type, int weight) {
        if (type.equals("일반")) return 3000;
        if (type.equals("새벽")) return 5000 + weight * 100;
        throw new IllegalArgumentException(type);
    }
}
```

```java
// 고친 코드: 새 배송 방법은 클래스를 하나 더한다
interface Shipping { int fee(int weight); }

class Standard implements Shipping { public int fee(int weight) { return 3000; } }
class Dawn     implements Shipping { public int fee(int weight) { return 5000 + weight * 100; } }
class Drone    implements Shipping { public int fee(int weight) { return 9000; } }  // 더하기만 했다

class Checkout {
    int total(int price, int weight, Shipping shipping) { return price + shipping.fee(weight); }
}
```

`Checkout`은 드론 배송이 생긴 것을 모른다. 단, 어딘가에서는 어떤 배송을 쓸지 골라야 한다. **고르는 곳을 한 군데로 모으는 것**이 현실적인 목표다.

종류가 셋뿐이고 바뀌지 않는다면 `if`나 `switch`가 더 읽기 쉽다. 바뀔지 모르는 모든 곳을 미리 열어 두지 말고, **실제로 두 번째, 세 번째가 생겼을 때** 연다.

## L: 리스코프 치환 원칙
> 부모 타입을 쓰는 코드는, 어떤 자식이 와도 놀라지 않아야 한다.

**치환**은 바꿔 넣는다는 뜻이다. 문법으로 상속이 되는지가 아니라 **약속을 지키는지**를 본다. `implements`로 만든 클래스에도 똑같이 적용된다.

**비유**: AA 건전지라고 해서 샀는데 전압이 다르다. 크기는 맞지만 기계가 고장 난다.

```java
// 어긴 코드: 정사각형은 직사각형이니까 상속하자?
class Rectangle {
    protected int width, height;
    void setWidth(int w)  { width = w; }
    void setHeight(int h) { height = h; }
    int area() { return width * height; }
}

class Square extends Rectangle {
    @Override void setWidth(int w)  { width = w; height = w; }
    @Override void setHeight(int h) { width = h; height = h; }
}

class Client {
    static int resize(Rectangle r) {   // 가로 5, 세로 4면 20이라고 믿는다
        r.setWidth(5);
        r.setHeight(4);
        return r.area();               // Rectangle이면 20, Square면 16
    }
}
```

수학에서는 정사각형이 직사각형이지만, **"가로를 바꿔도 세로는 그대로"라는 약속**을 지키지 못한다.

```java
// 고친 코드: 바꾸는 기능을 없애고, 함께 할 수 있는 약속만 남긴다
sealed interface Shape permits Rect, Sq { int area(); }

record Rect(int width, int height) implements Shape { public int area() { return width * height; } }
record Sq(int side)                implements Shape { public int area() { return side * side; } }
```

이 원칙을 어겼다는 신호는 이렇다.
- 자식 메서드가 "지원하지 않음" 예외를 던진다.
- 쓰는 쪽에 `if (x instanceof ...)`가 늘어난다.
- 부모보다 **더 까다로운 입력**을 요구하거나, 부모가 준다고 한 것보다 **덜** 준다.

자바의 `List.of()`에 `add`를 부르면 `UnsupportedOperationException`이 난다. 자바는 "선택적 기능"이라고 문서에 적어 두었지만, `List`만 보고 쓰는 사람은 놀란다.

## I: 인터페이스 분리 원칙
> 쓰지 않는 메서드에 기대게 하지 않는다.

**비유**: 버튼이 60개인 리모컨. 나는 전원과 음량만 쓰는데, 다른 버튼이 바뀌면 리모컨을 통째로 바꿔야 한다.

```java
// 어긴 코드: 인쇄만 되는 프린터도 스캔을 구현해야 한다
interface MachineBad {
    String print(String doc);
    String scan();
}

class OldPrinterBad implements MachineBad {
    public String print(String doc) { return "인쇄: " + doc; }
    public String scan() { throw new UnsupportedOperationException(); }  // L도 어긴다
}
```

```java
// 고친 코드: 쓰는 쪽에 맞춰 나눈다
interface Printer { String print(String doc); }
interface Scanner { String scan(); }

class OldPrinter implements Printer {
    public String print(String doc) { return "인쇄: " + doc; }
}

class OfficeMachine implements Printer, Scanner {
    public String print(String doc) { return "인쇄: " + doc; }
    public String scan() { return "스캔한 문서"; }
}

class ReportService {
    private final Printer printer;                 // 스캔이 있는지조차 모른다
    ReportService(Printer printer) { this.printer = printer; }
    String run() { return printer.print("월간 보고서"); }
}
```

메서드마다 인터페이스를 하나씩 만들라는 말은 아니다. **함께 쓰이는 것은 함께 둔다.** 읽기만 하는 화면에는 조회 인터페이스만, 관리자 기능에는 수정까지 있는 것을 주는 정도로 시작한다.

## D: 의존 역전 원칙
> 중요한 업무 규칙이 DB나 메일 같은 세부 기술에 기대지 않게 한다. 둘 다 약속(인터페이스)에 기댄다.

**의존한다**는 것은 "저것이 바뀌면 나도 바뀔 수 있다"는 뜻이다. 보통은 주문 코드가 메일 코드를 부르니 주문이 메일에 기댄다. 가운데에 **주문 쪽이 정한 인터페이스**를 두면, 이제 메일 쪽이 그 약속에 맞춘다. 화살표 방향이 뒤집혀서 "역전"이다.

```mermaid
flowchart LR
    subgraph 뒤집기 전
        A[주문 규칙] --> B[메일 발송]
    end
    subgraph 뒤집은 뒤
        C[주문 규칙] --> I[알림 약속]
        D[메일 발송] -. 구현 .-> I
        E[문자 발송] -. 구현 .-> I
    end
```

**비유**: 벽의 콘센트 모양을 집이 정하고, 가전 회사가 거기에 맞춘다. 냉장고마다 벽을 새로 뚫지 않는다.

```java
// 어긴 코드: 주문 규칙이 메일 기술을 직접 만든다
class SmtpMail {
    void send(String text) { throw new IllegalStateException("메일 서버가 필요하다"); }
}

class OrderServiceBad {
    private final SmtpMail mail = new SmtpMail();   // 테스트할 때도 메일 서버가 필요하다
    void order() { mail.send("주문 완료"); }
}
```

```java
// 고친 코드: 필요한 약속을 주문 쪽이 정하고, 만든 것을 밖에서 받는다
interface Notifier { void send(String text); }

class OrderService {
    private final Notifier notifier;
    OrderService(Notifier notifier) { this.notifier = notifier; }
    void order() { notifier.send("주문 완료"); }
}
```

이제 테스트에서는 `new OrderService(sent::add)`처럼 목록에 담는 가짜를 넣으면 된다.

**비슷한 말 셋을 구분한다.**

| 말 | 뜻 |
|---|---|
| 의존 역전 (DIP) | 누가 누구의 약속에 맞추는가에 대한 **원칙** |
| 의존성 주입 (DI) | 필요한 것을 밖에서 넣어 주는 **방법**. 위의 생성자가 그것이다 |
| 제어의 역전 (IoC) | 만들고 부르는 흐름을 프레임워크가 맡는 것. [스프링](../Backend/스프링%20핵심.md)이 하는 일이다 |

인터페이스 없이 구체 클래스를 주입하면 DI이지만 DIP는 아니다. 그래도 괜찮은 경우가 많다.

## 모두 이어서 돌려 보기
위의 고친 코드를 한 파일(`SolidDemo.java`)에 모으고 아래를 더하면 실행된다. 리스코프 예시의 `Rectangle`, `Square`, `Client`도 넣는다. Java 17 이상이면 된다. `javac -encoding UTF-8 SolidDemo.java`로 컴파일한 뒤 `java SolidDemo`로 실행한다.

```java
class SolidDemo {
    public static void main(String[] args) {
        WorkTime t = new WorkTime(45);
        System.out.println(new PayCalculator().pay(t));                    // 350000
        System.out.println(new HourReport().print(t));                     // 근무 40시간
        System.out.println(new Checkout().total(20_000, 3, new Dawn()));   // 25300
        System.out.println(Client.resize(new Rectangle()));                // 20
        System.out.println(Client.resize(new Square()));                   // 16 (놀란다)
        System.out.println(new Sq(4).area());                              // 16
        System.out.println(new ReportService(new OldPrinter()).run());     // 인쇄: 월간 보고서

        java.util.List<String> sent = new java.util.ArrayList<>();
        new OrderService(sent::add).order();
        System.out.println(sent);                                          // [주문 완료]
    }
}
```

## 다섯 가지는 이어져 있다
- **I를 어기면 L도 어기기 쉽다.** 필요 없는 메서드를 억지로 구현하다가 예외를 던진다.
- **O는 L과 D가 받쳐 준다.** 약속에 기대고(D) 구현이 약속을 지켜야(L) 갈아 끼울 수 있다.
- **S가 출발점이다.** 무엇이 따로 바뀌는지 알아야 어디를 나눌지 정한다.

## 실무에서 자주 하는 실수
- **모든 클래스에 인터페이스를 만든다.** 구현이 하나뿐이고 바꿀 일도 없으면 파일만 늘어난다. 외부 서비스, 시각, 난수처럼 **테스트에서 바꾸고 싶은 곳**부터 만든다.
- **클래스를 너무 잘게 쪼갠다.** 기능 하나를 이해하려고 파일 열 개를 여는 것도 바꾸기 어려운 코드다.
- **원칙을 이유로 리뷰에서 다툰다.** "OCP 위반"보다 "배송 방법이 늘 때마다 세 파일을 고쳐야 한다"가 설득된다.
- **처음부터 완벽하게 나누려 한다.** 무엇이 바뀔지는 겪어 봐야 안다. 두 번째로 같은 곳을 고칠 때 나눠도 늦지 않다.

## 스스로 확인할 질문
1. `UserService`가 가입 규칙, 환영 메일의 문구, 엑셀 내려받기를 모두 맡고 있다. 어떤 원칙의 문제이고 어떻게 나누겠는가?
2. `ReadOnlyFile`이 `File`을 상속하고 `write`에서 예외를 던진다. 어떤 원칙들을 어겼는가?
3. 최근에 기능을 하나 더하면서 관계없어 보이는 파일을 몇 개나 고쳤는가?

<details>
<summary>해설 보기</summary>

1. 단일 책임(S)이다. 바꿔 달라는 사람이 다르다. 가입 규칙은 기획, 문구는 마케팅, 엑셀은 운영팀이다. 가입 규칙은 `UserService`에 남기고 문구와 엑셀을 따로 둔다. 메일을 보내는 부분은 약속(인터페이스) 뒤에 두면 D도 지킨다.
2. 리스코프 치환(L)이다. `File`을 받는 코드는 `write`가 된다고 믿는다. 원인은 읽기와 쓰기가 한 타입에 묶인 것, 곧 인터페이스 분리(I)다. `Readable`과 `Writable`로 나누면 둘 다 풀린다.
3. 고친 파일을 적고 "왜 함께 고쳐야 했나?"를 물어본다. 같은 조건문이 여러 곳에 있었다면 O, 한 클래스에 여러 팀의 규칙이 섞여 있었다면 S부터 본다. 한두 개뿐이었다면 지금 구조로 충분하다.

</details>

## 이어서 읽기
- [객체지향](객체지향.md)
- [디자인 패턴](디자인%20패턴.md)
- [읽기 좋은 코드](읽기%20좋은%20코드.md)
- [스프링 핵심](../Backend/스프링%20핵심.md)
- [계층과 아키텍처](계층과%20아키텍처.md)

## Reference
확인 날짜: 2026-12-27
- [Robert C. Martin - Solid Relevance](https://blog.cleancoder.com/uncle-bob/2020/10/18/Solid-Relevance.html)
- [Robert C. Martin - The Principles of OOD](http://butunclebob.com/ArticleS.UncleBob.PrinciplesOfOod)
- [Robert C. Martin - The Single Responsibility Principle](https://blog.cleancoder.com/uncle-bob/2014/05/08/SingleReponsibilityPrinciple.html)
- [Robert C. Martin - The Open Closed Principle](https://blog.cleancoder.com/uncle-bob/2014/05/12/TheOpenClosedPrinciple.html)
- [Liskov, Wing - A Behavioral Notion of Subtyping](https://www.cs.cmu.edu/~wing/publications/LiskovWing94.pdf)
- [Wikipedia - SOLID](https://en.wikipedia.org/wiki/SOLID) (이름의 유래)
