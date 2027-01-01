# CPU 스케줄링

> **한 줄 요약**: 할 일이 CPU보다 많을 때 **누구를 얼마나 돌릴지** 정하는 일이다. 모두에게 좋은 차례는 없고, 평균 대기, 첫 반응, 공평함 사이에서 고른다. 스레드 풀과 작업 큐에서도 같은 고민을 한다.

## 왜 필요한가
CPU가 4개인데 일할 준비가 된 스레드가 200개면 196개는 기다린다. 운영체제가 아주 짧게 번갈아 돌려 모두 함께 도는 것처럼 보일 뿐이다. 이것을 알면 "CPU는 낮은데 왜 느린가", "스레드를 늘렸는데 왜 더 느린가"에 답할 수 있다.

## 핵심 개념

### 스레드의 세 상태
```mermaid
stateDiagram-v2
    준비 --> 실행: 차례가 옴
    실행 --> 준비: 시간이 다 됨
    실행 --> 대기: DB 응답이나 잠금을 기다림
    대기 --> 준비: 기다리던 일이 끝남
```

DB를 기다리는 스레드는 CPU를 쓰지 않는다. 웹 서버의 스레드는 대부분 이 상태다. 줄을 서는 것은 **준비** 상태의 스레드다.

### 차례를 정하는 방법
| 방법 | 정하는 법 | 약한 곳 |
|---|---|---|
| 온 순서(FCFS) | 먼저 온 것부터 끝까지 | 긴 일 뒤에서 모두 기다린다 |
| 짧은 일 먼저(SJF) | 가장 짧은 것부터 | 길이를 미리 모른다. 긴 일이 굶을 수 있다 |
| 돌아가며(RR) | 조금씩 번갈아 | 바꾸는 비용이 든다 |
| 우선순위 | 급한 것부터 | 낮은 것이 굶는다. 기다린 만큼 올려 준다 |

같은 세 가지 일을 네 가지로 돌려 본다. 모두 동시에 왔고, 바꾸는 비용은 없다고 친다.

```java
import java.util.*;

public class Scheduling {
    record Job(String name, int need) {}

    static void run(String how, List<Job> jobs, int slice) {
        Deque<Job> line = new ArrayDeque<>(jobs);
        Map<String, Integer> left = new HashMap<>(), first = new TreeMap<>(), end = new TreeMap<>();
        jobs.forEach(j -> left.put(j.name(), j.need()));
        int now = 0;
        while (!line.isEmpty()) {
            Job j = line.poll();
            first.putIfAbsent(j.name(), now);
            int t = Math.min(slice, left.get(j.name()));
            now += t;
            if (left.merge(j.name(), -t, Integer::sum) > 0) line.add(j);       // 남았으면 줄 뒤로
            else end.put(j.name(), now);
        }
        double wait = jobs.stream().mapToInt(j -> end.get(j.name()) - j.need()).average().orElse(0);
        System.out.printf("%s 첫 실행 %s, 끝 %s, 평균 대기 %.1f%n", how, first, end, wait);
    }
    public static void main(String[] args) {
        List<Job> jobs = List.of(new Job("A", 10), new Job("B", 2), new Job("C", 2));
        List<Job> shortFirst = jobs.stream().sorted(Comparator.comparingInt(Job::need)).toList();
        run("온 순서", jobs, Integer.MAX_VALUE);
        run("짧은 것", shortFirst, Integer.MAX_VALUE);
        run("돌아가며 1", jobs, 1);
        run("돌아가며 4", jobs, 4);
        // 온 순서 첫 실행 {A=0, B=10, C=12}, 끝 {A=10, B=12, C=14}, 평균 대기 7.3
        // 짧은 것 첫 실행 {A=4, B=0, C=2}, 끝 {A=14, B=2, C=4}, 평균 대기 2.0
        // 돌아가며 1 첫 실행 {A=0, B=1, C=2}, 끝 {A=14, B=5, C=6}, 평균 대기 3.7
        // 돌아가며 4 첫 실행 {A=0, B=4, C=6}, 끝 {A=14, B=6, C=8}, 평균 대기 4.7
    }
}
```

"짧은 것 먼저"가 평균 대기는 가장 짧지만 A는 맨 뒤로 밀린다. "돌아가며 1"은 모두가 일찍 **시작**한다. 사람이 쓰는 화면에는 빨리 반응하는 것이, 밤에 도는 계산에는 덜 바꾸는 것이 중요하다.

