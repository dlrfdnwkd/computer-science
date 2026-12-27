# Python: 특징과 문법

> **한 줄 요약**: Python은 짧고 읽기 쉬운 언어다. 타입을 적지 않아도 돌아가서 빨리 만들 수 있지만, 잘못된 값은 **실행해 봐야** 드러난다.

## 어떤 언어인가
| 특징 | 뜻 | 덕분에 / 대신 |
|---|---|---|
| 동적 타입 | 변수에 타입이 정해져 있지 않다 | 짧고 빠르게 쓴다 / 오타를 실행할 때 안다 |
| 들여쓰기가 문법이다 | `{ }` 대신 공백 4칸 | 누가 써도 모양이 비슷하다 |
| 라이브러리가 많다 | 데이터, AI, 자동화 | 몇 줄로 많은 일을 한다 |
| 순수한 계산은 느린 편이다 | 바이트코드로 바꾼 뒤 해석하며 실행한다 | 무거운 계산은 C로 만든 NumPy 등에 맡긴다 |

**어디에 쓰나**: 데이터 분석, 머신러닝과 AI, 자동화 스크립트, 작은 웹 서버(FastAPI, Django).

**버전**: 2026년 12월 기준 최신은 3.15다. 버그 수정은 3.15와 3.14가 받고, 3.13은 보안 수정만 받는다. 이 문서의 예시는 3.13에서 실행했다.

## 실행하기
```python
name = "kim"
print(f"안녕, {name}")   # 안녕, kim
```

`hello.py`로 저장하고 `python hello.py`를 실행한다. 프로젝트마다 라이브러리를 따로 두려면 **가상 환경**을 만든다.

```bash
python -m venv .venv
source .venv/bin/activate      # 윈도 PowerShell은 .venv\Scripts\Activate.ps1
python -m pip install requests
```

## 문법

### 1. 변수와 타입
```python
count = 3                  # 정수. 크기 제한이 없다
ratio = 0.5
ok = True                  # 첫 글자가 대문자다
nothing = None             # 없음

print(7 / 2, 7 // 2, 7 % 2, 2 ** 10)   # 3.5 3 1 1024
print(-7 // 2)             # -4
print(2 ** 100)            # 1267650600228229401496703205376
print(type(count).__name__, isinstance(ratio, float))   # int True

a, b = 1, 2
a, b = b, a                # 바꾸기
print(a, b)                # 2 1
```

`//`는 **작은 쪽으로** 내린다. `-7 // 2`는 -4다. Java는 -3이다.

### 2. 글자열
```python
s = "a,b,c"
print(len(s), s.upper(), "-".join(s.split(",")))   # 5 A,B,C a-b-c
print(s[0], s[-1], s[2:], s[::-1])                 # a c b,c c,b,a
price = 5000
print(f"{price:,}원", f"{0.1234:.1%}")              # 5,000원 12.3%
print("b" in s)                                    # True
```

`s[시작:끝]`을 **슬라이스**라고 한다. 끝은 들어가지 않는다. 목록에도 똑같이 쓴다.

### 3. 조건과 반복
```python
score = 85
if score >= 90:
    print("A")
elif score >= 80:
    print("B")             # B
else:
    print("C")

for i in range(3):
    print(i, end=" ")
print()                    # 0 1 2
for i, x in enumerate(["가", "나"], start=1):
    print(i, x)
# 1 가
# 2 나

n = 0
while True:
    n += 1
    if n == 2:
        continue           # 이번만 건너뛴다
    if n > 3:
        break              # 반복을 끝낸다
    print(n, end=" ")
print()                    # 1 3

print("통과" if score > 60 else "탈락")   # 통과
print(bool([]), bool(""), bool(0), bool("0"))   # False False False True

match {"type": "click", "x": 10}:        # 모양으로 나누기 (3.10부터)
    case {"type": "click", "x": x}:
        print("클릭", x)                  # 클릭 10
    case _:
        print("모름")
```

비어 있는 것과 0은 조건에서 거짓이다. **"없음"과 "0"을 구분해야 하면** `if x is None:`으로 쓴다.

### 4. 담는 것 네 가지
| | 모양 | 특징 |
|---|---|---|
| 리스트 | `[1, 2]` | 순서가 있고 바꿀 수 있다 |
| 튜플 | `(1, 2)` | 바꿀 수 없다. 값 묶음을 돌려줄 때 |
| 딕셔너리 | `{"a": 1}` | 이름으로 찾는다. 넣은 순서를 기억한다 |
| 집합 | `{1, 2}` | 같은 값을 한 번만 |

```python
names = ["lee", "kim"]
names.append("park")
print(sorted(names), names[0])              # ['kim', 'lee', 'park'] lee

stock = {"사과": 3}
stock["사과"] += 2
print(stock["사과"], stock.get("배", 0))     # 5 0
for key, value in stock.items():
    print(key, value)                       # 사과 5

print(sorted({1, 2, 2} | {3}))              # [1, 2, 3]
first, *rest = [1, 2, 3]
print(first, rest)                          # 1 [2, 3]

a = [1, 2]
b = a                                       # 복사가 아니다
b.append(3)
print(a, a[:] is a)                         # [1, 2, 3] False
```

