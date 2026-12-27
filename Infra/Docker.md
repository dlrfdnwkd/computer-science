# Docker

> **한 줄 요약**: Docker는 앱과 실행에 필요한 것을 **이미지**라는 한 묶음으로 만들고, 그것을 **컨테이너**로 실행한다. 이미지는 붕어빵 틀, 컨테이너는 붕어빵이다. 틀은 그대로 두고 몇 개든 찍어 낸다.

## 왜 필요한가
새 PC에서 프로젝트를 켜려면 Java 버전, DB, 설정을 하나하나 맞춰야 한다. 서버에서도 같은 일을 또 한다. Docker를 쓰면 `docker compose up` 한 번으로 모두 같은 환경이 된다. 배포도 "이 이미지를 실행한다"로 단순해진다.

이 글은 개념과 매일 쓰는 명령을 다룬다. 서비스를 끊지 않고 바꾸는 방법은 [컨테이너와 배포](../Backend/컨테이너와%20배포.md)에 있다.

## 핵심 개념

### 용어 한눈에
| 용어 | 뜻 | 비유 |
|---|---|---|
| 이미지 | 실행에 필요한 파일 묶음. 바뀌지 않는다 | 붕어빵 틀 |
| 컨테이너 | 이미지로 실행한 프로세스 | 붕어빵 |
| Dockerfile | 이미지를 만드는 순서 | 틀 설계도 |
| 레지스트리 | 이미지를 올리고 받는 곳(Docker Hub 등) | 창고 |
| 볼륨 | 컨테이너가 사라져도 남는 저장 공간 | 따로 둔 금고 |
| 네트워크 | 컨테이너끼리 이름으로 부르는 길 | 내선 전화 |

### 컨테이너는 작은 컴퓨터가 아니다
컨테이너는 **격리된 프로세스**다. 리눅스의 두 기능으로 만든다.

- **네임스페이스**: 무엇이 보이는지 나눈다. 자기 프로세스, 자기 파일, 자기 네트워크만 보인다.
- **cgroup**: 얼마나 쓸 수 있는지 나눈다. CPU와 메모리의 한도다.

커널은 호스트의 것을 함께 쓴다. 그래서 가상 머신보다 빨리 뜨고, 대신 격리는 약하다. Windows나 Mac에서는 Docker Desktop이 작은 리눅스 가상 머신을 띄우고 그 안에서 돌린다.

### 이미지는 층으로 쌓인다
Dockerfile의 명령이 한 층씩 쌓인다. 다시 만들 때는 바뀌지 않은 층을 **캐시에서 꺼내 쓴다.** 한 층이 바뀌면 **그 뒤는 모두 다시** 만든다. 순서가 중요한 까닭을 흉내 내 본다.

```java
import java.util.*;

public class LayerCache {
    static final Set<String> cache = new HashSet<>();

    // steps: {명령, 그 명령이 읽는 파일의 내용}
    static String build(String[][] steps) {
        List<String> ran = new ArrayList<>();
        String key = "";
        for (String[] s : steps) {
            key = key + "/" + s[0] + ":" + s[1];            // 앞의 층까지 모두 열쇠에 들어간다
            if (cache.add(key)) ran.add(s[0]);
        }
        return ran.isEmpty() ? "모두 캐시" : "실행: " + String.join(", ", ran);
    }

    static String[][] slow(String src, String deps) {
        return new String[][]{{"전체 복사", src + deps}, {"라이브러리 받기", ""}, {"빌드", ""}};
    }
    static String[][] fast(String src, String deps) {
        return new String[][]{{"목록만 복사", deps}, {"라이브러리 받기", ""}, {"소스 복사", src}, {"빌드", ""}};
    }

    public static void main(String[] args) {
        build(slow("코드1", "목록1"));
        System.out.println(build(slow("코드2", "목록1")));      // 실행: 전체 복사, 라이브러리 받기, 빌드
        cache.clear();
        build(fast("코드1", "목록1"));
        System.out.println(build(fast("코드2", "목록1")));      // 실행: 소스 복사, 빌드
        System.out.println(build(fast("코드2", "목록1")));      // 모두 캐시
    }
}
```

코드 한 줄을 고쳤을 뿐인데 첫 방법은 라이브러리를 다시 받는다. **잘 안 바뀌는 것을 위에, 자주 바뀌는 것을 아래에** 둔다.

```dockerfile
FROM node:26-slim
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY . .
USER node
CMD ["node", "server.js"]
```

**지운 파일도 아래층에 남는다.** 앞 층에서 비밀번호를 복사하고 뒤에서 `rm`해도 꺼낼 수 있다. 처음부터 넣지 않는다.

### 매일 쓰는 명령
```bash
docker build -t shop:1.0 .                       # 이미지 만들기
docker run -d --name shop -p 8080:3000 shop:1.0  # 내 PC의 8080 → 컨테이너의 3000
docker ps -a                                     # 멈춘 것까지 보기
docker logs -f shop                              # 로그 따라 보기
docker exec -it shop sh                          # 안에 들어가 보기
docker stop shop && docker rm shop               # 멈추고 지우기
docker system df                                 # 무엇이 디스크를 차지하나
```

`docker system prune -a --volumes`는 **멈춘 컨테이너**, 쓰지 않는 이미지와 네트워크, 빌드 캐시, 이름 없는 볼륨을 **지운다.** 멈춰 둔 컨테이너 안의 데이터도 사라지니, 실행할 때 나오는 목록을 먼저 읽는다.