### 바꾸는 데도 값이 든다
CPU가 스레드를 바꾸는 일을 **컨텍스트 스위치**라고 한다. 하던 자리를 적고 새것을 불러오는 데 시간이 들고, CPU 캐시에 있던 자료도 쓸모가 줄어든다([컴퓨터 구조](컴퓨터%20구조.md)). 그래서 계산만 하는 스레드를 CPU 수보다 훨씬 많이 만들면 오히려 느려질 수 있다.

### 요즘 리눅스
리눅스는 공평하게 나누던 CFS에서 **EEVDF**로 옮겨 가는 중이다(6.6부터). 각 스레드가 받아야 할 몫보다 덜 받았는지를 보고, 그런 것 중 **가상의 마감이 가장 빠른 것**을 고른다. 짧게 자주 반응해야 하는 일을 덜 기다리게 하려는 것이다. 이름을 외우기보다 "공평함과 빠른 반응을 함께 맞추려 한다"고 알면 충분하다.

`nice` 값으로 몫을 조금 조절할 수 있다. 백업처럼 급하지 않은 일은 `nice -n 10 ./backup.sh`로 양보시킨다.

### 백엔드에서 만나는 모습
- **계산이 많은 일**의 스레드는 CPU 수 근처에서 시작한다. **기다림이 많은 일**은 더 늘릴 수 있지만 DB 연결 수 같은 다른 한도가 먼저 온다. 정답은 재서 찾는다.
- **컨테이너의 CPU 제한**: 쿠버네티스에서 제한을 `1`로 두면 대개 아주 짧은 구간마다 쓸 수 있는 시간이 정해진다. 여러 스레드가 한꺼번에 써 버리면 **남은 구간은 멈춘다**(throttling). 평균 CPU가 낮은데도 가끔 느리다면 이것을 본다.
- **작업 큐도 같다.** 10분짜리 엑셀 만들기 뒤에 1초짜리 메일이 줄을 서면 온 순서 방식의 문제가 그대로 나온다. 긴 일과 짧은 일의 큐를 나눈다.

리눅스의 부하 평균(load average)은 실행 중이거나 준비된 것에 더해 디스크 등을 기다리는 일부까지 센다. 숫자가 크다고 꼭 CPU가 모자란 것은 아니다.

## 실무에서 자주 하는 실수
- **느리면 스레드부터 늘린다.** CPU가 이미 가득하면 줄만 길어진다.
- **우선순위로 순서를 지키려 한다.** Java의 `Thread.setPriority`는 부탁일 뿐이다. 앞일이 끝난 뒤에 해야 하면 `join`이나 `CountDownLatch`를 쓴다. 잠금은 함께 못 들어가게 할 뿐 순서는 정하지 않는다.
- **바쁘게 확인하며 기다린다.** `while (!done) {}`은 CPU를 다 쓴다. 기다렸다가 깨우는 도구를 쓴다([동기화와 교착상태](동기화와%20교착상태.md)).

## 스스로 확인할 질문
1. CPU 사용률이 20%인데 응답이 느리다. 스레드들은 어느 상태일 가능성이 큰가?
2. 돌아가며 방식에서 한 번에 주는 시간을 아주 짧게 하면 무엇이 좋아지고 나빠지는가?
3. 급한 작업만 계속 들어온다. 덜 급한 작업을 굶기지 않으려면?

<details>
<summary>해설 보기</summary>

1. 대기 상태다. DB, 외부 API, 잠금, 연결 풀을 본다. 컨테이너라면 CPU 제한에 걸려 멈추는지도 확인한다.
2. 첫 반응은 빨라지지만 바꾸는 비용의 비중이 커진다.
3. 오래 기다릴수록 순위를 올리거나, 덜 급한 것만 처리하는 몫을 따로 둔다.

</details>

## 이어서 읽기
- [프로세스와 스레드](프로세스와%20스레드.md)
- [컴퓨터 구조](컴퓨터%20구조.md)
- [Java 동시성](../Language/Java%20동시성.md)

## Reference
확인 날짜: 2027-01-01 (예시는 Java 17에서 실행)
- [Linux 커널 문서 - EEVDF](https://docs.kernel.org/scheduler/sched-eevdf.html)
- [Linux 커널 문서 - CFS](https://docs.kernel.org/scheduler/sched-design-CFS.html)
- [쿠버네티스 - 자원 관리](https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/)
