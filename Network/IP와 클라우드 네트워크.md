# IP와 클라우드 네트워크

> **한 줄 요약**: 밖에서 닿아야 하는 것만 공개된 곳에 두고, 나머지는 안쪽에 숨긴다. 연결이 안 될 때는 **주소 → 포트 → 길과 방화벽 → 듣는 주소** 순서로 본다.

## 왜 필요한가
"앱에서 DB에 접속이 안 돼요"의 원인은 대부분 코드가 아니라 네트워크 설정이다. 반대로 급하다고 DB를 인터넷에 열어 두면 사고가 난다.

## 핵심 개념

### 사설 IP와 공인 IP
사설 IP는 안쪽 네트워크에서만 쓰고 인터넷에서는 바로 찾아올 수 없다.

| 사설 대역 | 범위 |
|---|---|
| `10.0.0.0/8` | 10.0.0.0 ~ 10.255.255.255 |
| `172.16.0.0/12` | 172.16.0.0 ~ 172.31.255.255 |
| `192.168.0.0/16` | 192.168.0.0 ~ 192.168.255.255 |

`127.0.0.1`(localhost)은 **자기 자신**이다. 컨테이너 안에서 `localhost`는 그 컨테이너이지 내 PC나 옆 컨테이너가 아니다.

### CIDR: `/24`는 무슨 뜻인가
앞에서부터 고정된 비트 수다. IPv4는 32비트이므로 남은 비트만큼 주소를 쓴다.

| 표기 | 주소 수 |
|---|---|
| `/32` | 1개 (딱 그 주소) |
| `/24` | 256개 |
| `/16` | 65,536개 |
| `0.0.0.0/0` | 전체 (**누구나**) |

클라우드는 이 중 몇 개를 미리 쓴다. AWS는 서브넷마다 5개라서 `/24`에서 251개를 쓸 수 있다.

```java
import java.util.stream.Stream;

public class Cidr {
    static long toNumber(String ip) {                       // 10.0.1.77 -> 32비트 숫자
        return Stream.of(ip.split("\\.")).mapToLong(Long::parseLong).reduce(0, (a, b) -> a * 256 + b);
    }

    static long size(String cidr) {                         // /24라면 뒤의 8비트가 자유롭다
        return 1L << (32 - Integer.parseInt(cidr.split("/")[1]));
    }

    static long first(String cidr) {
        long size = size(cidr);
        return toNumber(cidr.split("/")[0]) / size * size;
    }

    static boolean contains(String cidr, String ip) {
        long n = toNumber(ip);
        return n >= first(cidr) && n < first(cidr) + size(cidr);
    }

    static boolean overlaps(String a, String b) {
        return first(a) < first(b) + size(b) && first(b) < first(a) + size(a);
    }

    public static void main(String[] args) {
        System.out.println(size("10.0.1.0/24"));                        // 256
        System.out.println(contains("10.0.1.0/24", "10.0.1.77"));       // true
        System.out.println(contains("10.0.1.0/24", "10.0.2.77"));       // false
        System.out.println(overlaps("10.0.1.0/24", "10.0.0.0/16"));     // true
        // 겹치는 두 네트워크는 서로 연결하기 어렵다
    }
}
```

원리를 보이는 코드라 IPv4만 다루고 잘못된 주소를 거르지 않는다. 접근 제어에는 검증된 라이브러리를 쓴다.

나중에 연결할 네트워크끼리 대역이 겹치면 이어 붙이기 어렵다. 처음에 나눠 정한다.

### 흔한 클라우드 구성
```mermaid
flowchart LR
    U[사용자] --> LB
    subgraph VPC
        subgraph 공개 서브넷
            LB[로드 밸런서]
            NAT[NAT]
        end
        subgraph 비공개 서브넷
            A[앱 서버] --> D[(DB)]
        end
        LB --> A
        A -. 밖으로 나갈 때만 .-> NAT
    end
    NAT --> I[외부 API]
```

| 요소 | 하는 일 |
|---|---|
| VPC | 클라우드 안의 내 전용 네트워크 |
| 공개 서브넷 | 인터넷 게이트웨이로 가는 길이 있다 |
| 비공개 서브넷 | 그 길이 없다. 밖에서 바로 들어올 수 없다 |
| NAT | 비공개 서버가 **밖으로 나갈 때** 쓴다 |
| 보안 그룹 | 서버 앞의 방화벽. 허용한 것만 통과한다 |