**컴프리헨션**은 목록을 만드는 짧은 문법이다.

```python
orders = [("kim", 3000), ("lee", 1000), ("kim", 500)]
print([amount for _, amount in orders if amount >= 1000])   # [3000, 1000]

total = {}
for user, amount in orders:
    total[user] = total.get(user, 0) + amount
print(total)                                                # {'kim': 3500, 'lee': 1000}
print(sum(amount for _, amount in orders))                  # 4500
```

두 줄이 넘어가거나 조건이 여러 개면 `for`로 푸는 편이 읽기 쉽다.

### 5. 함수
```python
def greet(name, title="", *, loud=False):   # * 뒤는 이름을 적어 넘긴다
    text = f"{title}{name}"
    return text.upper() if loud else text


print(greet("kim"), greet("lee", "Dr. "), greet("kim", loud=True))   # kim Dr. lee KIM


def total(*numbers, **options):             # 개수를 정하지 않고 받는다
    return sum(numbers), options


print(total(1, 2, 3, unit="원"))             # (6, {'unit': '원'})
print(sorted(["bbb", "a", "cc"], key=len))   # ['a', 'cc', 'bbb']
print(sorted([3, 1, 2], key=lambda n: -n))   # [3, 2, 1]
```

### 6. 가장 유명한 함정: 기본값
기본값은 함수를 **만들 때 한 번만** 만들어진다. 목록을 기본값으로 두면 부를 때마다 함께 쓴다.

```python
def bad(item, box=[]):
    box.append(item)
    return box


print(bad(1), bad(2))        # [1, 2] [1, 2]


def good(item, box=None):
    box = [] if box is None else box
    box.append(item)
    return box


print(good(1), good(2))      # [1] [2]
```

### 7. 클래스
```python
from dataclasses import dataclass


class Account:
    def __init__(self, owner):          # 만들 때 실행된다
        self.owner = owner
        self._balance = 0               # _는 "안에서만 쓰자"는 약속이다. 막지는 않는다

    def deposit(self, amount):
        if amount <= 0:
            raise ValueError("0보다 커야 한다")
        self._balance += amount

    @property
    def balance(self):                  # 괄호 없이 읽는다
        return self._balance


@dataclass(frozen=True)                 # 값을 담는 클래스. Java의 record와 비슷하다
class Point:
    x: int
    y: int


a = Account("kim")
a.deposit(1000)
print(a.balance)                        # 1000
print(Point(1, 2), Point(1, 2) == Point(1, 2))   # Point(x=1, y=2) True
```

`self`는 Java의 `this`다. 메서드의 첫 칸에 직접 적는다.

물려받을 때는 괄호에 부모를 적고, 부모의 것은 `super()`로 부른다.

```python
class Animal:
    def __init__(self, name):
        self.name = name

    def sound(self):
        return "..."


class Dog(Animal):
    def __init__(self, name, age):
        super().__init__(name)          # 부모의 준비를 먼저 한다
        self.age = age

    def sound(self):                    # 바꿔 만든다
        return "멍멍"


for pet in [Animal("이름 모를 동물"), Dog("초코", 3)]:
    print(pet.name, pet.sound())
# 이름 모를 동물 ...
# 초코 멍멍
```

`sound()`가 있기만 하면 물려받지 않은 객체도 똑같이 쓸 수 있다. 이것을 **덕 타이핑**이라고 한다.

### 8. 타입 힌트
적어도 **실행할 때는 검사하지 않는다.** mypy나 Pyright 같은 도구와 편집기가 읽는다.

```python
def find(users: dict[int, str], user_id: int) -> str | None:
    return users.get(user_id)


print(find({1: "kim"}, 1), find({1: "kim"}, 2))   # kim None


def double(n: int) -> int:
    return n * 2


print(double("ab"))          # abab
```

`int`라고 적었는데 글자열을 넣어도 돌아간다. 함께 고치는 코드라면 힌트를 적고 CI에서 검사 도구를 돌린다.

### 9. 오류와 파일
```python
import tempfile
from pathlib import Path


def to_int(text):
    try:
        return int(text)
    except ValueError as e:              # 예상한 오류만 잡는다
        return f"숫자가 아니다: {e}"


print(to_int("12"), to_int("x"))
# 12 숫자가 아니다: invalid literal for int() with base 10: 'x'

with tempfile.TemporaryDirectory() as folder:   # with를 벗어나면 알아서 정리한다
    path = Path(folder) / "memo.txt"
    path.write_text("첫 줄\n둘째 줄\n", encoding="utf-8")
    with open(path, encoding="utf-8") as f:
        for line in f:                          # 한 줄씩 읽어 메모리를 아낀다
            print(line.rstrip())
# 첫 줄
# 둘째 줄
```

