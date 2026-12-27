# Next.js

> **한 줄 요약**: Next.js는 [React](React.md)에 **주소, 서버에서 그리기, 캐시**를 더한 프레임워크다. 처음 배울 때 가장 중요한 것은 이 코드가 **서버에서 도는지 브라우저에서 도는지**를 늘 아는 것이다.

## 왜 필요한가
React만으로 만들면 브라우저가 JavaScript를 모두 받은 뒤에야 화면을 그리고, 그다음에 자료를 부른다. 검색에 잘 걸려야 하거나 첫 화면이 중요한 서비스에서는 아쉽다. Next.js는 서버에서 먼저 그려 보내고, 움직여야 하는 곳만 브라우저에 맡긴다.

## 핵심 개념

### 폴더가 주소다
```
app/
  layout.tsx            모든 화면을 감싸는 틀
  page.tsx              /
  orders/
    page.tsx            /orders
    loading.tsx         불러오는 동안
    error.tsx           실패했을 때
    [id]/page.tsx       /orders/7
```

### 서버 컴포넌트와 클라이언트 컴포넌트
| | 서버 컴포넌트(기본) | 클라이언트 컴포넌트(`'use client'`) |
|---|---|---|
| 도는 곳 | 서버(또는 빌드할 때) | 브라우저. **첫 HTML을 만들 때는 서버에서도** 돈다 |
| 할 수 있는 것 | DB 조회, 비밀값 사용 | 클릭, `useState`, 브라우저 기능 |
| 브라우저로 가는 것 | 그린 결과만 | 코드도 함께 간다 |

```tsx
// app/orders/[id]/page.tsx - 서버에서 돈다
import { notFound } from 'next/navigation'
import { currentUser } from '@/lib/auth'
import { findOrderOf } from '@/lib/orders'
import { CancelButton } from './cancel-button'

export default async function Page({ params }: { params: Promise<{ id: string }> }) {
  const { id } = await params
  const user = await currentUser()
  if (!user) notFound()                      // 실제로는 로그인 화면으로 보낸다
  const order = await findOrderOf(user.id, id)   // 서버라서 바로 조회한다. 내 주문만 찾는다
  if (!order) notFound()
  return (
    <main>
      <h1>{order.product}</h1>
      <CancelButton id={order.id} />
    </main>
  )
}
```

```tsx
// app/orders/[id]/cancel-button.tsx - 브라우저에서 눌린다
'use client'
import { useTransition } from 'react'
import { cancelOrder } from './actions'

export function CancelButton({ id }: { id: string }) {
  const [pending, start] = useTransition()
  return (
    <button disabled={pending} onClick={() => start(async () => { await cancelOrder(id) })}>
      {pending ? '취소하는 중' : '주문 취소'}
    </button>
  )
}
```

`'use client'`는 **경계**다. 그 파일이 불러오는 것까지 모두 브라우저로 간다. 맨 위에 붙이면 화면 전체가 옮겨 가므로, 눌리는 작은 조각에만 붙인다.

경계를 넘기는 값은 **사용자가 볼 수 있다.** 주문 객체를 통째로 넘기면 화면에 쓰지 않는 항목까지 간다. 필요한 것만 골라 넘긴다. DB나 비밀값을 다루는 파일에는 `import 'server-only'`를 적어, 브라우저 쪽에서 불러오면 빌드가 실패하게 한다.

### 서버 함수는 공개된 API다
```ts
// app/orders/[id]/actions.ts
'use server'
import { revalidatePath } from 'next/cache'
import { currentUser } from '@/lib/auth'
import { cancelIfOwner } from '@/lib/orders'

export async function cancelOrder(id: string) {
  const user = await currentUser()
  if (!user) throw new Error('로그인이 필요합니다')
  if (typeof id !== 'string') throw new Error('잘못된 요청입니다')
  await cancelIfOwner(id, user.id)           // 내 주문일 때만 바꾼다
  revalidatePath(`/orders/${id}`)
}
```

함수처럼 부르지만 실제로는 `POST` 요청이다. 버튼을 숨겨도 **누구나 직접 부를 수 있다.** 함수 안에서 로그인, 권한, 입력을 모두 다시 확인한다. 앞의 화면에서 확인했다는 것은 소용없다. **조회할 때도** 똑같이 주인을 확인한다. 주소의 숫자는 누구나 바꿀 수 있다.

### 캐시: 가장 헷갈리는 곳
버전마다 기본값이 바뀌어 온 부분이라 인터넷의 옛 글이 맞지 않는 일이 많다. 확인일의 새 프로젝트는 **Cache Components** 방식이 켜진 채 만들어진다.

