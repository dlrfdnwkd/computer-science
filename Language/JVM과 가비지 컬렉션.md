# JVM과 가비지 컬렉션(GC)

> **한 줄 요약**: JVM은 아무도 가리키지 않는 객체를 알아서 치운다. 하지만 치우는 동안 앱이 잠깐 멈출 수 있고, 계속 가리키고 있는 객체는 치우지 못한다.

## 왜 필요한가
평소 50ms이던 응답이 가끔 1초로 튄다. 메모리가 조금씩 늘다가 며칠 뒤 서버가 죽는다. 둘 다 GC와 관련이 있을 수 있고, 코드만 봐서는 보이지 않는다.

## 핵심 개념

### 자바 코드가 실행되는 과정
```mermaid
flowchart LR
    A[.java] -->|javac| B[.class<br>바이트코드] --> C[JVM이 읽어 실행] --> D[자주 쓰는 부분은<br>기계어로 컴파일 JIT]
```
JIT 때문에 서버는 막 켰을 때보다 조금 지난 뒤가 빠르다. 배포 직후 첫 요청들이 느린 이유 중 하나다.

### 무엇을 치우나
실행 중인 코드에서 출발해 **참조를 따라갔을 때 닿을 수 없는 객체**가 쓰레기다.

대부분의 객체는 금방 버려진다. 그래서 힙을 나눠 관리한다.

| 영역 | 담는 것 | 치우는 빈도 |
|---|---|---|
| Young | 새로 만든 객체 | 자주, 보통 짧게 |
| Old | 오래 살아남은 객체 | 드물게, 더 많은 일을 한다 |

모든 스레드를 멈추고 하는 구간을 **Stop-the-world**라고 한다. GC를 고르고 조정하는 일은 대부분 이 멈춤과 처리량 사이의 균형 문제다.

### 어떤 GC를 쓰나
| GC | 특징 |
|---|---|
| Serial | 스레드 하나로 치운다. 작은 앱용 |
| Parallel | 여러 스레드로 치운다. 멈춤보다 전체 처리량이 중요할 때 |
| **G1** | 힙을 작은 구역으로 나눠 목표 멈춤 시간에 맞추려 한다. 보통 서버의 기본값 |
| ZGC | 대부분의 일을 앱과 동시에 해서 멈춤을 매우 짧게 만든다 |

JDK 26까지는 CPU나 메모리가 작은 환경(작은 컨테이너 등)에서 Serial이 기본으로 선택될 수 있다. JDK 27부터는 어디서나 G1이 기본이다. **대부분은 기본값으로 시작하고, 재 본 뒤에 바꾼다.**

### 메모리 설정
최대 힙의 기본값은 실제 메모리(컨테이너라면 그 제한)의 1/4이다. 컨테이너에 2GB를 줘도 힙은 512MB쯤만 쓴다.

```bash
java -XX:MaxRAMPercentage=70 \
     -XX:+HeapDumpOnOutOfMemoryError -XX:HeapDumpPath=/dumps \
     -Xlog:gc \
     -jar app.jar
```
힙 밖에서도 메모리를 쓰므로 100%로 두지 않는다. 70은 출발점일 뿐이니 실제 사용량을 보고 정한다. 힙 덤프에는 비밀번호나 개인정보가 그대로 들어 있을 수 있으니 접근을 제한한다.

### 메모리 누수 찾기
GC가 있어도 **참조가 남아 있으면** 누수가 생긴다.

1. GC가 끝난 뒤에도 남는 메모리가 계속 늘어나는지 그래프로 본다.
2. 힙 덤프를 떠서 가장 많이 차지하는 객체를 찾는다.
3. 그 객체를 **누가 가리키고 있는지** 따라간다. 흔한 범인은 `static` 컬렉션, 만료 없는 캐시, 지우지 않은 `ThreadLocal`이다.

## 실무에서 자주 하는 실수
- **`System.gc()`를 직접 부른다.** 전체를 치우느라 오히려 길게 멈출 수 있다.
- **인터넷에서 본 옵션을 그대로 붙인다.** 버전과 상황이 다르면 해가 된다. 이유를 설명할 수 없는 옵션은 뺀다.
- **힙만 키운다.** 누수라면 죽는 시간을 늦출 뿐이다.
- **느리면 GC부터 의심한다.** GC 로그로 멈춘 시간을 먼저 확인한다. 느린 쿼리인 경우가 더 많다.

## 스스로 확인할 질문
1. 컨테이너 메모리를 두 배로 늘렸는데 `OutOfMemoryError`가 그대로다. 무엇을 확인하겠는가?
2. GC가 있는데 왜 `static Map`에서 누수가 생기는가?
3. 우리 서비스는 어떤 GC를 쓰고 있고, 멈춘 시간을 볼 수 있는가?

## 이어서 읽기
- [컨테이너와 배포](../Backend/컨테이너와%20배포.md)
- [관측성](../Backend/관측성.md)

## Reference
확인 날짜: 2026-12-26
- [Java SE 25 - HotSpot GC Tuning Guide](https://docs.oracle.com/en/java/javase/25/gctuning/introduction-garbage-collection-tuning.html)
- [Java SE 25 - Ergonomics (기본값)](https://docs.oracle.com/en/java/javase/25/gctuning/ergonomics.html)
- [Java SE 25 - java 명령 옵션](https://docs.oracle.com/en/java/javase/25/docs/specs/man/java.html)
- [JEP 523 - Make G1 the Default Garbage Collector in All Environments](https://openjdk.org/jeps/523)
