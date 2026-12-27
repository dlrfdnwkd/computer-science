# CI와 CD

> **한 줄 요약**: 올릴 때마다 자동으로 검사하고(CI), 검사를 통과한 것을 같은 방법으로 배포한다(CD). 사람이 기억해야 하는 일을 줄이는 것이 목적이다.

## 왜 필요한가
"제 PC에서는 됐는데요"와 "배포 순서를 아는 사람이 휴가예요"를 없앤다. 자주, 작게 배포할수록 문제가 생겼을 때 원인을 찾기 쉽다.

## 핵심 개념

### 용어
| | 뜻 |
|---|---|
| CI(지속적 통합) | 변경을 자주 합치고, 그때마다 빌드와 테스트를 자동으로 돌린다 |
| 지속적 전달(Delivery) | 언제든 배포할 수 있는 상태로 둔다. 배포는 **사람이 누른다** |
| 지속적 배포(Deployment) | 검사를 통과하면 **자동으로** 운영에 나간다 |

### 흐름
```mermaid
flowchart LR
    A[PR] --> B[빌드·테스트<br>정적 검사] --> C[main에 합침] --> D[이미지를<br>한 번 만들기] --> E[검증 환경] --> F[운영]
```

**한 번 만든 것을 그대로 옮긴다.** 환경마다 새로 빌드하면 검증한 것과 다른 것이 운영에 나갈 수 있다. 환경마다 다른 값은 설정으로 넣는다.

### GitHub Actions 예
```yaml
name: ci
on:
  pull_request:
  push:
    branches: [main]

permissions:
  contents: read          # 필요한 권한만

jobs:
  test:
    runs-on: ubuntu-latest
    timeout-minutes: 15   # 멈춘 작업이 계속 돌지 않게
    steps:
      - uses: actions/checkout@<커밋 SHA>
      - uses: actions/setup-java@<커밋 SHA>
        with:
          distribution: temurin
          java-version: "21"
          cache: gradle
      - run: ./gradlew build
```

외부 액션을 태그(`@v4`)로만 적으면 나중에 다른 코드로 바뀔 수 있다. 그래서 실행할 커밋을 고정한다.

- GitHub가 먼저 권하는 방법은 **워크플로 lockfile**(`.github/workflows/actions.lock`)이다. 액션이 다시 부르는 액션까지 고정한다. `gh actions-lock`으로 만들고 손으로 고치지 않는다.
- 쓸 수 없다면 위 예시처럼 **전체 커밋 SHA**로 적는다. 옆에 버전을 주석으로 남기고, Dependabot 같은 도구로 갱신한다.

### Jenkins와 견주기
Jenkins는 **직접 설치해 운영하는** CI 서버다. 사내망 안에서만 빌드해야 하거나 이미 잘 돌고 있는 곳에서 많이 만난다.

| | GitHub Actions | Jenkins |
|---|---|---|
| 서버 | GitHub이 맡는다(직접 둘 수도 있다) | 우리가 설치하고 고친다 |
| 설정 파일 | `.github/workflows/*.yml` | `Jenkinsfile` |
| 기능 더하기 | 액션 | 플러그인. 업데이트와 취약점도 우리 몫이다 |

```groovy
pipeline {
    agent { label 'linux' }
    options { timeout(time: 20, unit: 'MINUTES') }
    stages {
        stage('검사') { steps { sh './gradlew test' } }
        stage('배포') {
            when { branch 'main' }
            steps { sh './deploy.sh' }
        }
    }
    post { always { junit 'build/test-results/**/*.xml' } }
}
```

- `when { branch ... }`는 **Multibranch Pipeline**에서만 동작한다. 다른 종류의 작업에서는 배포가 건너뛰어질 수 있다. `junit`은 JUnit 플러그인이 필요하다.
- 화면에서 만든 작업은 기본으로는 누가 왜 바꿨는지 남지 않는다. `Jenkinsfile`로 저장소에 둔다.
- 빌드는 Jenkins 본체(컨트롤러)가 아니라 **에이전트**에서 돌린다. 본체에서 돌리면 빌드 코드가 Jenkins의 비밀값과 설정에 손댈 수 있다.
- 잘 돌고 있다면 유행 때문에 옮길 필요는 없다. 돌보는 시간이 아까워질 때 옮긴다. (이 예시는 실행하지 못했다.)

