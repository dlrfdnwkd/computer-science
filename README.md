# computer-science

**배운 것을 기록하고, 앞으로 배울 것을 적어 두는 저장소**입니다.

저장소는 2021년 5월 선택 정렬 한 편으로 시작했습니다. 읽은 것을 그대로 옮기지 않고 쉬운 말과, 되도록 실행해 확인한 예시로 다시 정리합니다. 정리했다고 다 아는 것은 아니어서, 문서 끝의 질문에 답해 보며 계속 고쳐 나갑니다.

**[배워 온 길](#배워-온-길)** · **[앞으로 배울 것](#앞으로-배울-것)** · **[정리한 것](#정리한-것)** · **[읽는 순서](#읽는-순서)** · **[문제로 찾기](#지금-겪는-문제로-찾기)**

<br>

## 배워 온 길
| 때 | 기록한 것 |
|---|---|
| 2019년 | 카메라 두 대로 차종과 번호판 알아보기. 세 명이 함께 만들며 YOLO v3와 OpenCV를 다룸([Team_MLD](https://github.com/dlrfdnwkd/Team_MLD)) |
| 2021년 | 정렬 알고리즘 여섯 가지, OSI 7계층, HTTP와 HTTPS, Web Server와 WAS, HTML |
| 2022년 | JavaScript 호이스팅 |
| 2023년~ | [프로그래머스 문제 풀이](Algorithm/Problems/README.md) |
| 2026년 | 백엔드, 데이터베이스, 스프링, Docker와 쿠버네티스, AI, 여러 언어. 일하며 만난 기술(MyBatis, 엑셀, DB마다 다른 SQL, 옛 화면, Jenkins, PowerShell) |

<br>

## 앞으로 배울 것
정리한 것은 [정리한 것](#정리한-것)으로 옮기고, 직접 해 본 것은 체크해 둡니다.

**직접 해 보기**: 글로만 정리한 것을 손으로 익힌다
- [ ] 작은 서비스 하나를 Docker로 묶어 실제로 배포하기
- [ ] 내 PC의 쿠버네티스(kind 등)에 올리고, 일부러 죽여 보며 복구 지켜보기
- [ ] AI 기능 하나를 만들고 시험지로 점수 재기
- [ ] 부하를 걸어 병목을 찾고 고친 기록 남기기

**AI**
- [x] 이미지 인식 모델 직접 돌려 보기 - YOLO v3([Team_MLD](https://github.com/dlrfdnwkd/Team_MLD))
- [ ] 작은 언어 모델(LLM)을 내 PC에서 돌리고 크기별로 견준 기록 남기기

<br>

## 정리한 것
문서는 대개 한 줄 요약 → 왜 필요한가 → 핵심 개념 → 자주 하는 실수 → 스스로 확인할 질문의 순서입니다.

### 1. 컴퓨터 과학의 바탕
#### 자료구조
코드가 느려지는 이유를 미리 알아채는 기본기.

1. [시간복잡도와 자료구조 선택](Data-structure/%EC%8B%9C%EA%B0%84%EB%B3%B5%EC%9E%A1%EB%8F%84%EC%99%80%20%EC%9E%90%EB%A3%8C%EA%B5%AC%EC%A1%B0%20%EC%84%A0%ED%83%9D.md) - 무엇을 언제 쓸지 고르기
2. [배열과 연결 리스트, 스택과 큐](Data-structure/%EB%B0%B0%EC%97%B4%EA%B3%BC%20%EC%97%B0%EA%B2%B0%20%EB%A6%AC%EC%8A%A4%ED%8A%B8,%20%EC%8A%A4%ED%83%9D%EA%B3%BC%20%ED%81%90.md) - 모든 자료구조의 바탕
3. [해시 테이블](Data-structure/%ED%95%B4%EC%8B%9C%20%ED%85%8C%EC%9D%B4%EB%B8%94.md) - HashMap이 동작하는 방식
4. [트리와 힙](Data-structure/%ED%8A%B8%EB%A6%AC%EC%99%80%20%ED%9E%99.md) - 순서와 범위, 가장 급한 것 하나
5. [트라이와 유니온 파인드](Data-structure/%ED%8A%B8%EB%9D%BC%EC%9D%B4%EC%99%80%20%EC%9C%A0%EB%8B%88%EC%98%A8%20%ED%8C%8C%EC%9D%B8%EB%93%9C.md) - 앞 글자로 찾기, 같은 묶음인지 묻기
6. [LRU 캐시와 블룸 필터](Data-structure/LRU%20%EC%BA%90%EC%8B%9C%EC%99%80%20%EB%B8%94%EB%A3%B8%20%ED%95%84%ED%84%B0.md) - 오래된 것 버리기, 확실히 없는 것 거르기
7. [비트 연산](Data-structure/%EB%B9%84%ED%8A%B8%20%EC%97%B0%EC%82%B0.md) - 권한 표시와 네트워크 주소의 속

#### 알고리즘
정렬은 이 저장소에서 가장 먼저 쓴 글이다.

- [선택 정렬(Selection Sort)](Algorithm/Sorting-algorithm/%EC%84%A0%ED%83%9D%20%EC%A0%95%EB%A0%AC%28Selection%20Sort%29.md)
- [삽입 정렬(Insertion Sort)](Algorithm/Sorting-algorithm/%EC%82%BD%EC%9E%85%20%EC%A0%95%EB%A0%AC%28Insertion%20Sort%29.md)
- [버블 정렬(Bubble Sort)](Algorithm/Sorting-algorithm/%EB%B2%84%EB%B8%94%20%EC%A0%95%EB%A0%AC%28Bubble%20Sort%29.md)
- [퀵 정렬(Quick Sort)](Algorithm/Sorting-algorithm/%ED%80%B5%20%EC%A0%95%EB%A0%AC%28Quick%20Sort%29.md)
- [힙 정렬(Heap Sort)](Algorithm/Sorting-algorithm/%ED%9E%99%20%EC%A0%95%EB%A0%AC%28Heap%20Sort%29.md)
- [합병 정렬(Merge Sort)](Algorithm/Sorting-algorithm/%ED%95%A9%EB%B3%91%20%EC%A0%95%EB%A0%AC%28Merge%20Sort%29.md)
- [탐색 알고리즘](Algorithm/%ED%83%90%EC%83%89%20%EC%95%8C%EA%B3%A0%EB%A6%AC%EC%A6%98.md) - 이진 탐색, BFS, DFS
- [재귀와 동적 계획법](Algorithm/%EC%9E%AC%EA%B7%80%EC%99%80%20%EB%8F%99%EC%A0%81%20%EA%B3%84%ED%9A%8D%EB%B2%95.md) - 작게 나누고 기억하기
- [백트래킹과 그리디](Algorithm/%EB%B0%B1%ED%8A%B8%EB%9E%98%ED%82%B9%EA%B3%BC%20%EA%B7%B8%EB%A6%AC%EB%94%94.md) - 되돌아가며 찾기, 한 번에 고르기
- [구간을 다루는 방법](Algorithm/%EA%B5%AC%EA%B0%84%EC%9D%84%20%EB%8B%A4%EB%A3%A8%EB%8A%94%20%EB%B0%A9%EB%B2%95.md) - 누적합, 슬라이딩 윈도우, 두 포인터
- [그래프와 최단 경로](Algorithm/%EA%B7%B8%EB%9E%98%ED%94%84%EC%99%80%20%EC%B5%9C%EB%8B%A8%20%EA%B2%BD%EB%A1%9C.md) - 다익스트라, 위상 정렬
- [문자열 찾기와 정규식](Algorithm/%EB%AC%B8%EC%9E%90%EC%97%B4%20%EC%B0%BE%EA%B8%B0%EC%99%80%20%EC%A0%95%EA%B7%9C%EC%8B%9D.md) - KMP, 그리고 서버를 멈추는 정규식
- [문제 풀이](Algorithm/Problems/README.md) - 프로그래머스 문제와 풀이

#### 운영체제
서버가 느리거나 멈추는 이유를 설명해 주는 바탕.

1. [프로세스와 스레드](OS/%ED%94%84%EB%A1%9C%EC%84%B8%EC%8A%A4%EC%99%80%20%EC%8A%A4%EB%A0%88%EB%93%9C.md) - 스레드를 늘리면 왜 빨라지지 않을까
2. [동기화와 교착상태](OS/%EB%8F%99%EA%B8%B0%ED%99%94%EC%99%80%20%EA%B5%90%EC%B0%A9%EC%83%81%ED%83%9C.md) - 동시에 바꿔도 안전하게
3. [메모리와 가상 메모리](OS/%EB%A9%94%EB%AA%A8%EB%A6%AC%EC%99%80%20%EA%B0%80%EC%83%81%20%EB%A9%94%EB%AA%A8%EB%A6%AC.md) - 메모리가 모자라면 생기는 일
4. [리눅스 기본](OS/%EB%A6%AC%EB%88%85%EC%8A%A4%20%EA%B8%B0%EB%B3%B8.md) - 파일, 권한, 프로세스, 셸
5. [파일과 입출력](OS/%ED%8C%8C%EC%9D%BC%EA%B3%BC%20%EC%9E%85%EC%B6%9C%EB%A0%A5.md) - 저장했다는 말의 뜻
6. [컴퓨터 구조](OS/%EC%BB%B4%ED%93%A8%ED%84%B0%20%EA%B5%AC%EC%A1%B0.md) - CPU 캐시가 속도를 바꾸는 까닭
7. [CPU 스케줄링](OS/CPU%20%EC%8A%A4%EC%BC%80%EC%A4%84%EB%A7%81.md) - 누구를 얼마나 돌릴지 정하기

#### 네트워크와 웹
요청 하나가 오가는 길.

1. [브라우저에 주소를 입력하면](Network/%EB%B8%8C%EB%9D%BC%EC%9A%B0%EC%A0%80%EC%97%90%20%EC%A3%BC%EC%86%8C%EB%A5%BC%20%EC%9E%85%EB%A0%A5%ED%95%98%EB%A9%B4.md) - 화면이 뜨기까지의 모든 단계
2. [HTTP 핵심](Network/HTTP%20%ED%95%B5%EC%8B%AC.md) - 메서드, 상태 코드, 캐시
3. [HTTP/3와 QUIC](Network/HTTP3%EC%99%80%20QUIC.md) - 하나가 빠져도 나머지는 기다리지 않는 통신
4. [HTTP vs HTTPS](Network/HTTP%20vs%20HTTPS.md) - 암호화가 더하는 것
5. [TCP와 UDP](Network/TCP%EC%99%80%20UDP.md) - 확실하게, 또는 빠르게
6. [OSI 7계층](Network/OSI%207%EA%B3%84%EC%B8%B5.md) - 통신을 층으로 나눠 보기
7. [IP와 클라우드 네트워크](Network/IP%EC%99%80%20%ED%81%B4%EB%9D%BC%EC%9A%B0%EB%93%9C%20%EB%84%A4%ED%8A%B8%EC%9B%8C%ED%81%AC.md) - 주소, 서브넷, 방화벽
8. [실시간 통신](Network/%EC%8B%A4%EC%8B%9C%EA%B0%84%20%ED%86%B5%EC%8B%A0.md) - 폴링, SSE, 웹소켓
9. [Web Server vs WAS](Web/Web%20Server%20vs%20WAS.md) - 정적인 파일과 동적인 처리
10. [웹 보안](Web/%EC%9B%B9%20%EB%B3%B4%EC%95%88.md) - XSS, CSRF, 인젝션
11. [암호화 기초](Web/%EC%95%94%ED%98%B8%ED%99%94%20%EA%B8%B0%EC%B4%88.md) - 해시, 암호화, 서명 구분하기

#### 수학
개발에 바로 쓰는 만큼만.

- [확률과 통계](Math/%ED%99%95%EB%A5%A0%EA%B3%BC%20%ED%86%B5%EA%B3%84.md) - 우연에 속지 않고 차이를 말하는 법

<br>

### 2. 언어
특징과 문법을 실행해 볼 수 있는 예시로 정리했습니다. 예시의 `//`나 `#` 뒤에 적힌 것이 실제 출력입니다.

#### 언어 전체를 보는 글
무엇부터 볼지 모르겠다면 첫 번째 글부터.

- [JavaScript, jQuery, React, Laravel은 무엇이 다른가](Language/%EC%96%B8%EC%96%B4%EC%99%80%20%EB%9D%BC%EC%9D%B4%EB%B8%8C%EB%9F%AC%EB%A6%AC%EC%99%80%20%ED%94%84%EB%A0%88%EC%9E%84%EC%9B%8C%ED%81%AC.md) - 언어, 라이브러리, 프레임워크를 가르는 기준
- [웹 기술 이름 사전](Language/%EC%9B%B9%20%EA%B8%B0%EC%88%A0%20%EC%9D%B4%EB%A6%84%20%EC%82%AC%EC%A0%84.md) - Vue, Next.js, Vite, Django… 이름의 정체
- [언어 고르기](Language/%EC%96%B8%EC%96%B4%20%EA%B3%A0%EB%A5%B4%EA%B8%B0.md) - 만들 것으로 고르기, 언어끼리 견주기
- [세 언어 비교](Language/%EC%84%B8%20%EC%96%B8%EC%96%B4%20%EB%B9%84%EA%B5%90.md) - 같은 문제를 세 언어로, 문법 대응표, 헷갈리는 곳
- [비동기와 이벤트 루프](Language/%EB%B9%84%EB%8F%99%EA%B8%B0%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8%20%EB%A3%A8%ED%94%84.md) - 기다리는 동안 다른 일 하기
- [문자와 숫자와 시간](Language/%EB%AC%B8%EC%9E%90%EC%99%80%20%EC%88%AB%EC%9E%90%EC%99%80%20%EC%8B%9C%EA%B0%84.md) - 글자, 돈, 시각에서 틀리지 않기
- [컴파일러](Language/%EC%BB%B4%ED%8C%8C%EC%9D%BC%EB%9F%AC.md) - 작은 언어를 만들며 코드가 실행되기까지

#### 서버와 데이터

- [Java](Language/Java.md) - 특징, 타입, 컬렉션, 클래스, 스트림, 예외
- [Java는 어떻게 바뀌었나](Language/Java%EB%8A%94%20%EC%96%B4%EB%96%BB%EA%B2%8C%20%EB%B0%94%EB%80%8C%EC%97%88%EB%82%98.md) - 8에서 25까지, 옛 코드와 새 코드
- [Java 컬렉션 깊이 보기](Language/Java%20%EC%BB%AC%EB%A0%89%EC%85%98%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 고르는 법과 실제로 돌려 본 함정 여섯 가지
- [Java 제네릭 이해하기](Language/Java%20%EC%A0%9C%EB%84%A4%EB%A6%AD%20%EC%9D%B4%ED%95%B4%ED%95%98%EA%B8%B0.md) - extends와 super, 실행할 때 사라지는 타입
- [Java 동시성](Language/Java%20%EB%8F%99%EC%8B%9C%EC%84%B1.md) - 스레드 풀, 결과 합치기, 가상 스레드
- [JVM과 가비지 컬렉션](Language/JVM%EA%B3%BC%20%EA%B0%80%EB%B9%84%EC%A7%80%20%EC%BB%AC%EB%A0%89%EC%85%98.md) - 메모리를 치우는 방법
- [Kotlin](Language/Kotlin.md) - Java와 함께 쓰는 짧고 안전한 언어
- [Python](Language/Python.md) - 특징, 자료형, 함수, 클래스, 타입 힌트
- [Go](Language/Go.md) - 단순한 서버와 클라우드 도구, 고루틴
- [C#](Language/C%23.md) - LINQ와 async, .NET과 Unity
- [Ruby](Language/Ruby.md) - 블록과 객체, Rails
- [PHP](Language/PHP.md) - 요청마다 새로 시작하는 웹 언어
- [Scala](Language/Scala.md) - 함수형과 JVM, Spark
- [Elixir](Language/Elixir.md) - 가벼운 프로세스와 다시 살리는 감독자

#### 웹 화면

- [HTML](Language/HTML.md) - 뜻이 있는 태그, 폼
- [CSS](Language/CSS.md) - 박스, 우선순위, Flexbox와 Grid
- [JavaScript](Language/JavaScript.md) - 비교, 클로저, this, 호이스팅
- [TypeScript](Language/TypeScript.md) - 특징, 타입 만들기, 좁히기, 비동기
- [React](Language/React.md) - 컴포넌트, state, 흔한 useEffect 실수
- [Next.js](Language/Next.js.md) - 서버에서 도는 코드와 브라우저에서 도는 코드
- [웹 접근성](Web/%EC%9B%B9%20%EC%A0%91%EA%B7%BC%EC%84%B1.md) - 키보드와 낭독기로도 쓸 수 있는 화면
- [서버가 그리는 화면과 jQuery](Web/%EC%84%9C%EB%B2%84%EA%B0%80%20%EA%B7%B8%EB%A6%AC%EB%8A%94%20%ED%99%94%EB%A9%B4%EA%B3%BC%20jQuery.md) - FreeMarker와 옛 화면을 조금씩 바꾸기

#### 앱, 시스템, 자동화

- [Swift](Language/Swift.md) - 옵셔널과 값 타입, iPhone 앱
- [Dart](Language/Dart.md) - Flutter로 앱 하나를 여러 곳에
- [C](Language/C.md) - 포인터와 메모리, 모든 것의 바닥
- [C++](Language/C++.md) - RAII와 스마트 포인터, 요즘 방식으로
- [Rust](Language/Rust.md) - 소유권으로 메모리 실수를 막는 언어
- [Zig](Language/Zig.md) - 숨은 것이 없는 작은 시스템 언어
- [Bash 셸 스크립트](Language/Bash%20%EC%85%B8%20%EC%8A%A4%ED%81%AC%EB%A6%BD%ED%8A%B8.md) - 따옴표, 파이프, 안전한 틀
- [PowerShell](Language/PowerShell.md) - 객체를 넘기는 Windows 자동화

<br>

### 3. 백엔드와 인프라
#### 데이터베이스

1. [SQL 핵심](Database/SQL%20%ED%95%B5%EC%8B%AC.md) - 그럴듯하게 틀린 결과 피하기
2. [통계와 보고서 SQL](Database/%ED%86%B5%EA%B3%84%EC%99%80%20%EB%B3%B4%EA%B3%A0%EC%84%9C%20SQL.md) - 빈 날 채우기, 누적, 비율이 틀리는 까닭
3. [테이블 설계](Database/%ED%85%8C%EC%9D%B4%EB%B8%94%20%EC%84%A4%EA%B3%84.md) - 나중에 고생하지 않는 데이터 만들기
4. [겹치지 않는 번호 만들기](Database/%EA%B2%B9%EC%B9%98%EC%A7%80%20%EC%95%8A%EB%8A%94%20%EB%B2%88%ED%98%B8%20%EB%A7%8C%EB%93%A4%EA%B8%B0.md) - 자동 증가, UUID, 문서 번호
5. [트리 구조를 DB에 담는 법](Database/%ED%8A%B8%EB%A6%AC%20%EA%B5%AC%EC%A1%B0%EB%A5%BC%20%EB%8B%B4%EB%8A%94%20%EB%B2%95.md) - 조직도, 부품 구성(BOM), 재귀 쿼리
6. [인덱스](Database/%EC%9D%B8%EB%8D%B1%EC%8A%A4.md) - 느린 조회의 원인을 찾고 고치기
7. [실행 계획 읽기](Database/%EC%8B%A4%ED%96%89%20%EA%B3%84%ED%9A%8D%20%EC%9D%BD%EA%B8%B0.md) - 느린 쿼리를 짐작 없이 고치기
8. [트랜잭션과 격리 수준](Database/%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%EA%B3%BC%20%EA%B2%A9%EB%A6%AC%20%EC%88%98%EC%A4%80.md) - 동시에 바꿔도 값이 깨지지 않게
9. [잠금과 MVCC](Database/%EC%9E%A0%EA%B8%88%EA%B3%BC%20MVCC.md) - 누가 누구를 기다리는가
10. [스키마 변경과 백업](Database/%EC%8A%A4%ED%82%A4%EB%A7%88%20%EB%B3%80%EA%B2%BD%EA%B3%BC%20%EB%B0%B1%EC%97%85.md) - 서비스를 멈추지 않고 구조 바꾸기
11. [큰 테이블 나누기](Database/%ED%81%B0%20%ED%85%8C%EC%9D%B4%EB%B8%94%20%EB%82%98%EB%88%84%EA%B8%B0.md) - 파티셔닝으로 오래된 자료 한 번에 버리기
12. [DB마다 다른 SQL](Database/DB%EB%A7%88%EB%8B%A4%20%EB%8B%A4%EB%A5%B8%20SQL.md) - Oracle, SQL Server, PostgreSQL의 함정
13. [저장소 고르기](Database/%EC%A0%80%EC%9E%A5%EC%86%8C%20%EA%B3%A0%EB%A5%B4%EA%B8%B0.md) - 관계형 DB와 NoSQL 사이에서 정하기

#### API와 서버

1. [API 설계와 멱등성](Backend/API%20%EC%84%A4%EA%B3%84%EC%99%80%20%EB%A9%B1%EB%93%B1%EC%84%B1.md) - 같은 요청이 두 번 와도 안전하게
2. [상태와 이력 다루기](Backend/%EC%83%81%ED%83%9C%EC%99%80%20%EC%9D%B4%EB%A0%A5%20%EB%8B%A4%EB%A3%A8%EA%B8%B0.md) - 상태 바꾸기, 변경 이력, 소프트 삭제
3. [REST, gRPC, GraphQL 고르기](Backend/REST,%20gRPC,%20GraphQL%20%EA%B3%A0%EB%A5%B4%EA%B8%B0.md) - 유행 대신 부르는 쪽을 보고 정하기
4. [목록과 검색 API](Backend/%EB%AA%A9%EB%A1%9D%EA%B3%BC%20%EA%B2%80%EC%83%89%20API.md) - 많아져도 느려지지 않는 목록
5. [검색 엔진](Backend/%EA%B2%80%EC%83%89%20%EC%97%94%EC%A7%84.md) - 역색인과 점수, 한국어 자르기
6. [인증과 인가](Backend/%EC%9D%B8%EC%A6%9D%EA%B3%BC%20%EC%9D%B8%EA%B0%80.md) - 누구인지, 해도 되는지 확인하기
7. [권한 설계](Backend/%EA%B6%8C%ED%95%9C%20%EC%84%A4%EA%B3%84.md) - 역할과 데이터 범위, 정해지지 않은 것은 막기
8. [캐시](Backend/%EC%BA%90%EC%8B%9C.md) - 빠르게 하되 옛값 문제 다루기
9. [Redis 깊이 보기](Backend/Redis%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 자료형, 만료, 꺼지면 사라지는 것
10. [메시지 큐와 이벤트](Backend/%EB%A9%94%EC%8B%9C%EC%A7%80%20%ED%81%90%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8.md) - 나중에 할 일을 안전하게 넘기기
11. [Kafka 깊이 보기](Backend/Kafka%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 파티션, 오프셋, 밀릴 때 보는 순서
12. [DB 연결 풀](Backend/DB%20%EC%97%B0%EA%B2%B0%20%ED%92%80.md) - 늘리기 전에 누가 쥐고 있는지 보기
13. [요청 수 제한](Backend/%EC%9A%94%EC%B2%AD%20%EC%88%98%20%EC%A0%9C%ED%95%9C.md) - 독차지하지 못하게 나누기
14. [파일 업로드와 웹훅](Backend/%ED%8C%8C%EC%9D%BC%20%EC%97%85%EB%A1%9C%EB%93%9C%EC%99%80%20%EC%9B%B9%ED%9B%85.md) - 밖에서 들어오는 것을 믿지 않기
15. [엑셀 파일 다루기](Backend/%EC%97%91%EC%85%80%20%ED%8C%8C%EC%9D%BC%20%EB%8B%A4%EB%A3%A8%EA%B8%B0.md) - 큰 파일을 흘려 읽고 쓰기
16. [배치와 예약 작업](Backend/%EB%B0%B0%EC%B9%98%EC%99%80%20%EC%98%88%EC%95%BD%20%EC%9E%91%EC%97%85.md) - 두 번 돌거나 멈춰도 괜찮게
17. [설정과 비밀값](Backend/%EC%84%A4%EC%A0%95%EA%B3%BC%20%EB%B9%84%EB%B0%80%EA%B0%92.md) - 비밀번호를 코드에 두지 않기
18. [개인정보 다루기](Backend/%EA%B0%9C%EC%9D%B8%EC%A0%95%EB%B3%B4%20%EB%8B%A4%EB%A3%A8%EA%B8%B0.md) - 받지 않고, 줄이고, 지우기
19. [테스트](Backend/%ED%85%8C%EC%8A%A4%ED%8A%B8.md) - 고쳐도 괜찮다는 확신 만들기

#### 스프링
Java 백엔드에서 가장 많이 만나는 도구. 위에서부터 읽는다.

1. [스프링의 특징과 시작 과정](Spring/%EC%8A%A4%ED%94%84%EB%A7%81%EC%9D%98%20%ED%8A%B9%EC%A7%95%EA%B3%BC%20%EC%8B%9C%EC%9E%91%20%EA%B3%BC%EC%A0%95.md) - IoC, DI, PSA와 빈 하나의 일생
2. [스프링 핵심](Backend/%EC%8A%A4%ED%94%84%EB%A7%81%20%ED%95%B5%EC%8B%AC.md) - DI, 프록시, 트랜잭션
3. [스프링이 요청을 처리하는 과정](Spring/%EC%8A%A4%ED%94%84%EB%A7%81%EC%9D%B4%20%EC%9A%94%EC%B2%AD%EC%9D%84%20%EC%B2%98%EB%A6%AC%ED%95%98%EB%8A%94%20%EA%B3%BC%EC%A0%95.md) - 컨테이너, 부트의 자동 설정, 필터와 인터셉터
4. [DispatcherServlet 깊이 보기](Spring/DispatcherServlet%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 상태 코드로 막힌 자리 짚기
5. [필터와 인터셉터의 차이](Spring/%ED%95%84%ED%84%B0%EC%99%80%20%EC%9D%B8%ED%84%B0%EC%85%89%ED%84%B0%EC%9D%98%20%EC%B0%A8%EC%9D%B4.md) - 실제로 재 본 순서, 어디에 넣을지
6. [AOP](Spring/AOP.md) - 여러 곳에 똑같이 필요한 일을 한곳에
7. [스프링 트랜잭션 깊이 보기](Spring/%EC%8A%A4%ED%94%84%EB%A7%81%20%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 롤백되는 때와 안 되는 때, 전파, 커밋 뒤의 일
8. [JPA와 영속성 컨텍스트](Backend/JPA%EC%99%80%20%EC%98%81%EC%86%8D%EC%84%B1%20%EC%BB%A8%ED%85%8D%EC%8A%A4%ED%8A%B8.md) - 쿼리가 몇 번 나가는지 알고 쓰기
9. [MyBatis](Backend/MyBatis.md) - JPA와의 차이, 안전하게 값 넣기
10. [스프링 시큐리티와 JWT](Spring/%EC%8A%A4%ED%94%84%EB%A7%81%20%EC%8B%9C%ED%81%90%EB%A6%AC%ED%8B%B0%EC%99%80%20JWT.md) - 누구인지 확인하고, 해도 되는지 막기
11. [시큐리티가 인증하는 과정](Spring/%EC%8B%9C%ED%81%90%EB%A6%AC%ED%8B%B0%EA%B0%80%20%EC%9D%B8%EC%A6%9D%ED%95%98%EB%8A%94%20%EA%B3%BC%EC%A0%95.md) - 401과 403이 갈리는 곳
12. [MSA와 스프링](Spring/MSA%EC%99%80%20%EC%8A%A4%ED%94%84%EB%A7%81.md) - 나눌 때 얻는 것과 내는 값
13. [API 게이트웨이](Spring/API%20%EA%B2%8C%EC%9D%B4%ED%8A%B8%EC%9B%A8%EC%9D%B4.md) - 여러 서비스 앞의 정문에 맡길 일

#### 큰 시스템

1. [시스템 설계 연습](Backend/%EC%8B%9C%EC%8A%A4%ED%85%9C%20%EC%84%A4%EA%B3%84%20%EC%97%B0%EC%8A%B5.md) - 묻고, 어림하고, 막힐 곳만 고치기
2. [확장과 장애 대비](Backend/%ED%99%95%EC%9E%A5%EA%B3%BC%20%EC%9E%A5%EC%95%A0%20%EB%8C%80%EB%B9%84.md) - 작은 문제가 번지지 않게 막기
3. [분산 시스템 기초](Backend/%EB%B6%84%EC%82%B0%20%EC%8B%9C%EC%8A%A4%ED%85%9C%20%EA%B8%B0%EC%B4%88.md) - 시계, 락, 사가
4. [여러 회사가 함께 쓰는 서비스](Backend/%EC%97%AC%EB%9F%AC%20%ED%9A%8C%EC%82%AC%EA%B0%80%20%ED%95%A8%EA%BB%98%20%EC%93%B0%EB%8A%94%20%EC%84%9C%EB%B9%84%EC%8A%A4.md) - 멀티테넌시. 회사끼리 데이터가 섞이지 않게
5. [외부 API 부르기](Backend/%EC%99%B8%EB%B6%80%20API%20%EB%B6%80%EB%A5%B4%EA%B8%B0.md) - 시간 제한의 범위, 실패와 모름 나누기
6. [아웃박스와 사가 만들기](Backend/%EC%95%84%EC%9B%83%EB%B0%95%EC%8A%A4%EC%99%80%20%EC%82%AC%EA%B0%80%20%EB%A7%8C%EB%93%A4%EA%B8%B0.md) - 죽었다 살아나도 이어서 끝내기
7. [메일과 알림 보내기](Backend/%EB%A9%94%EC%9D%BC%EA%B3%BC%20%EC%95%8C%EB%A6%BC%20%EB%B3%B4%EB%82%B4%EA%B8%B0.md) - 스팸함을 피하고 한 번만 보내기
8. [다른 시스템과 데이터 맞추기](Backend/%EB%8B%A4%EB%A5%B8%20%EC%8B%9C%EC%8A%A4%ED%85%9C%EA%B3%BC%20%EB%8D%B0%EC%9D%B4%ED%84%B0%20%EB%A7%9E%EC%B6%94%EA%B8%B0.md) - 기준 정하기, 중복과 순서, 맞춰 보기
9. [CQRS와 이벤트 소싱](Backend/CQRS%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8%20%EC%86%8C%EC%8B%B1.md) - 바꾸기와 보기를 나누고, 일어난 일을 저장하기

#### Docker, 쿠버네티스, 운영
만든 것을 띄우고 지키는 일.

1. [Docker](Infra/Docker.md) - 이미지, 층, 볼륨, 네트워크, Compose
2. [컨테이너와 배포](Backend/%EC%BB%A8%ED%85%8C%EC%9D%B4%EB%84%88%EC%99%80%20%EB%B0%B0%ED%8F%AC.md) - 끊김 없이 새 버전으로 바꾸기
3. [쿠버네티스 기초](Backend/%EC%BF%A0%EB%B2%84%EB%84%A4%ED%8B%B0%EC%8A%A4%20%EA%B8%B0%EC%B4%88.md) - 원하는 상태를 적어 두고 맡기기
4. [쿠버네티스 깊이 보기](Infra/%EC%BF%A0%EB%B2%84%EB%84%A4%ED%8B%B0%EC%8A%A4%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) - 상태를 맞추는 원리, 네트워크, 확장, 권한
5. [Terraform](Infra/Terraform.md) - 서버를 파일로 적고, 계획을 읽고 바꾸기
6. [클라우드 비용 읽기](Infra/%ED%81%B4%EB%9D%BC%EC%9A%B0%EB%93%9C%20%EB%B9%84%EC%9A%A9%20%EC%9D%BD%EA%B8%B0.md) - 무엇이 돈이 되는지 만들기 전에 어림하기
7. [CI와 CD](Backend/CI%EC%99%80%20CD.md) - 검사와 배포를 자동으로
8. [관측성](Backend/%EA%B4%80%EC%B8%A1%EC%84%B1.md) - 왜 느린지 데이터로 답하기
9. [성능 측정과 부하 테스트](Backend/%EC%84%B1%EB%8A%A5%20%EC%B8%A1%EC%A0%95%EA%B3%BC%20%EB%B6%80%ED%95%98%20%ED%85%8C%EC%8A%A4%ED%8A%B8.md) - 평균 대신 느린 쪽 보기
10. [서버 장애 대응](Backend/%EC%84%9C%EB%B2%84%20%EC%9E%A5%EC%95%A0%20%EB%8C%80%EC%9D%91.md) - 당황해도 따라갈 수 있는 순서

#### 개발 방식

- [읽기 좋은 코드](Design/%EC%9D%BD%EA%B8%B0%20%EC%A2%8B%EC%9D%80%20%EC%BD%94%EB%93%9C.md) - 바꿀 때 한 곳만 고치면 되게
- [객체지향](Design/%EA%B0%9D%EC%B2%B4%EC%A7%80%ED%96%A5.md) - 데이터와 규칙을 함께 두기
- [SOLID](Design/SOLID.md) - 다섯 글자의 뜻과 어긴 코드, 고친 코드
- [디자인 패턴](Design/%EB%94%94%EC%9E%90%EC%9D%B8%20%ED%8C%A8%ED%84%B4.md) - 문제로 찾는 패턴
- [만드는 패턴](Design/%EB%A7%8C%EB%93%9C%EB%8A%94%20%ED%8C%A8%ED%84%B4.md) - 싱글톤, 팩토리, 빌더
- [감싸고 잇는 패턴](Design/%EA%B0%90%EC%8B%B8%EA%B3%A0%20%EC%9E%87%EB%8A%94%20%ED%8C%A8%ED%84%B4.md) - 퍼사드, 어댑터, 데코레이터, 프록시, 컴포지트
- [일을 나누는 패턴](Design/%EC%9D%BC%EC%9D%84%20%EB%82%98%EB%88%84%EB%8A%94%20%ED%8C%A8%ED%84%B4.md) - 전략, 상태, 옵저버, 템플릿 메서드, 책임 연쇄, 커맨드
- [계층과 아키텍처](Design/%EA%B3%84%EC%B8%B5%EA%B3%BC%20%EC%95%84%ED%82%A4%ED%85%8D%EC%B2%98.md) - 무엇이 무엇을 알아도 되는가
- [도메인 주도 설계(DDD)](Design/%EB%8F%84%EB%A9%94%EC%9D%B8%20%EC%A3%BC%EB%8F%84%20%EC%84%A4%EA%B3%84.md) - 업무의 말과 경계로 나누기
- [TDD](Design/TDD.md) - 실패하는 테스트 하나에서 시작하는 차례
- [예외 처리](Design/%EC%98%88%EC%99%B8%20%EC%B2%98%EB%A6%AC.md) - 실패를 숨기지 않고 알맞게 알리기
- [디버깅](Design/%EB%94%94%EB%B2%84%EA%B9%85.md) - 짐작 대신 좁혀 가며 원인 찾기
- [요구사항을 일감으로 나누기](Design/%EC%9A%94%EA%B5%AC%EC%82%AC%ED%95%AD%EC%9D%84%20%EC%9D%BC%EA%B0%90%EC%9C%BC%EB%A1%9C%20%EB%82%98%EB%88%84%EA%B8%B0.md) - 문제 찾기, 얇게 자르기, 끝난 기준 적기
- [코드 리뷰와 결정 기록](Design/%EC%BD%94%EB%93%9C%20%EB%A6%AC%EB%B7%B0%EC%99%80%20%EA%B2%B0%EC%A0%95%20%EA%B8%B0%EB%A1%9D.md) - 작게 올리고, 왜를 남기기
- [의존성 관리](Design/%EC%9D%98%EC%A1%B4%EC%84%B1%20%EA%B4%80%EB%A6%AC.md) - 남의 코드를 안전하게 쓰기
- [레거시 코드 고치기](Design/%EB%A0%88%EA%B1%B0%EC%8B%9C%20%EC%BD%94%EB%93%9C%20%EA%B3%A0%EC%B9%98%EA%B8%B0.md) - 지금 동작을 붙잡고 조금씩 바꾸기
- [Git 협업](Git/Git%20%ED%98%91%EC%97%85.md) - 브랜치, 충돌, 되돌리기

<br>

### 4. AI 시대의 개발
#### AI와 함께 일하기
AI 도구를 쓰는 개발자라면 누구나.

1. [AI 시대의 개발자](AI/AI%20%EC%8B%9C%EB%8C%80%EC%9D%98%20%EA%B0%9C%EB%B0%9C%EC%9E%90.md) - 무엇이 비싸졌고, 무엇을 어떻게 배울까
2. [AI 코딩 도구와 일하는 법](AI/AI%20%EC%BD%94%EB%94%A9%20%EB%8F%84%EA%B5%AC%EC%99%80%20%EC%9D%BC%ED%95%98%EB%8A%94%20%EB%B2%95.md) - 맡기는 법, 확인하는 법
3. [에이전트에게 개발 맡기기](AI/%EC%97%90%EC%9D%B4%EC%A0%84%ED%8A%B8%EC%97%90%EA%B2%8C%20%EA%B0%9C%EB%B0%9C%20%EB%A7%A1%EA%B8%B0%EA%B8%B0.md) - 명세, 격리, 자동 확인

#### AI가 동작하는 원리

1. [AI, 머신러닝, 딥러닝, LLM은 무엇이 다른가](AI/AI%EC%99%80%20%EB%A8%B8%EC%8B%A0%EB%9F%AC%EB%8B%9D%EA%B3%BC%20%EB%94%A5%EB%9F%AC%EB%8B%9D%EA%B3%BC%20LLM.md) - 각 말의 정의와 나누는 기준
2. [머신러닝 기초](AI/%EB%A8%B8%EC%8B%A0%EB%9F%AC%EB%8B%9D%20%EA%B8%B0%EC%B4%88.md) - 학습, 과적합, 정밀도와 재현율
3. [딥러닝 기초](AI/%EB%94%A5%EB%9F%AC%EB%8B%9D%20%EA%B8%B0%EC%B4%88.md) - 스스로 배우는 과정, CNN부터 확산 모델까지
4. [신경망과 트랜스포머](AI/%EC%8B%A0%EA%B2%BD%EB%A7%9D%EA%B3%BC%20%ED%8A%B8%EB%9E%9C%EC%8A%A4%ED%8F%AC%EB%A8%B8.md) - 어텐션을 직접 계산해 보기
5. [LLM 기본 원리와 한계](AI/LLM%20%EA%B8%B0%EB%B3%B8%20%EC%9B%90%EB%A6%AC%EC%99%80%20%ED%95%9C%EA%B3%84.md) - 무엇을 맡기고 무엇을 확인할지
6. [추천 시스템](AI/%EC%B6%94%EC%B2%9C%20%EC%8B%9C%EC%8A%A4%ED%85%9C.md) - 함께 산 상품에서 시작해 실험으로 확인하기
7. [AI 용어 사전](AI/AI%20%EC%9A%A9%EC%96%B4%20%EC%82%AC%EC%A0%84.md) - 막힐 때 찾아보는 말

#### AI 기능 만들기

1. [프롬프트와 구조화 출력](AI/%ED%94%84%EB%A1%AC%ED%94%84%ED%8A%B8%EC%99%80%20%EA%B5%AC%EC%A1%B0%ED%99%94%20%EC%B6%9C%EB%A0%A5.md) - 코드가 믿고 읽을 수 있는 답 받기
2. [토큰과 컨텍스트 관리](AI/%ED%86%A0%ED%81%B0%EA%B3%BC%20%EC%BB%A8%ED%85%8D%EC%8A%A4%ED%8A%B8%20%EA%B4%80%EB%A6%AC.md) - 무엇을 넣고 뺄까
3. [임베딩과 RAG](AI/%EC%9E%84%EB%B2%A0%EB%94%A9%EA%B3%BC%20RAG.md) - 우리 자료를 찾아 답하게 하기
4. [RAG 검색 품질 높이기](AI/RAG%20%EA%B2%80%EC%83%89%20%ED%92%88%EC%A7%88%20%EB%86%92%EC%9D%B4%EA%B8%B0.md) - 감 대신 숫자로 찾기를 고치기
5. [도구 호출과 에이전트](AI/%EB%8F%84%EA%B5%AC%20%ED%98%B8%EC%B6%9C%EA%B3%BC%20%EC%97%90%EC%9D%B4%EC%A0%84%ED%8A%B8.md) - 실제 일을 시키기, MCP
6. [MCP 서버 만들어 보기](AI/MCP%20%EC%84%9C%EB%B2%84%20%EB%A7%8C%EB%93%A4%EC%96%B4%20%EB%B3%B4%EA%B8%B0.md) - 오가는 메시지를 직접 확인하기
7. [에이전트 오래 일하게 하기](AI/%EC%97%90%EC%9D%B4%EC%A0%84%ED%8A%B8%20%EC%98%A4%EB%9E%98%20%EC%9D%BC%ED%95%98%EA%B2%8C%20%ED%95%98%EA%B8%B0.md) - 잊지 않고, 맴돌지 않고, 제대로 끝내게
8. [이미지와 문서 읽히기](AI/%EC%9D%B4%EB%AF%B8%EC%A7%80%EC%99%80%20%EB%AC%B8%EC%84%9C%20%EC%9D%BD%ED%9E%88%EA%B8%B0.md) - 읽은 값을 코드로 다시 확인하기

#### AI 기능을 믿을 수 있게

1. [LLM 평가](AI/LLM%20%ED%8F%89%EA%B0%80.md) - 좋아졌는지 숫자로 확인하기
2. [LLM 보안](AI/LLM%20%EB%B3%B4%EC%95%88.md) - 속아도 큰일 나지 않게 만들기
3. [LLM 비용과 지연](AI/LLM%20%EB%B9%84%EC%9A%A9%EA%B3%BC%20%EC%A7%80%EC%97%B0.md) - 싸고 빠르게 운영하기
4. [모델 고르기와 파인튜닝](AI/%EB%AA%A8%EB%8D%B8%20%EA%B3%A0%EB%A5%B4%EA%B8%B0%EC%99%80%20%ED%8C%8C%EC%9D%B8%ED%8A%9C%EB%8B%9D.md) - 내 시험지로 고르고 갈아탈 준비하기
5. [AI 기능을 서비스에 넣기](AI/AI%20%EA%B8%B0%EB%8A%A5%EC%9D%84%20%EC%84%9C%EB%B9%84%EC%8A%A4%EC%97%90%20%EB%84%A3%EA%B8%B0.md) - 틀리고, 느리고, 멈출 때의 설계
6. [AI와 법](AI/AI%EC%99%80%20%EB%B2%95.md) - 알리기, 저작권, 개인정보, 자동 결정

<br>

### 5. 연습
#### 직접 고쳐 보기
버그가 있는 코드를 돌려 틀린 결과를 보고, 고친 뒤 정답과 비교한다.

- [백엔드 버그 잡기](Practice/%EB%B0%B1%EC%97%94%EB%93%9C%20%EB%B2%84%EA%B7%B8%20%EC%9E%A1%EA%B8%B0.md) - 두 번 결제, 남의 주문, 느린 목록, 장부와 다른 매출
- [업무 시스템 버그 잡기](Practice/%EC%97%85%EB%AC%B4%20%EC%8B%9C%EC%8A%A4%ED%85%9C%20%EB%B2%84%EA%B7%B8%20%EC%9E%A1%EA%B8%B0.md) - 남은 주문, 두 번 나간 환불, 되살아난 거래처, 모자란 볼트, 사라진 데이터
- [SQL 버그 잡기](Practice/SQL%20%EB%B2%84%EA%B7%B8%20%EC%9E%A1%EA%B8%B0.md) - 그럴듯하게 틀리는 쿼리 셋과 직접 써 보는 문제 둘
- [AI 기능 버그 잡기](Practice/AI%20%EA%B8%B0%EB%8A%A5%20%EB%B2%84%EA%B7%B8%20%EC%9E%A1%EA%B8%B0.md) - 모델이 아니라 둘러싼 코드의 문제 네 개

<br>

## 읽는 순서
모두 읽을 필요는 없습니다. 단계마다 가장 먼저 도움이 되는 것만 골랐습니다. 이미 아는 단계는 건너뜁니다.

| 단계 | 읽고 나면 | 문서 |
|---|---|---|
| **1. 요청 하나가 지나가는 길** | 주소를 입력한 뒤 화면이 뜨기까지를 설명할 수 있다 | [브라우저에 주소를 입력하면](Network/%EB%B8%8C%EB%9D%BC%EC%9A%B0%EC%A0%80%EC%97%90%20%EC%A3%BC%EC%86%8C%EB%A5%BC%20%EC%9E%85%EB%A0%A5%ED%95%98%EB%A9%B4.md) → [HTTP 핵심](Network/HTTP%20%ED%95%B5%EC%8B%AC.md) → [TCP와 UDP](Network/TCP%EC%99%80%20UDP.md) → [프로세스와 스레드](OS/%ED%94%84%EB%A1%9C%EC%84%B8%EC%8A%A4%EC%99%80%20%EC%8A%A4%EB%A0%88%EB%93%9C.md) |
| **2. 데이터를 다루는 법** | 틀리지 않는 쿼리를 쓰고, 느린 이유를 찾는다 | [SQL 핵심](Database/SQL%20%ED%95%B5%EC%8B%AC.md) → [테이블 설계](Database/%ED%85%8C%EC%9D%B4%EB%B8%94%20%EC%84%A4%EA%B3%84.md) → [인덱스](Database/%EC%9D%B8%EB%8D%B1%EC%8A%A4.md) → [트랜잭션과 격리 수준](Database/%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%EA%B3%BC%20%EA%B2%A9%EB%A6%AC%20%EC%88%98%EC%A4%80.md) |
| **3. 코드를 쓰고 확인하는 법** | 바꾸기 쉬운 코드를 쓰고, 고쳐도 괜찮은지 확인한다 | [시간복잡도와 자료구조 선택](Data-structure/%EC%8B%9C%EA%B0%84%EB%B3%B5%EC%9E%A1%EB%8F%84%EC%99%80%20%EC%9E%90%EB%A3%8C%EA%B5%AC%EC%A1%B0%20%EC%84%A0%ED%83%9D.md) → [읽기 좋은 코드](Design/%EC%9D%BD%EA%B8%B0%20%EC%A2%8B%EC%9D%80%20%EC%BD%94%EB%93%9C.md) → [테스트](Backend/%ED%85%8C%EC%8A%A4%ED%8A%B8.md) → [Git 협업](Git/Git%20%ED%98%91%EC%97%85.md) |
| **4. 안전한 API 만들기** | 두 번 불려도, 남이 불러도 문제없는 API를 만든다 | [API 설계와 멱등성](Backend/API%20%EC%84%A4%EA%B3%84%EC%99%80%20%EB%A9%B1%EB%93%B1%EC%84%B1.md) → [인증과 인가](Backend/%EC%9D%B8%EC%A6%9D%EA%B3%BC%20%EC%9D%B8%EA%B0%80.md) → [웹 보안](Web/%EC%9B%B9%20%EB%B3%B4%EC%95%88.md) → [스프링 핵심](Backend/%EC%8A%A4%ED%94%84%EB%A7%81%20%ED%95%B5%EC%8B%AC.md) |
| **5. 배포하고 지키는 법** | 끊김 없이 배포하고, 문제가 나면 원인을 찾는다 | [컨테이너와 배포](Backend/%EC%BB%A8%ED%85%8C%EC%9D%B4%EB%84%88%EC%99%80%20%EB%B0%B0%ED%8F%AC.md) → [관측성](Backend/%EA%B4%80%EC%B8%A1%EC%84%B1.md) → [서버 장애 대응](Backend/%EC%84%9C%EB%B2%84%20%EC%9E%A5%EC%95%A0%20%EB%8C%80%EC%9D%91.md) → [캐시](Backend/%EC%BA%90%EC%8B%9C.md) |
| **6. AI와 함께 만들기** | AI에게 일을 맡기고, AI가 든 기능을 안전하게 만든다 | [LLM 기본 원리와 한계](AI/LLM%20%EA%B8%B0%EB%B3%B8%20%EC%9B%90%EB%A6%AC%EC%99%80%20%ED%95%9C%EA%B3%84.md) → [AI 코딩 도구와 일하는 법](AI/AI%20%EC%BD%94%EB%94%A9%20%EB%8F%84%EA%B5%AC%EC%99%80%20%EC%9D%BC%ED%95%98%EB%8A%94%20%EB%B2%95.md) → [LLM 보안](AI/LLM%20%EB%B3%B4%EC%95%88.md) → [AI 기능을 서비스에 넣기](AI/AI%20%EA%B8%B0%EB%8A%A5%EC%9D%84%20%EC%84%9C%EB%B9%84%EC%8A%A4%EC%97%90%20%EB%84%A3%EA%B8%B0.md) |

문서 끝의 **스스로 확인할 질문**을 먼저 읽고 답을 짐작해 본 뒤 본문을 읽으면 오래 남습니다. 예시는 값을 하나 바꿔 결과를 예상하고 돌려 봅니다.

<br>

## 지금 겪는 문제로 찾기
| 상황 | 먼저 볼 문서 |
|---|---|
| 화면이나 API가 느리다 | [성능 측정과 부하 테스트](Backend/%EC%84%B1%EB%8A%A5%20%EC%B8%A1%EC%A0%95%EA%B3%BC%20%EB%B6%80%ED%95%98%20%ED%85%8C%EC%8A%A4%ED%8A%B8.md), [실행 계획 읽기](Database/%EC%8B%A4%ED%96%89%20%EA%B3%84%ED%9A%8D%20%EC%9D%BD%EA%B8%B0.md), [JPA와 영속성 컨텍스트](Backend/JPA%EC%99%80%20%EC%98%81%EC%86%8D%EC%84%B1%20%EC%BB%A8%ED%85%8D%EC%8A%A4%ED%8A%B8.md) |
| 같은 일이 두 번 처리됐다 | [API 설계와 멱등성](Backend/API%20%EC%84%A4%EA%B3%84%EC%99%80%20%EB%A9%B1%EB%93%B1%EC%84%B1.md), [메시지 큐와 이벤트](Backend/%EB%A9%94%EC%8B%9C%EC%A7%80%20%ED%81%90%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8.md), [동기화와 교착상태](OS/%EB%8F%99%EA%B8%B0%ED%99%94%EC%99%80%20%EA%B5%90%EC%B0%A9%EC%83%81%ED%83%9C.md) |
| 서버가 죽거나 접속이 안 된다 | [서버 장애 대응](Backend/%EC%84%9C%EB%B2%84%20%EC%9E%A5%EC%95%A0%20%EB%8C%80%EC%9D%91.md), [메모리와 가상 메모리](OS/%EB%A9%94%EB%AA%A8%EB%A6%AC%EC%99%80%20%EA%B0%80%EC%83%81%20%EB%A9%94%EB%AA%A8%EB%A6%AC.md), [IP와 클라우드 네트워크](Network/IP%EC%99%80%20%ED%81%B4%EB%9D%BC%EC%9A%B0%EB%93%9C%20%EB%84%A4%ED%8A%B8%EC%9B%8C%ED%81%AC.md) |
| 합계나 개수가 이상하다 | [SQL 핵심](Database/SQL%20%ED%95%B5%EC%8B%AC.md), [문자와 숫자와 시간](Language/%EB%AC%B8%EC%9E%90%EC%99%80%20%EC%88%AB%EC%9E%90%EC%99%80%20%EC%8B%9C%EA%B0%84.md), [트랜잭션과 격리 수준](Database/%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%EA%B3%BC%20%EA%B2%A9%EB%A6%AC%20%EC%88%98%EC%A4%80.md) |
| 잘 되던 것이 안 된다 | [디버깅](Design/%EB%94%94%EB%B2%84%EA%B9%85.md), [Git 협업](Git/Git%20%ED%98%91%EC%97%85.md), [배치와 예약 작업](Backend/%EB%B0%B0%EC%B9%98%EC%99%80%20%EC%98%88%EC%95%BD%20%EC%9E%91%EC%97%85.md) |
| AI의 답이 이상하다 | [LLM 평가](AI/LLM%20%ED%8F%89%EA%B0%80.md), [토큰과 컨텍스트 관리](AI/%ED%86%A0%ED%81%B0%EA%B3%BC%20%EC%BB%A8%ED%85%8D%EC%8A%A4%ED%8A%B8%20%EA%B4%80%EB%A6%AC.md), [임베딩과 RAG](AI/%EC%9E%84%EB%B2%A0%EB%94%A9%EA%B3%BC%20RAG.md) |
| 컨테이너가 안 뜨거나 접속이 안 된다 | [쿠버네티스 기초](Backend/%EC%BF%A0%EB%B2%84%EB%84%A4%ED%8B%B0%EC%8A%A4%20%EA%B8%B0%EC%B4%88.md), [Docker](Infra/Docker.md), [쿠버네티스 깊이 보기](Infra/%EC%BF%A0%EB%B2%84%EB%84%A4%ED%8B%B0%EC%8A%A4%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) |
| 어떤 언어를 배울지 모르겠다 | [언어 고르기](Language/%EC%96%B8%EC%96%B4%20%EA%B3%A0%EB%A5%B4%EA%B8%B0.md) |
| 엑셀 내려받기를 하면 서버가 멈춘다 | [엑셀 파일 다루기](Backend/%EC%97%91%EC%85%80%20%ED%8C%8C%EC%9D%BC%20%EB%8B%A4%EB%A3%A8%EA%B8%B0.md) |
| 오래된 화면을 고쳐야 한다 | [서버가 그리는 화면과 jQuery](Web/%EC%84%9C%EB%B2%84%EA%B0%80%20%EA%B7%B8%EB%A6%AC%EB%8A%94%20%ED%99%94%EB%A9%B4%EA%B3%BC%20jQuery.md), [레거시 코드 고치기](Design/%EB%A0%88%EA%B1%B0%EC%8B%9C%20%EC%BD%94%EB%93%9C%20%EA%B3%A0%EC%B9%98%EA%B8%B0.md) |
| 메시지가 밀리거나 순서가 뒤집힌다 | [Kafka 깊이 보기](Backend/Kafka%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) |
| 실험이나 평가의 차이가 진짜인지 모르겠다 | [확률과 통계](Math/%ED%99%95%EB%A5%A0%EA%B3%BC%20%ED%86%B5%EA%B3%84.md) |
| AI 기능을 내놓기 전에 무엇을 확인할지 모르겠다 | [AI와 법](AI/AI%EC%99%80%20%EB%B2%95.md), [AI 기능을 서비스에 넣기](AI/AI%20%EA%B8%B0%EB%8A%A5%EC%9D%84%20%EC%84%9C%EB%B9%84%EC%8A%A4%EC%97%90%20%EB%84%A3%EA%B8%B0.md) |
| 클라우드 요금이 왜 나왔는지 모르겠다 | [클라우드 비용 읽기](Infra/%ED%81%B4%EB%9D%BC%EC%9A%B0%EB%93%9C%20%EB%B9%84%EC%9A%A9%20%EC%9D%BD%EA%B8%B0.md) |
| 서버를 똑같이 하나 더 만들어야 한다 | [Terraform](Infra/Terraform.md) |
| 퍼사드, 어댑터, 프록시가 헷갈린다 | [감싸고 잇는 패턴](Design/%EA%B0%90%EC%8B%B8%EA%B3%A0%20%EC%9E%87%EB%8A%94%20%ED%8C%A8%ED%84%B4.md) |
| 기획자와 개발자가 같은 말을 다르게 쓴다 | [도메인 주도 설계(DDD)](Design/%EB%8F%84%EB%A9%94%EC%9D%B8%20%EC%A3%BC%EB%8F%84%20%EC%84%A4%EA%B3%84.md) |
| 오래된 로그를 지우는 데 너무 오래 걸린다 | [큰 테이블 나누기](Database/%ED%81%B0%20%ED%85%8C%EC%9D%B4%EB%B8%94%20%EB%82%98%EB%88%84%EA%B8%B0.md) |
| 정규식 하나에 CPU가 가득 찼다 | [문자열 찾기와 정규식](Algorithm/%EB%AC%B8%EC%9E%90%EC%97%B4%20%EC%B0%BE%EA%B8%B0%EC%99%80%20%EC%A0%95%EA%B7%9C%EC%8B%9D.md) |
| AI, 머신러닝, 딥러닝, LLM이 헷갈린다 | [AI, 머신러닝, 딥러닝, LLM은 무엇이 다른가](AI/AI%EC%99%80%20%EB%A8%B8%EC%8B%A0%EB%9F%AC%EB%8B%9D%EA%B3%BC%20%EB%94%A5%EB%9F%AC%EB%8B%9D%EA%B3%BC%20LLM.md) |
| 필터와 인터셉터 중 어디에 넣을지 모르겠다 | [필터와 인터셉터의 차이](Spring/%ED%95%84%ED%84%B0%EC%99%80%20%EC%9D%B8%ED%84%B0%EC%85%89%ED%84%B0%EC%9D%98%20%EC%B0%A8%EC%9D%B4.md) |
| 컨트롤러에 닿기도 전에 400이나 404가 난다 | [DispatcherServlet 깊이 보기](Spring/DispatcherServlet%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) |
| 언어, 라이브러리, 프레임워크가 헷갈린다 | [JavaScript, jQuery, React, Laravel은 무엇이 다른가](Language/%EC%96%B8%EC%96%B4%EC%99%80%20%EB%9D%BC%EC%9D%B4%EB%B8%8C%EB%9F%AC%EB%A6%AC%EC%99%80%20%ED%94%84%EB%A0%88%EC%9E%84%EC%9B%8C%ED%81%AC.md) |
| 오류가 났는데 저장이 남아 있다 | [스프링 트랜잭션 깊이 보기](Spring/%EC%8A%A4%ED%94%84%EB%A7%81%20%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%20%EA%B9%8A%EC%9D%B4%20%EB%B3%B4%EA%B8%B0.md) |
| 취소된 주문이 발송됐다 | [상태와 이력 다루기](Backend/%EC%83%81%ED%83%9C%EC%99%80%20%EC%9D%B4%EB%A0%A5%20%EB%8B%A4%EB%A3%A8%EA%B8%B0.md) |
| 두 시스템의 값이 다르다 | [다른 시스템과 데이터 맞추기](Backend/%EB%8B%A4%EB%A5%B8%20%EC%8B%9C%EC%8A%A4%ED%85%9C%EA%B3%BC%20%EB%8D%B0%EC%9D%B4%ED%84%B0%20%EB%A7%9E%EC%B6%94%EA%B8%B0.md) |
| 하위 부서나 하위 부품을 모두 구해야 한다 | [트리 구조를 DB에 담는 법](Database/%ED%8A%B8%EB%A6%AC%20%EA%B5%AC%EC%A1%B0%EB%A5%BC%20%EB%8B%B4%EB%8A%94%20%EB%B2%95.md) |
| 남의 팀 자료가 보인다 | [권한 설계](Backend/%EA%B6%8C%ED%95%9C%20%EC%84%A4%EA%B3%84.md) |
| 다른 고객사의 데이터가 섞였다 | [여러 회사가 함께 쓰는 서비스](Backend/%EC%97%AC%EB%9F%AC%20%ED%9A%8C%EC%82%AC%EA%B0%80%20%ED%95%A8%EA%BB%98%20%EC%93%B0%EB%8A%94%20%EC%84%9C%EB%B9%84%EC%8A%A4.md) |
| 만들었는데 고객이 쓰지 않는다 | [요구사항을 일감으로 나누기](Design/%EC%9A%94%EA%B5%AC%EC%82%AC%ED%95%AD%EC%9D%84%20%EC%9D%BC%EA%B0%90%EC%9C%BC%EB%A1%9C%20%EB%82%98%EB%88%84%EA%B8%B0.md) |
| 남의 API가 시간 초과됐다. 다시 보내도 되나 | [외부 API 부르기](Backend/%EC%99%B8%EB%B6%80%20API%20%EB%B6%80%EB%A5%B4%EA%B8%B0.md) |
| 보낸 메일이 스팸함으로 간다 | [메일과 알림 보내기](Backend/%EB%A9%94%EC%9D%BC%EA%B3%BC%20%EC%95%8C%EB%A6%BC%20%EB%B3%B4%EB%82%B4%EA%B8%B0.md) |
| 화면과 엑셀의 합계가 다르다 | [통계와 보고서 SQL](Database/%ED%86%B5%EA%B3%84%EC%99%80%20%EB%B3%B4%EA%B3%A0%EC%84%9C%20SQL.md) |
| 같은 문서 번호가 두 개 생겼다 | [겹치지 않는 번호 만들기](Database/%EA%B2%B9%EC%B9%98%EC%A7%80%20%EC%95%8A%EB%8A%94%20%EB%B2%88%ED%98%B8%20%EB%A7%8C%EB%93%A4%EA%B8%B0.md) |
| 이 Java 문법이 우리 버전에서 되나 | [Java는 어떻게 바뀌었나](Language/Java%EB%8A%94%20%EC%96%B4%EB%96%BB%EA%B2%8C%20%EB%B0%94%EB%80%8C%EC%97%88%EB%82%98.md) |