3.14까지는 글자 인코딩을 적지 않으면 운영체제에 따라 달라진다. `encoding="utf-8"`을 적어 둔다.

### 10. 하나씩 만들어 내기
`yield`를 쓰면 한꺼번에 만들지 않고 필요할 때 하나씩 낸다. 큰 데이터를 다룰 때 메모리를 아낀다.

```python
def chunks(items, size):
    for i in range(0, len(items), size):
        yield items[i:i + size]


for part in chunks([1, 2, 3, 4, 5], 2):
    print(part)
# [1, 2]
# [3, 4]
# [5]
```

### 11. 동시에 실행하기
| 일의 종류 | 쓰는 것 |
|---|---|
| 기다리는 일이 아주 많다 (API, DB) | `asyncio` |
| 기다리는 일이 조금 있다 | `ThreadPoolExecutor` |
| 계산이 많다 | `ProcessPoolExecutor`, NumPy |

보통의 Python은 **GIL**이라는 잠금 때문에 한 번에 한 스레드만 Python 코드를 실행한다. 그래서 스레드를 늘려도 계산은 빨라지지 않는다. GIL 없는 빌드도 공식 지원되지만 따로 골라 설치해야 하고, 쓰는 라이브러리가 지원하는지 확인해야 한다.

`ProcessPoolExecutor`를 쓰는 코드는 `if __name__ == "__main__":` 안에서 시작한다(12절). 새 프로세스가 내 파일을 다시 불러올 수 있기 때문이다.

### 12. 파일 나누기
```python
import math
from collections import Counter

print(math.sqrt(16), Counter("banana").most_common(1))   # 4.0 [('a', 3)]

if __name__ == "__main__":     # 직접 실행했을 때만 돈다. import하면 돌지 않는다
    print("시작")               # 시작
```

이름은 함수와 변수를 `total_price`, 클래스를 `OrderService`, 상수를 `MAX_SIZE`로 쓴다.

## 실무에서 자주 하는 실수
- **파일 이름을 `random.py`, `json.py`로 짓는다.** 표준 라이브러리 대신 내 파일을 불러온다.
- **`is`로 값을 비교한다.** `is`는 같은 객체인지 본다. 값은 `==`, `None`은 `is None`이다.
- **`except:`로 모두 잡는다.** Ctrl+C까지 잡는다. 예상한 오류만 적는다.
- **반복하면서 목록에서 지운다.** 항목을 건너뛴다. 남길 것으로 새 목록을 만든다.
- **전체 PC에 라이브러리를 설치한다.** 프로젝트끼리 버전이 부딪힌다. 가상 환경을 쓰고 버전을 [잠근다](../Design/의존성%20관리.md).
- **모르는 `pickle` 파일을 연다.** 여는 것만으로 코드가 실행될 수 있다. 데이터는 JSON으로 주고받는다.

## 스스로 확인할 질문
1. `x = 0`일 때 `if not x:`와 `if x is None:`은 어떻게 다른가?
2. API 100개를 부르는 일과 이미지 100장을 줄이는 계산을 빠르게 하려고 한다. 각각 무엇을 쓰겠는가?
3. 타입 힌트를 적었는데 잘못된 값이 들어왔다. 왜 막지 못했고 어떻게 하면 되는가?

<details>
<summary>해설 보기</summary>

1. `if not x:`는 0도 거짓이라 실행되고, `if x is None:`은 실행되지 않는다. "할인율이 0%"와 "할인율을 정하지 않음"을 구분해야 한다면 뒤의 것을 쓴다.
2. API는 기다리는 일이므로 `asyncio`나 스레드로 여러 개를 함께 보낸다. 계산은 GIL 때문에 스레드로는 빨라지지 않으니 프로세스를 나눈다. 단, 이미지 라이브러리가 C 코드에서 GIL을 놓는다면 스레드로도 빨라질 수 있으니 재 본다.
3. 실행할 때는 힌트를 검사하지 않는다. 코드 안의 실수는 mypy나 Pyright를 CI에서 돌려 찾는다. 밖에서 온 값은 받는 곳에서 직접 확인하거나 Pydantic 같은 검증 라이브러리를 쓴다.

</details>

## 이어서 읽기
- [세 언어 비교](세%20언어%20비교.md)
- [프로세스와 스레드](../OS/프로세스와%20스레드.md)
- [의존성 관리](../Design/의존성%20관리.md)
- [임베딩과 RAG](../AI/임베딩과%20RAG.md)

## Reference
확인 날짜: 2026-12-27
- [Python Tutorial](https://docs.python.org/3/tutorial/index.html)
- [Python - 지원하는 버전](https://devguide.python.org/versions/)
- [What's New In Python 3.15](https://docs.python.org/3/whatsnew/3.15.html)
- [Python - typing](https://docs.python.org/3/library/typing.html)
- [Python - Free-threading](https://docs.python.org/3/howto/free-threading-python.html)