```tsx
import { cacheLife } from 'next/cache'

async function getProducts() {
  'use cache'                 // 이 결과를 다시 쓴다고 직접 적는다
  cacheLife('hours')
  return db.products.findMany()
}
```

| 자료 | 다루는 법 |
|---|---|
| 모두에게 같고 가끔 바뀜(상품 목록) | `'use cache'`와 `cacheLife` |
| 요청할 때마다 새로(내 주문) | `<Suspense>`로 감싸 나중에 채운다 |
| 고친 뒤 바로 보여야 함 | 서버 함수에서 `revalidatePath`를 부르거나, `cacheTag`로 이름을 붙여 두고 `updateTag`로 알린다 |
| 조금 늦게 바뀌어도 됨 | `revalidateTag(이름, 'max')`. 옛것을 먼저 보여 주고 뒤에서 새로 만든다 |

개인의 자료를 캐시할 때는 특히 조심한다. 누구의 것인지가 구분되지 않으면 남의 화면이 보인다.

### 언제 고르는가
| 만들 것 | 고르기 |
|---|---|
| 소개, 글, 쇼핑몰처럼 검색과 첫 화면이 중요 | Next.js가 잘 맞는다 |
| 로그인해야 쓰는 사내 도구 | React + Vite로 충분할 때가 많다 |
| 이미 스프링 백엔드가 있다 | 화면만 맡긴다. 업무 규칙을 두 곳에 두지 않는다 |
| 거의 움직이지 않는 글 | 더 단순한 정적 사이트 도구도 본다 |

서버가 하나 더 생긴다는 것도 값이다. 직접 운영하며 여러 대로 늘리면 캐시가 서버마다 따로 놀지 않게 맞춰야 한다.

## 실무에서 자주 하는 실수
- **오류가 난다고 맨 위에 `'use client'`를 붙인다.** 동작은 하지만 Next.js를 쓰는 까닭이 사라진다.
- **`NEXT_PUBLIC_`에 비밀값을 넣는다.** 이 이름이 붙은 값은 브라우저로 가는 코드에 박힌다.
- **서버와 브라우저가 다르게 그린다.** 현재 시각이나 무작위 값을 바로 그리면 둘이 어긋나 경고가 난다(hydration).
- **조회를 줄줄이 기다린다.** 서로 상관없는 조회는 `Promise.all`로 함께 부른다.
- **보안 업데이트를 미룬다.** 서버에서 도는 코드다. 화면 라이브러리처럼 여기지 말고 바로 올린다.

## 스스로 확인할 질문
1. `useState`를 쓰니 서버 컴포넌트에서 안 된다는 오류가 났다. 어떻게 나누겠는가?
2. 관리자에게만 보이는 삭제 버튼이 있다. 서버 함수에서 권한을 또 봐야 하는가?
3. 상품 가격을 고쳤는데 화면에는 옛 가격이다. 무엇을 확인하는가?

<details>
<summary>해설 보기</summary>

1. 상태가 필요한 작은 부분만 새 파일로 빼 `'use client'`를 붙이고, 자료는 서버 컴포넌트가 조회해 필요한 값만 넘긴다.
2. 그렇다. 버튼을 숨기는 것은 보이는 모습일 뿐이고, 서버 함수는 직접 부를 수 있다.
3. `'use cache'`의 수명, 고친 뒤 `revalidatePath`나 `updateTag`로 알렸는지, 앞단의 CDN을 차례로 본다. 결제에서는 화면의 가격을 믿지 않고 서버에서 다시 계산한다.

</details>

## 이어서 읽기
- [React](React.md)
- [TypeScript](TypeScript.md)
- [웹 보안](../Web/웹%20보안.md)

## Reference
확인 날짜: 2026-12-27 (확인한 버전 Next.js 16.5. 예시는 실행하지 못하고 공식 문서와 대조했다)
- [Next.js - 서버와 클라이언트 컴포넌트](https://nextjs.org/docs/app/getting-started/server-and-client-components)
- [Next.js - 캐시](https://nextjs.org/docs/app/getting-started/caching)
- [Next.js - updateTag](https://nextjs.org/docs/app/api-reference/functions/updateTag)와 [revalidateTag](https://nextjs.org/docs/app/api-reference/functions/revalidateTag)
- [Next.js - 자료 바꾸기](https://nextjs.org/docs/app/getting-started/mutating-data)
- [Next.js - 자료 보안](https://nextjs.org/docs/app/guides/data-security)
- [Next.js - 직접 운영하기](https://nextjs.org/docs/app/guides/self-hosting)
- [React - Server Components](https://react.dev/reference/rsc/server-components)
