# computer-science

<br>

## AI
AI 시대에 개발자가 알아 둘 것만 골랐다. AI 도구를 쓰기만 한다면 1~2번, LLM 기능을 직접 만든다면 끝까지 순서대로 읽는다.

1. [LLM 기본 원리와 한계](AI/LLM%20%EA%B8%B0%EB%B3%B8%20%EC%9B%90%EB%A6%AC%EC%99%80%20%ED%95%9C%EA%B3%84.md) - 무엇을 맡기고 무엇을 확인할지
2. [AI 코딩 도구와 일하는 법](AI/AI%20%EC%BD%94%EB%94%A9%20%EB%8F%84%EA%B5%AC%EC%99%80%20%EC%9D%BC%ED%95%98%EB%8A%94%20%EB%B2%95.md) - 맡기는 법, 확인하는 법
3. [프롬프트와 구조화 출력](AI/%ED%94%84%EB%A1%AC%ED%94%84%ED%8A%B8%EC%99%80%20%EA%B5%AC%EC%A1%B0%ED%99%94%20%EC%B6%9C%EB%A0%A5.md) - 코드가 믿고 읽을 수 있는 답 받기
4. [임베딩과 RAG](AI/%EC%9E%84%EB%B2%A0%EB%94%A9%EA%B3%BC%20RAG.md) - 우리 자료를 찾아 답하게 하기
5. [도구 호출과 에이전트](AI/%EB%8F%84%EA%B5%AC%20%ED%98%B8%EC%B6%9C%EA%B3%BC%20%EC%97%90%EC%9D%B4%EC%A0%84%ED%8A%B8.md) - 실제 일을 시키기, MCP
6. [LLM 보안](AI/LLM%20%EB%B3%B4%EC%95%88.md) - 속아도 큰일 나지 않게 만들기
7. [LLM 평가](AI/LLM%20%ED%8F%89%EA%B0%80.md) - 좋아졌는지 숫자로 확인하기
8. [LLM 비용과 지연](AI/LLM%20%EB%B9%84%EC%9A%A9%EA%B3%BC%20%EC%A7%80%EC%97%B0.md) - 싸고 빠르게 운영하기

<br>

## Algorithm
- [선택 정렬(Selection Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%EC%84%A0%ED%83%9D%20%EC%A0%95%EB%A0%AC(Selection%20Sort).md)
- [삽입 정렬(Insertion Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%EC%82%BD%EC%9E%85%20%EC%A0%95%EB%A0%AC(Insertion%20Sort).md)
- [버블 정렬(Bubble Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%EB%B2%84%EB%B8%94%20%EC%A0%95%EB%A0%AC(Bubble%20Sort).md)
- [퀵 정렬(Quick Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%ED%80%B5%20%EC%A0%95%EB%A0%AC(Quick%20Sort).md)
- [힙 정렬(Heap Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%ED%9E%99%20%EC%A0%95%EB%A0%AC(Heap%20Sort).md)
- [합병 정렬(Merge Sort)](https://github.com/dlrfdnwkd/computer-science/blob/main/Algorithm/Sorting-algorithm/%ED%95%A9%EB%B3%91%20%EC%A0%95%EB%A0%AC(Merge%20Sort).md)

<br>

## Database
- [SQL 핵심](Database/SQL%20%ED%95%B5%EC%8B%AC.md) - 그럴듯하게 틀린 결과 피하기
- [저장소 고르기](Database/%EC%A0%80%EC%9E%A5%EC%86%8C%20%EA%B3%A0%EB%A5%B4%EA%B8%B0.md) - 관계형 DB와 NoSQL 사이에서 정하기

<br>

## Backend
백엔드 개발자가 먼저 알아 둘 것만 골랐다. 처음이라면 위에서부터 읽는다.

1. [API 설계와 멱등성](Backend/API%20%EC%84%A4%EA%B3%84%EC%99%80%20%EB%A9%B1%EB%93%B1%EC%84%B1.md) - 같은 요청이 두 번 와도 안전하게
2. [트랜잭션과 격리 수준](Database/%ED%8A%B8%EB%9E%9C%EC%9E%AD%EC%85%98%EA%B3%BC%20%EA%B2%A9%EB%A6%AC%20%EC%88%98%EC%A4%80.md) - 동시에 바꿔도 값이 깨지지 않게
3. [인덱스](Database/%EC%9D%B8%EB%8D%B1%EC%8A%A4.md) - 느린 조회의 원인을 찾고 고치기
4. [캐시](Backend/%EC%BA%90%EC%8B%9C.md) - 빠르게 하되 옛값 문제 다루기
5. [인증과 인가](Backend/%EC%9D%B8%EC%A6%9D%EA%B3%BC%20%EC%9D%B8%EA%B0%80.md) - 누구인지, 해도 되는지 확인하기
6. [메시지 큐와 이벤트](Backend/%EB%A9%94%EC%8B%9C%EC%A7%80%20%ED%81%90%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8.md) - 나중에 할 일을 안전하게 넘기기
7. [컨테이너와 배포](Backend/%EC%BB%A8%ED%85%8C%EC%9D%B4%EB%84%88%EC%99%80%20%EB%B0%B0%ED%8F%AC.md) - 끊김 없이 새 버전으로 바꾸기
8. [관측성](Backend/%EA%B4%80%EC%B8%A1%EC%84%B1.md) - 왜 느린지 데이터로 답하기

<br>

## Language
- [비동기와 이벤트 루프](Language/%EB%B9%84%EB%8F%99%EA%B8%B0%EC%99%80%20%EC%9D%B4%EB%B2%A4%ED%8A%B8%20%EB%A3%A8%ED%94%84.md)
- [HTML](https://github.com/dlrfdnwkd/computer-science/blob/main/Language/HTML.md)
- [JavaScript](https://github.com/dlrfdnwkd/computer-science/blob/main/Language/JavaScript.md)

<br>

## Network
- [HTTP 핵심](Network/HTTP%20%ED%95%B5%EC%8B%AC.md)
- [IP와 클라우드 네트워크](Network/IP%EC%99%80%20%ED%81%B4%EB%9D%BC%EC%9A%B0%EB%93%9C%20%EB%84%A4%ED%8A%B8%EC%9B%8C%ED%81%AC.md)
- [HTTP vs HTTPS](https://github.com/dlrfdnwkd/computer-science/blob/main/Network/HTTP%20vs%20HTTPS.md)
- [OSI 7계층](https://github.com/dlrfdnwkd/computer-science/blob/main/Network/OSI%207%EA%B3%84%EC%B8%B5.md)

<br>

## Web
- [Web Server vs WAS](https://github.com/dlrfdnwkd/computer-science/blob/main/Web/Web%20Server%20vs%20WAS.md)