### 데이터는 밖에 둔다
컨테이너 안에 쓴 파일은 컨테이너를 지우면 함께 사라진다.

| 방법 | 쓰는 때 |
|---|---|
| 볼륨 `-v shop-db:/var/lib/data` | DB 데이터. Docker가 자리를 관리한다 |
| 바인드 마운트 `-v ./src:/app/src` | 개발 중 내 폴더를 그대로 보여 줄 때 |
| tmpfs | 디스크에 남기고 싶지 않은 임시 파일 |

### 컨테이너끼리 부르기
같은 사용자 정의 네트워크에 있으면 **이름이 곧 주소**다. 가장 많이 헷갈리는 것은 `localhost`다. 컨테이너 안의 `localhost`는 내 PC가 아니라 **그 컨테이너 자신**이다. 앱에서 DB를 부를 때는 `localhost:5432`가 아니라 `db:5432`로 적는다.

### Compose: 여러 개를 한 번에
```yaml
services:
  app:
    build: .
    ports: ["8080:3000"]
    environment:
      DB_HOST: db                       # 서비스 이름이 주소다
      DB_PASSWORD: ${DB_PASSWORD}       # 값은 .env에 두고 Git에 올리지 않는다
    depends_on:
      db:
        condition: service_healthy      # 켜진 것이 아니라 준비된 것을 기다린다
  db:
    image: postgres:18
    environment:
      POSTGRES_PASSWORD: ${DB_PASSWORD}
    volumes: ["db-data:/var/lib/postgresql"]
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U postgres"]
      interval: 5s
      retries: 10
volumes:
  db-data:
```

`depends_on`만 적으면 DB가 **켜지기만** 기다린다. 아직 연결을 받지 못하는 때에 앱이 붙으려다 죽는다. `healthcheck`와 함께 쓴다. 그래도 운영 중에 DB가 다시 뜰 수 있으니 앱의 재연결도 필요하다.

볼륨 경로는 이미지마다 다르다. PostgreSQL 이미지는 18부터 `/var/lib/postgresql`이고, **17까지는 `/var/lib/postgresql/data`** 다. 틀리게 붙이면 오류 없이 데이터가 사라질 수 있으니 이미지 설명을 확인한다.

`docker compose up -d`로 켜고 `docker compose down`으로 끈다. **`down -v`는 볼륨까지 지운다.**

## 실무에서 자주 하는 실수
- **컨테이너에 들어가 고친다.** 다시 만들면 사라진다. Dockerfile을 고쳐 다시 만든다.
- **`-p 5432:5432`로 DB를 연다.** 기본으로 모든 주소에 열려 같은 네트워크의 남도 들어올 수 있다. `-p 127.0.0.1:5432:5432`로 내 PC에만 연다.
- **`/var/run/docker.sock`을 컨테이너에 넘긴다.** 그 컨테이너가 호스트를 통째로 다룰 수 있게 된다.
- **`.dockerignore`가 없다.** `.git`, `node_modules`, `.env`까지 이미지에 들어간다.
- **한 컨테이너에 앱과 DB를 함께 넣는다.** 앱만 새로 띄울 수 없다. 하나에 한 가지 일만 시킨다.

## 스스로 확인할 질문
1. 소스 한 줄만 고쳤는데 빌드마다 라이브러리를 새로 받는다. 무엇을 바꾸는가?
2. 앱 컨테이너에서 `localhost:5432`로 DB에 붙지 못한다. 왜 그런가?
3. 컨테이너를 지우고 다시 만들었더니 DB가 비었다. 무엇이 빠졌는가?

<details>
<summary>해설 보기</summary>

1. 라이브러리 목록 파일만 먼저 복사해 설치하고, 소스는 그 뒤에 복사한다. 목록이 그대로면 설치한 층을 다시 쓴다.
2. 컨테이너의 `localhost`는 자기 자신이다. 같은 네트워크에 두고 DB의 서비스 이름으로 부른다. 내 PC에서 도는 DB라면 Docker Desktop에서는 `host.docker.internal`을 쓴다.
3. 볼륨이다. 볼륨 없이 쓴 데이터는 컨테이너와 함께 사라진다. 볼륨을 붙였다면 경로가 DB가 실제로 쓰는 곳과 맞는지 본다.

</details>

## 이어서 읽기
- [컨테이너와 배포](../Backend/컨테이너와%20배포.md)
- [쿠버네티스 기초](../Backend/쿠버네티스%20기초.md)
- [쿠버네티스 깊이 보기](쿠버네티스%20깊이%20보기.md)
- [프로세스와 스레드](../OS/프로세스와%20스레드.md)
- [Terraform](Terraform.md)

## Reference
확인 날짜: 2026-12-27 (Java 예시는 실행했다. Docker 명령과 설정 파일은 실행하지 못해 공식 문서와 대조했다)
- [Docker - 컨테이너란](https://docs.docker.com/learn/content/what-is-a-container/)
- [Docker - 이미지 층과 빌드 캐시](https://docs.docker.com/learn/content/how-image-layers-and-the-build-cache-work/)
- [docker system prune](https://docs.docker.com/reference/cli/docker/system/prune/)
- [Docker - Storage](https://docs.docker.com/engine/storage/)
- [Docker - Networking](https://docs.docker.com/engine/network/)
- [PostgreSQL 공식 이미지 설명](https://hub.docker.com/_/postgres)
- [Docker Compose - Startup order](https://docs.docker.com/compose/how-tos/startup-order/)
