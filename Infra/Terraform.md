# Terraform

> **한 줄 요약**: 서버와 네트워크를 화면에서 누르지 않고 **파일에 적어** 만든다. Terraform은 적어 둔 모습과 지금 모습을 견줘 **차이만** 바꾼다. 가장 중요한 습관은 적용하기 전에 계획(plan)을 읽는 것이다.

## 왜 필요한가
화면에서 손으로 만든 서버는 누가 왜 그렇게 했는지 남지 않는다. 시험 환경과 운영 환경이 조금씩 달라지고, 망가지면 똑같이 다시 만들지 못한다. 파일로 적으면 코드처럼 리뷰하고, 되짚고, 하나 더 만들 수 있다.

## 핵심 개념

### 세 가지를 견준다
```mermaid
flowchart LR
    A[코드: 있어야 할 모습] --> P{계획}
    B[상태 파일: 지난번에 만든 것] --> P
    C[실제 클라우드] --> P
    P --> D[만들기 + / 고치기 ~ / 지우기 -]
```

```hcl
resource "aws_s3_bucket" "backup" {
  bucket = "example-backup"

  lifecycle {
    prevent_destroy = true      # 지우는 계획이면 오류로 멈춘다
  }
}
```

| 명령 | 하는 일 |
|---|---|
| `terraform init` | 필요한 플러그인을 받고 상태 저장소에 잇는다 |
| `terraform plan -out=plan.bin` | 무엇이 바뀔지 보여 주고 파일로 남긴다 |
| `terraform apply plan.bin` | **본 그대로** 적용한다 |

### 계획에서 볼 곳
- 맨 아래의 `destroy` 개수. 0이 아니면 까닭을 말할 수 있어야 한다.
- `-/+`와 "forces replacement". 고치는 것이 아니라 **지우고 새로 만든다.** DB라면 자료가 사라질 수 있다.
- 내가 손대지 않은 것의 변화. 누군가 화면에서 직접 고쳤거나, 플러그인·모듈의 버전이나 참조하는 값이 바뀌었을 수 있다. 까닭을 찾고 덮을지 코드에 옮길지 정한다.

### 여러 개를 만들 때: 번호 말고 이름
`count`로 만들면 이름이 번호다. 목록의 앞을 지우면 뒤가 모두 밀린다. 계획이 하는 일을 흉내 내 본다.

```java
import java.util.*;

public class PlanDemo {
    static List<String> plan(Map<String, String> now, Map<String, String> want) {
        List<String> out = new ArrayList<>();
        Set<String> all = new TreeSet<>(now.keySet());
        all.addAll(want.keySet());
        for (String key : all) {
            if (!now.containsKey(key)) out.add("+ " + key);
            else if (!want.containsKey(key)) out.add("- " + key);
            else if (!now.get(key).equals(want.get(key))) out.add("~ " + key + "(" + now.get(key) + "→" + want.get(key) + ")");
        }
        return out;
    }
    static Map<String, String> byNumber(List<String> names) {
        Map<String, String> m = new TreeMap<>();
        for (int i = 0; i < names.size(); i++) m.put("[" + i + "]", names.get(i));
        return m;
    }
    static Map<String, String> byName(List<String> names) {
        Map<String, String> m = new TreeMap<>();
        for (String n : names) m.put("[" + n + "]", n);
        return m;
    }
    public static void main(String[] args) {
        List<String> before = List.of("주문", "결제", "배송"), after = List.of("결제", "배송");      // 주문만 뺐다
        System.out.println("count: " + plan(byNumber(before), byNumber(after)));         // count: [~ [0](주문→결제), ~ [1](결제→배송), - [2]]
        System.out.println("for_each: " + plan(byName(before), byName(after)));          // for_each: [- [주문]]
    }
}
```

하나만 뺐는데 `count`에서는 남은 둘까지 바뀐다. 이름을 고칠 수 없는 자원이라면 지우고 새로 만든다. 서로 다른 것 여러 개는 `for_each`로 만든다.

코드에서 이름만 바꿔도 Terraform은 옛것을 지우고 새것을 만들려 한다. `moved` 블록으로 같은 것이라고 알려 준다.

### 상태 파일은 비밀이다
상태 파일에는 무엇을 만들었는지와 함께 **DB 첫 비밀번호 같은 값이 그대로** 들어갈 수 있다.