### 비밀값 지키기
CI는 배포 권한을 가진 곳이라 공격자가 노린다.

- 비밀값은 저장소가 아니라 CI의 비밀값 저장소에 둔다. 가능하면 오래 가는 키 대신 그때마다 짧게 발급받는 방식(OIDC)을 쓴다.
- PR 제목이나 브랜치 이름처럼 **밖에서 정할 수 있는 값을 스크립트에 바로 넣지 않는다.** 명령으로 실행될 수 있다. 환경 변수로 넘기고 따옴표로 감싼다.
- 외부에서 온 PR의 코드가 비밀값에 닿지 않게 한다. `pull_request_target`은 원리를 알기 전에는 쓰지 않는다.

### 배포와 공개를 나누기
**기능 플래그**를 쓰면 코드는 먼저 배포하고, 기능은 나중에 일부 사용자부터 켤 수 있다. 문제가 생기면 다시 배포하지 않고 끈다. 다 쓴 플래그는 지운다. 남겨 두면 조건문만 쌓인다.

## 실무에서 자주 하는 실수
- **검사가 30분 걸린다.** 아무도 기다리지 않게 된다. 빠른 검사를 먼저 돌리고, 나눠서 동시에 돌린다.
- **실패해도 합칠 수 있다.** 통과해야만 합칠 수 있게 저장소 규칙으로 정한다.
- **금요일 저녁에 큰 배포를 한다.** 지켜볼 사람이 있을 때 작게 한다.
- **배포가 끝나면 끝났다고 본다.** 오류율과 응답 시간을 잠시 지켜본다. 되돌리는 방법을 배포 전에 확인한다.
- **DB 변경과 코드 변경을 한 번에 낸다.** 옛 코드와 새 코드가 함께 도는 시간이 있다. [컨테이너와 배포](컨테이너와%20배포.md)의 순서를 따른다.

## 스스로 확인할 질문
1. 지금 우리 팀에서 배포하는 방법을 아는 사람은 몇 명인가?
2. 검증 환경에서 통과한 것과 운영에 나간 것이 정말 같은 파일인가?
3. PR 제목을 `echo "${{ github.event.pull_request.title }}"`로 출력하면 왜 위험한가?

<details>
<summary>해설 보기</summary>

1. 한 명이라면 그 사람이 없을 때 고칠 수도 되돌릴 수도 없다. 순서를 파이프라인에 담으면 누구나 같은 방법으로 배포할 수 있다.
2. 환경마다 따로 빌드하면 다를 수 있다. 한 번 만든 이미지의 해시(digest)를 검증과 운영에서 비교한다. 설정만 환경마다 다르게 넣는다.
3. 제목이 스크립트의 일부로 그대로 끼워진다. 제목에 명령을 넣으면 빌드 서버에서 실행되어 비밀값이 새어 나갈 수 있다. 환경 변수로 넘기고 `"$TITLE"`처럼 쓴다.

</details>

## 이어서 읽기
- [컨테이너와 배포](컨테이너와%20배포.md)
- [관측성](관측성.md)
- [의존성 관리](../Design/의존성%20관리.md)
- [설정과 비밀값](설정과%20비밀값.md)

## Reference
확인 날짜: 2026-12-26
- [GitHub Docs - Understanding GitHub Actions](https://docs.github.com/en/actions/get-started/understand-github-actions)
- [GitHub Docs - Secure use reference](https://docs.github.com/en/actions/reference/security/secure-use)
- [GitHub Docs - Workflow dependency lockfiles](https://docs.github.com/en/actions/concepts/security/workflow-dependency-lockfiles)
- [GitHub Docs - OpenID Connect](https://docs.github.com/en/actions/concepts/security/openid-connect)
- [Jenkins - Pipeline](https://www.jenkins.io/doc/book/pipeline/)
- [Jenkins - Pipeline Syntax](https://www.jenkins.io/doc/book/pipeline/syntax/)
- [Jenkins - Controller Isolation](https://www.jenkins.io/doc/book/security/controller-isolation/)
