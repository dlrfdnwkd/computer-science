# C

> **한 줄 요약**: C는 메모리를 직접 다루는 작은 언어다. 운영체제, DB, 다른 언어의 실행기가 C로 만들어졌다. 빠르고 단순하지만, **실수를 언어가 막아 주지 않는다.**

## 왜 필요한가
Java나 Python만 쓰더라도 그 바닥에는 C가 있다. 리눅스, PostgreSQL, Redis, CPython이 C로 쓰였다. C를 알면 "객체를 만들면 메모리에서 무슨 일이 생기나", "왜 배열은 빠른가"가 보인다. 센서나 기계를 움직이는 작은 장치에서는 지금도 주로 쓰는 언어다.

## 핵심 개념

### 실행까지
```mermaid
flowchart LR
    A[main.c] --> B[컴파일<br>기계어로 번역] --> C[링크<br>라이브러리와 잇기] --> D[실행 파일]
```

```bash
gcc -std=c23 -Wall -Wextra -g -fsanitize=address,undefined main.c -o app && ./app
```

`-std=c23`은 GCC 14 이상에서 쓴다. PC에 컴파일러가 없다면 [Compiler Explorer](https://godbolt.org/)에서 바로 돌려 볼 수 있다. `-Wall -Wextra`는 의심스러운 코드를 알려 주고, `-fsanitize`는 잘못된 메모리 접근을 **실행 중에** 잡아 준다. 배울 때는 늘 켠다.

### 1. 기본 문법
```c
#include <stdio.h>

int add(int a, int b) { return a + b; }

int main(void) {
    int count = 3;
    double price = 1.5;
    char grade = 'A';
    printf("%d %.1f %c\n", count, price, grade);      // 3 1.5 A
    printf("%d\n", add(2, 3));                        // 5
    printf("%d %.2f\n", 7 / 2, 7 / 2.0);              // 3 3.50

    for (int i = 0; i < 3; i++) {
        if (i == 1) continue;
        printf("i=%d\n", i);
        // i=0
        // i=2
    }
    return 0;                                         // 0은 "잘 끝났다"
}
```

`printf`의 `%d`는 정수, `%f`는 실수, `%s`는 글자열이다. 모양과 값이 맞지 않으면 엉뚱한 값이 나온다.

### 2. 포인터: 주소를 담는 변수
메모리는 번호가 붙은 사물함이다. **포인터는 사물함 번호를 적은 쪽지**다. `&`는 번호를 알아내고 `*`는 그 사물함을 연다.

C는 함수에 값을 **복사해서** 넘긴다. 원래 값을 바꾸려면 번호를 넘긴다.

```c
#include <stdio.h>

void wrong(int a, int b) { int t = a; a = b; b = t; }          // 복사본만 바뀐다
void swap(int *a, int *b) { int t = *a; *a = *b; *b = t; }     // 사물함 안을 바꾼다

int main(void) {
    int x = 1, y = 2;
    wrong(x, y);
    printf("%d %d\n", x, y);      // 1 2
    swap(&x, &y);
    printf("%d %d\n", x, y);      // 2 1
    return 0;
}
```

아무것도 가리키지 않을 때는 `NULL`(C23부터는 `nullptr`)을 넣는다. 그 상태로 `*`를 쓰면 프로그램이 죽을 수 있다.

### 3. 배열과 글자열
```c
#include <stdio.h>
#include <string.h>

int sum(const int *a, size_t n) {            // 배열을 넘기면 길이는 따라가지 않는다
    int total = 0;
    for (size_t i = 0; i < n; i++) total += a[i];
    return total;
}

int main(void) {
    int scores[] = {90, 80, 70};
    size_t n = sizeof scores / sizeof scores[0];
    printf("%zu %d\n", n, sum(scores, n));                       // 3 240

    char name[] = "kim";
    printf("%zu %zu\n", strlen(name), sizeof name);              // 3 4

    char small[4];
    snprintf(small, sizeof small, "%s", "abcdef");               // 넘치지 않게 자른다. gcc는 잘린다고 경고해 준다
    printf("%s\n", small);                                       // abc
    return 0;
}
```

글자열은 끝에 `'\0'`이 붙은 글자 배열이다. 그래서 `kim`은 4칸이다. 칸 밖에 쓰면 **옆 메모리를 덮어쓴다.** 이것이 오랫동안 보안 사고의 큰 원인이었던 버퍼 오버플로다. `gets`는 표준에서 없어졌고, `strcpy`보다 크기를 함께 받는 `snprintf`를 쓴다.

### 4. 구조체와 메모리 빌리기
크기를 미리 모르면 실행 중에 빌린다. 도서관과 같다. **빌렸으면 한 번만 반납한다.**

```c
#include <stdio.h>
#include <stdlib.h>

typedef struct { int id; double price; } Item;

int main(void) {
    size_t n = 3;
    Item *items = malloc(n * sizeof *items);       // 개수 × 하나의 크기
    if (items == NULL) return 1;                   // 못 빌릴 수도 있다

    for (size_t i = 0; i < n; i++) items[i] = (Item){ .id = (int)i + 1, .price = 1000.0 * (i + 1) };
    printf("%d %.0f\n", items[2].id, items[2].price);      // 3 3000

    free(items);
    items = NULL;                                  // 반납한 쪽지를 버린다
    return 0;
}
```

| 실수 | 이름 | 결과 |
|---|---|---|
| 반납하지 않음 | 메모리 누수 | 오래 켜 두면 메모리가 바닥난다 |
| 반납한 뒤 씀 | use-after-free | 엉뚱한 값, 보안 구멍 |
| 두 번 반납함 | double free | 죽거나 메모리가 망가진다 |
| 작게 빌림 | 버퍼 오버플로 | 옆 데이터를 덮어쓴다 |

### 5. 정의되지 않은 동작
C에는 "이렇게 하면 어떻게 될지 정하지 않는다"가 있다. 배열 밖 읽기, 초기화하지 않은 변수 읽기, `int`가 넘치는 덧셈이 그렇다. 우연히 잘 돌다가 **최적화를 켜면 깨진다.** "내 PC에서는 됐다"가 아무 뜻이 없는 까닭이다.

## 실무에서 자주 하는 실수
- **`malloc(6)`처럼 개수만 적는다.** `int` 6개는 보통 24바이트다. `n * sizeof *p`로 쓴다.
- **함수 안 배열의 주소를 돌려준다.** 함수가 끝나면 사라지는 자리다.
- **경고를 무시한다.** C의 경고는 대부분 진짜 버그다.
- **누가 반납하는지 정하지 않는다.** 함수 설명에 "부른 쪽이 `free`한다"를 적는다.

## 스스로 확인할 질문
1. `void f(int a[10])` 안에서 `sizeof a`는 배열의 크기인가?
2. `char s[5]`에 "hello"를 담을 수 있는가?
3. 새 웹 서비스를 C로 만들자는 의견에 어떻게 답하겠는가?

<details>
<summary>해설 보기</summary>

1. 아니다. 매개변수의 배열은 포인터가 되므로 포인터의 크기(보통 8)다. 길이를 따로 넘긴다.
2. 담을 수 없다. 끝 표시 `'\0'`까지 6칸이 필요하다.
3. 대부분 맞지 않다. 웹 서비스는 네트워크와 DB를 기다리는 시간이 길어 C의 빠르기가 드러나지 않고, 메모리 실수의 위험만 커진다. 장치를 직접 다루거나 아주 작은 메모리에서 돌 때 쓴다.

</details>

## 이어서 읽기
- [C++](C++.md)
- [Rust](Rust.md)
- [Zig](Zig.md)
- [메모리와 가상 메모리](../OS/메모리와%20가상%20메모리.md)
- [배열과 연결 리스트, 스택과 큐](../Data-structure/배열과%20연결%20리스트,%20스택과%20큐.md)

## Reference
확인 날짜: 2026-12-27
- [cppreference - C](https://en.cppreference.com/c)
- [cppreference - C23](https://en.cppreference.com/c/23)
- [GCC - Instrumentation Options (-fsanitize)](https://gcc.gnu.org/onlinedocs/gcc/Instrumentation-Options.html)
