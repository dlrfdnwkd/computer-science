# Git 협업

> **한 줄 요약**: 짧은 브랜치에서 작업하고, 작은 PR로 자주 합친다. 이미 공유한 기록은 다시 쓰지 말고 되돌리는 커밋을 더한다.

## 왜 필요한가
2주 동안 따로 작업한 브랜치를 합치면 충돌이 쏟아지고, 1,000줄짜리 PR은 아무도 제대로 읽지 못한다. Git 명령보다 **일을 작게 나누는 습관**이 더 큰 차이를 만든다.

## 핵심 개념

### 기본 흐름
```mermaid
flowchart LR
    A[main에서<br>브랜치 만들기] --> B[작게 커밋] --> C[PR] --> D[자동 검사<br>+ 리뷰] --> E[main에 합치기] --> F[브랜치 삭제]
```

```bash
git switch main && git pull
git switch -c feature/order-cancel
# ... 작업 ...
git add src/order          # 관련된 파일만
git commit -m "주문 취소 API 추가"
git push -u origin feature/order-cancel
```

### merge와 rebase
| | merge | rebase |
|---|---|---|
| 하는 일 | 두 갈래를 합치는 커밋을 만든다 | 내 커밋을 최신 커밋 뒤에 **새로 만들어** 붙인다 |
| 기록 | 갈라졌던 모습이 남는다 | 한 줄로 깔끔하다 |
| 조심할 점 | 기록이 복잡해질 수 있다 | 커밋 ID가 바뀐다 |

**다른 사람이 가져가 작업했을 수 있는 커밋은 rebase하지 않는다.** 나만 쓰는 브랜치라면 괜찮고, 그때 올릴 때는 `--force` 대신 `--force-with-lease`를 쓴다. 그 사이 다른 사람이 올린 커밋이 있으면 멈춰 준다. 다만 직전에 `git fetch`를 했다면 그 커밋을 이미 아는 것으로 보고 덮어쓸 수 있으니, 무엇이 올라왔는지 먼저 본다.

### 되돌리기
| 상황 | 명령 | 조심할 점 |
|---|---|---|
| 아직 `git add`하지 않은 변경 버리기 | `git restore 파일` | 되살릴 수 없다 |
| 이미 `git add`한 변경까지 버리기 | `git restore --staged --worktree 파일` | 되살리기 어렵다 |
| 올리기 전 마지막 커밋 고치기 | `git commit --amend` | 이미 올렸다면 쓰지 않는다 |
| 올리기 전 커밋 취소, 변경은 남기기 | `git reset --soft HEAD~1` | |
| **이미 올린 커밋 되돌리기** | `git revert 커밋` | 반대로 바꾸는 새 커밋을 만들어 안전하다. 병합 커밋은 `git revert -m 1 커밋` |
| 커밋을 잃어버린 것 같을 때 | `git reflog` | 한동안은 기록이 남아 찾을 수 있다 |

### 좋은 PR
- **한 가지 일만** 담는다. 리팩터링과 기능 추가를 나눈다.
- 설명에 **왜** 바꾸는지, 어떻게 확인했는지 적는다. 무엇을 바꿨는지는 코드에 있다.
- 리뷰할 때는 사람이 아니라 코드를 말한다. 꼭 고쳐야 할 것과 취향을 구분해 적는다.

## 실무에서 자주 하는 실수
- **비밀번호나 키를 커밋한다.** 지우는 커밋을 더해도 기록에 남는다. **키부터 폐기하고 새로 발급받는다.** `.gitignore`와 자동 검사로 미리 막는다.
- **`git add .`를 습관처럼 쓴다.** 올리면 안 되는 파일이 섞인다. 커밋 전에 `git diff --staged`로 본다.
- **충돌이 나면 한쪽을 통째로 고른다.** 동료의 수정이 조용히 사라진다. 양쪽의 의도를 보고 합친 뒤 테스트를 돌린다.
- **커밋 메시지가 "수정"이다.** 몇 달 뒤 이유를 찾는 사람은 보통 나다.

## 스스로 확인할 질문
1. 이미 `main`에 올라간 커밋에 문제가 있다. `reset`과 `revert` 중 무엇을 쓰는가? 왜?
2. rebase한 뒤 `git push`가 거절되는 이유는?
3. 실수로 API 키를 올렸다. 가장 먼저 할 일은?

<details>
<summary>해설 보기</summary>

1. `revert`다. 잘못을 되돌리는 새 커밋을 만들어 다른 사람의 기록과 어긋나지 않는다. `reset` 뒤에 강제로 올리면 남의 커밋이 사라질 수 있다.
2. rebase는 커밋을 새로 만들어 원격의 기록과 갈라진다. 나만 쓰는 브랜치라면 `--force-with-lease`로 올린다. 그사이 다른 사람이 올린 것이 있으면 막아 준다. 단, 방금 `git fetch`를 했다면 막지 못할 수 있으니 무엇이 올라왔는지 먼저 본다.
3. 키를 **폐기하고 새로 발급**한다. 기록에서 지우는 것은 그다음이다. 올라간 순간 이미 복사됐다고 본다. 쓰인 흔적이 있는지도 확인한다.

</details>

## 이어서 읽기
- [테스트](../Backend/테스트.md)
- [컨테이너와 배포](../Backend/컨테이너와%20배포.md)
- [CI와 CD](../Backend/CI와%20CD.md)

## Reference
확인 날짜: 2026-12-26
- [Pro Git - Rebasing](https://git-scm.com/book/en/v2/Git-Branching-Rebasing)
- [git push - force-with-lease](https://git-scm.com/docs/git-push)
- [git restore](https://git-scm.com/docs/git-restore)
- [git revert](https://git-scm.com/docs/git-revert)
- [GitHub Docs - GitHub flow](https://docs.github.com/en/get-started/using-github/github-flow)
- [GitHub Docs - Removing sensitive data from a repository](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository)
