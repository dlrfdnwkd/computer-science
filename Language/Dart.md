# Dart

> **한 줄 요약**: Dart는 Google이 만든 언어로, 대부분 **Flutter**로 앱을 만들려고 배운다. 코드 하나로 Android, iOS, 웹, PC 앱을 만든다. 문법은 Java와 JavaScript 사이쯤이다.

## 왜 필요한가
적은 인원으로 Android와 iOS 앱을 함께 내야 할 때 Flutter가 좋은 후보다. 고친 코드가 실행 중인 화면에 바로 보이는 **핫 리로드**도 큰 장점이다. 언어 자체는 하루면 읽을 수 있을 만큼 익숙한 모양이다.

## 핵심 개념

### 1. 기본 문법
```dart
int total(List<int> prices, {int delivery = 0}) =>      // { }는 이름으로 넘기는 값
    prices.fold(0, (sum, p) => sum + p) + delivery;

void main() {
  var name = '사과';                  // 타입은 알아서 정한다
  final count = 3;                    // 한 번만 넣는다
  const tax = 0.1;                    // 컴파일할 때 정해진 값
  print('$name $count개 ${tax * 100}%');      // 사과 3개 10.0%
  print(total([100, 200], delivery: 50));     // 350

  final cheap = true;
  final menu = ['밥', if (cheap) '김치', for (final s in ['국', '찌개']) '$s 1인분'];
  print(menu);                        // [밥, 김치, 국 1인분, 찌개 1인분]
}
```

목록 안에 `if`와 `for`를 쓸 수 있다. Flutter에서 "로그인했으면 이 버튼도 보여 준다"를 쓸 때 편하다.

### 2. null 안전
```dart
String? find(int id) => id == 1 ? '민수' : null;

void main() {
  String name = find(1) ?? '손님';
  print(name);                        // 민수
  print(find(2)?.length);             // null

  final who = find(1);
  if (who != null) print(who.length); // 2
}
```

`String`에는 null을 넣을 수 없고 `String?`에만 넣을 수 있다. 확인한 뒤에는 `String`으로 다뤄진다. `!`는 "null이 아니라고 내가 장담한다"는 뜻이고, 틀리면 예외가 난다.

### 3. 클래스
```dart
class Item {
  final String name;
  final int price;
  const Item(this.name, {required this.price});        // 받자마자 필드에 넣는다
  Item.free(String name) : this(name, price: 0);       // 이름 붙은 생성자

  Item copyWith({int? price}) => Item(name, price: price ?? this.price);

  @override
  String toString() => '$name $price원';
}

mixin Loud {
  String shout(String s) => '$s!!';
}
class Seller with Loud {}                              // 상속 없이 기능을 섞는다

void main() {
  const a = Item('책', price: 12000);
  print(a);                                            // 책 12000원
  print(a.copyWith(price: 9000));                      // 책 9000원
  print(Item.free('엽서'));                             // 엽서 0원
  print(Seller().shout('할인'));                        // 할인!!
}
```

### 4. 봉인 클래스와 패턴
```dart
sealed class Result {}
class Ok extends Result { final int value; Ok(this.value); }
class Fail extends Result { final String why; Fail(this.why); }

String show(Result r) => switch (r) {      // 빠진 경우가 있으면 컴파일 오류
  Ok(:final value) when value > 100 => '많음 $value',
  Ok(:final value) => '성공 $value',
  Fail(:final why) => '실패: $why',
};

(int, String) pair() => (1, '첫째');       // 레코드: 값 여러 개 돌려주기

void main() {
  print(show(Ok(5)));                      // 성공 5
  print(show(Ok(500)));                    // 많음 500
  print(show(Fail('통신 오류')));           // 실패: 통신 오류
  final (n, label) = pair();
  print('$n $label');                      // 1 첫째
}
```

### 5. Future와 Stream
[JavaScript의 이벤트 루프](비동기와%20이벤트%20루프.md)와 비슷하다. 한 번 올 값은 `Future`, 여러 번 올 값은 `Stream`이다.

```dart
Future<String> load(String name) async {
  await Future.delayed(const Duration(milliseconds: 50));
  return name;
}

Stream<int> countdown(int from) async* {
  for (var i = from; i > 0; i--) yield i;
}

Future<void> main() async {
  print(await Future.wait([load('주문'), load('쿠폰')]));      // [주문, 쿠폰]
  await for (final n in countdown(3)) {
    print('남은 $n');
    // 남은 3
    // 남은 2
    // 남은 1
  }
}
```

기다리는 일은 `async`로 충분하지만, **오래 계산하는 일**은 화면을 멈춘다. `Isolate.run`으로 다른 곳에서 돌린다(웹에서는 쓸 수 없다).

### 6. Flutter 맛보기
화면을 이루는 모든 것이 **위젯**이다. [React](React.md)처럼 "상태가 이러면 화면은 이렇다"를 적는다. (이 예시는 실행하지 못했다. 위의 예시들은 실행했다.)

```dart
class CounterPage extends StatefulWidget {
  const CounterPage({super.key});
  @override
  State<CounterPage> createState() => _CounterPageState();
}

class _CounterPageState extends State<CounterPage> {
  int count = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(child: Text('$count번')),
        floatingActionButton: FloatingActionButton(
          onPressed: () => setState(() => count++),      // 바꾸고 다시 그리게 한다
          child: const Icon(Icons.add),
        ),
      );
}
```

React Native가 각 운영체제의 버튼을 쓰는 것과 달리, Flutter는 **화면을 직접 그린다.** 그래서 어디서나 모양이 같다. 출시할 때 앱은 기계어로, 웹은 JavaScript나 WebAssembly로 컴파일한다.

## 실무에서 자주 하는 실수
- **`await` 뒤에 화면이 이미 닫혔는데 `setState`를 부른다.** `if (!mounted) return;`으로 확인한다.
- **`build` 안에서 서버를 부른다.** 다시 그릴 때마다 요청이 나간다. `initState`나 상태 관리 도구로 옮긴다.
- **`dynamic`을 여기저기 쓴다.** 타입 검사가 꺼져 실행 중에야 틀린 것을 안다.
- **비밀 열쇠를 앱에 넣는다.** 설치된 앱은 풀어 볼 수 있다. 서버에 둔다.

## 스스로 확인할 질문
1. `final`과 `const`는 무엇이 다른가?
2. `find(2)!.length`를 실행하면 어떻게 되는가?
3. 큰 JSON을 읽을 때 스크롤이 끊긴다. `async`를 붙였는데 왜 그런가?

<details>
<summary>해설 보기</summary>

1. `final`은 실행 중에 한 번 정해진다(지금 시각도 된다). `const`는 컴파일할 때 이미 정해져 있어야 한다. 같은 `const`는 하나를 나눠 쓴다.
2. null이라 예외가 난다. `?.`와 `??`로 없는 경우를 다룬다.
3. `async`는 기다리는 일을 나눌 뿐, 계산은 같은 스레드에서 한다. 풀어내는 계산을 `Isolate.run`으로 옮긴다.

</details>

## 이어서 읽기
- [React](React.md)
- [Kotlin](Kotlin.md)
- [Swift](Swift.md)

## Reference
확인 날짜: 2026-12-27 (예시는 Dart 3.9에서 실행)
- [Dart - Sound null safety](https://dart.dev/null-safety)
- [Dart - Changelog (확인한 버전 3.14)](https://dart.dev/changelog)
- [Flutter - Architectural overview](https://docs.flutter.dev/resources/architectural-overview)