(이름은 AWS 기준이다. 다른 클라우드에도 비슷한 것이 있다.)

보안 그룹은 IP 대신 **다른 보안 그룹**을 허용할 수 있다. "앱 그룹에서 온 5432만 DB에 허용"으로 쓰면 앱 서버가 늘거나 IP가 바뀌어도 고칠 것이 없다. 상태를 기억하므로 들어온 요청의 응답은 따로 열지 않아도 된다.

### 연결이 안 될 때 보는 순서
1. **주소**: 이름이 맞는 IP로 바뀌는가? `nslookup db.internal`
2. **포트**: 그 포트가 열려 있는가? `nc -vz db.internal 5432` (Windows는 `Test-NetConnection db.internal -Port 5432`)
   - 바로 거절되면 그 주소와 포트에서 듣는 앱이 없을 때가 많다(4번도 확인). 방화벽이 거절한 것일 수도 있다. 한참 뒤 시간 초과면 길이나 방화벽을 본다.
3. **길과 방화벽**: 서브넷의 라우팅, 보안 그룹의 들어오는 규칙
4. **듣는 주소**: 앱이 `127.0.0.1`에만 묶여 있으면 밖에서 못 들어온다. 컨테이너에서는 `0.0.0.0`으로 연다. 이때 호스트로 공개(`-p`)하는 포트는 꼭 필요한 것만 두고, 내 PC에서만 쓸 때는 `-p 127.0.0.1:5432:5432`처럼 묶는다.

시험은 **실제로 연결하는 그 서버에서** 한다. 내 PC에서 되는 것은 근거가 되지 않는다.

## 실무에서 자주 하는 실수
- **DB나 SSH를 `0.0.0.0/0`에 연다.** 곧 자동 공격이 들어온다. 비공개 서브넷에 두고, 관리 접속은 VPN이나 클라우드의 세션 접속 기능을 쓴다.
- **급해서 열고 닫지 않는다.** 임시 규칙에는 이유와 지울 날짜를 적는다.
- **IP를 코드에 적는다.** 다시 만들면 바뀐다. 이름(DNS)을 쓴다.
- **데이터 전송 비용을 잊는다.** NAT나 가용 영역 사이의 통신에 요금이 붙을 수 있다. 클라우드의 요금표를 확인한다.

## 스스로 확인할 질문
1. `10.0.3.0/24`와 `10.0.0.0/16`은 겹치는가?
2. 컨테이너 안의 앱이 `localhost:5432`로 DB에 접속하지 못한다. 왜일까?
3. 우리 서비스에서 인터넷에 열려 있는 포트는 무엇이고, 꼭 필요한가?

<details>
<summary>해설 보기</summary>

1. 겹친다. `10.0.0.0/16`은 `10.0`으로 시작하는 주소 전부라서 `10.0.3.x`를 포함한다. 두 네트워크를 연결할 계획이라면 겹치지 않게 나눠야 한다.
2. 컨테이너 안의 `localhost`는 컨테이너 자신이다. DB가 다른 컨테이너라면 같은 네트워크에 두고 서비스 이름으로 접속한다.
3. 보안 그룹과 방화벽에서 `0.0.0.0/0`이나 `::/0`(IPv6 전체)으로 열린 규칙을 찾는다. 보통 웹(443, 80)만 필요하다. DB와 SSH가 열려 있다면 먼저 닫을 후보다.

</details>

## 이어서 읽기
- [OSI 7계층](OSI%207계층.md)
- [컨테이너와 배포](../Backend/컨테이너와%20배포.md)
- [브라우저에 주소를 입력하면](브라우저에%20주소를%20입력하면.md)

## Reference
확인 날짜: 2026-12-26
- [RFC 1918 - Address Allocation for Private Internets](https://www.rfc-editor.org/rfc/rfc1918.html)
- [RFC 4632 - Classless Inter-domain Routing (CIDR)](https://www.rfc-editor.org/rfc/rfc4632.html)
- [AWS - Subnets for your VPC](https://docs.aws.amazon.com/vpc/latest/userguide/configure-subnets.html)
- [AWS - Subnet CIDR blocks](https://docs.aws.amazon.com/vpc/latest/userguide/subnet-sizing.html)
- [Docker - Port publishing](https://docs.docker.com/engine/network/port-publishing/)
- [AWS - Security groups](https://docs.aws.amazon.com/vpc/latest/userguide/vpc-security-groups.html)