1. git에 올리지 않는다. `.gitignore`에 `*.tfstate*`와 계획 파일(`plan.bin`)을 넣는다. **계획 파일에도** 비밀값이 그대로 들어간다.
2. 여럿이 쓰면 원격 저장소에 두고, 암호화하고, 볼 수 있는 사람을 줄인다.
3. **잠금**을 켠다. 둘이 동시에 적용하면 상태가 망가진다. S3에서는 `use_lockfile = true`로 켜고, 예전의 DynamoDB 잠금은 없어질 예정이다.
4. 비밀값은 비밀값 저장소에 만들어 두고 주소만 넘긴다. `ephemeral`(1.10부터)과 자원의 쓰기 전용 인자(1.11부터, 예: `password_wo`)를 함께 쓰면 상태에 남지 않는다. 프로바이더(클라우드별 플러그인)가 지원해야 한다. `sensitive`는 화면에서 가릴 뿐이다.

### 나누기
운영과 시험, 네트워크와 앱을 한 상태에 넣지 않는다. 한 번의 실수가 닿는 곳을 줄이고 계획도 빨라진다. 같은 모양이 세 번쯤 되풀이되면 모듈로 묶는다. 처음부터 묶으면 읽기만 어려워진다.

이미 손으로 만든 것은 `import` 블록으로 들여온다. 들여온 뒤 계획이 "바뀔 것 없음"이 될 때까지 코드를 맞춘다.

### 사람 대신 CI에서
PR을 올리면 계획을 만들어 붙이고, 사람이 읽고 승인하면 **그 계획을** 적용한다. 계획에도 비밀값이 들어갈 수 있으니 공개 저장소에는 붙이지 않는다. CI의 권한은 필요한 만큼만 준다.

Terraform에서 갈라져 나온 오픈소스인 OpenTofu도 있다. 문법은 거의 같지만 새 기능은 서로 달라지고 있으니, 팀이 쓰는 도구와 버전을 고정한다.

## 실무에서 자주 하는 실수
- **`apply -auto-approve`를 습관으로 쓴다.** 계획을 읽지 않은 것이다.
- **`prevent_destroy`만 믿는다.** 코드에서 자원 **블록을 통째로 지우면** 이 설정도 함께 사라져 막지 못한다. DB에는 클라우드의 삭제 방지와 백업을 따로 켠다.
- **급해서 화면에서 고치고 잊는다.** 다음 적용 때 되돌아간다. 급한 불을 끈 뒤 코드에 옮긴다.
- **AI가 써 준 설정을 바로 적용한다.** 열린 포트, 모두에게 준 권한, 비싼 사양이 섞일 수 있다. 계획과 [비용](클라우드%20비용%20읽기.md)을 본다.

## 스스로 확인할 질문
1. 계획이 `1 to add, 0 to change, 1 to destroy`이고 대상이 운영 DB다. 무엇을 하겠는가?
2. 동료가 상태 파일을 지웠다. 실제 서버도 사라지는가?
3. 배포할 때 새 이미지로 바꾸는 일도 Terraform으로 해야 하는가?

<details>
<summary>해설 보기</summary>

1. 멈춘다. 새로 만들어지는 까닭(forces replacement가 붙은 항목)을 찾는다. 없다면 코드에서 이름만 바꾼 것인지 보고, 그렇다면 `moved`로 알려 준다. 피할 수 없다면 백업과 옮기는 절차를 따로 세운다.
2. 사라지지 않는다. 다만 Terraform이 자기가 만든 것임을 잊어, 다음 적용 때 모두 새로 만들려 한다. 원격 저장소의 이전 버전에서 되살린다. 그래서 버전 보관을 켜 둔다.
3. 꼭 그럴 필요는 없다. 자주 바뀌는 앱 배포는 CI/CD에 맡기고, 가끔 바뀌는 밑바탕을 Terraform에 두는 경우가 많다. 둘이 같은 값을 서로 덮지 않게 경계를 정한다.

</details>

## 이어서 읽기
- [Docker](Docker.md)
- [CI와 CD](../Backend/CI와%20CD.md)
- [설정과 비밀값](../Backend/설정과%20비밀값.md)

## Reference
확인 날짜: 2026-12-27 (Java 예시는 원리를 흉내 낸 것이고 실행했다. Terraform 명령과 설정은 실행하지 못해 공식 문서와 대조했다)
- [Terraform - State](https://developer.hashicorp.com/terraform/language/state)
- [Terraform - 민감한 값 다루기](https://developer.hashicorp.com/terraform/language/manage-sensitive-data)
- [Terraform - S3 백엔드와 잠금](https://developer.hashicorp.com/terraform/language/backend/s3)
- [Terraform - lifecycle](https://developer.hashicorp.com/terraform/language/meta-arguments/lifecycle)
- [Terraform - plan](https://developer.hashicorp.com/terraform/cli/commands/plan)
- [OpenTofu](https://opentofu.org/docs/intro/)
