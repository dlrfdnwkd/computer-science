# HTTP vs HTTPS

<br>

## HTTP
**HTTP**란 **HyperText Transfer Protocol**로 웹(WWW)에서 서버와 클라이언트가 데이터를 주고 받기 위한 요청/응답(request/response)하는 프로토콜이다.  
**응용 계층 레벨의 프로토콜**이다. HTTP/1.1과 HTTP/2는 TCP 위에서, HTTP/3은 UDP 기반의 QUIC 위에서 동작한다.  
TLS 없이 쓰는 HTTP(`http://`)는 **평문 데이터**를 주고 받는다. HTTP/3은 항상 암호화된다.

<br>

  ### HTTP의 단점
  - 평문통신이라서 **도청이 가능**
  - 통신 상대를 확인하지 않아서 **위장이 가능**
  - 완전성을 증명할 수 없어서 **변조가 가능**

<br>

## HTTPS
**HTTPS**는 HTTP Secure, HTTP over TLS 등으로 불리며 **HTTP의 보안이 강화된 프로토콜**이다.  
HTTP/1.1과 HTTP/2에서는 HTTP와 TCP 사이에 **TLS(Transport Layer Security)** 가 들어간다. HTTP/3은 QUIC 안에 TLS 1.3이 포함되어 있다.  
SSL(Secure Sockets Layer)은 TLS 이전에 쓰던 프로토콜이다. 취약점 때문에 지금은 쓰지 않지만, 'SSL 인증서'처럼 이름은 아직 남아 있다.

  1. **연결을 시작할 때** : 인증서와 공개키 방식으로 서버가 진짜인지 확인하고, 함께 쓸 대칭키를 만든다.
  2. **데이터를 주고받을 때** : 그 대칭키로 암호화한다. 대칭키 방식이 공개키 방식보다 훨씬 빠르다.

<br>

  ### HTTPS의 단점
  - 연결을 시작할 때 키를 정하는 과정(핸드셰이크)이 더 필요하다. 이전 연결 정보를 다시 쓰면(세션 재개) 줄일 수 있다.
  - 암호화/복호화에 리소스를 쓴다. 요즘 서버에서는 보통 부담이 크지 않다.
  - 인증서를 발급하고 만료 전에 갱신해야 한다.

<br>

## Reference
- [RFC 9846 - TLS 1.3](https://www.rfc-editor.org/rfc/rfc9846.html)
- [RFC 7568 - SSL 3.0 사용 금지](https://www.rfc-editor.org/rfc/rfc7568.html)
- [RFC 9114 - HTTP/3](https://www.rfc-editor.org/rfc/rfc9114.html)

<br>

## 이어서 읽기
- [인증과 인가](../Backend/인증과%20인가.md)
- [API 설계와 멱등성](../Backend/API%20설계와%20멱등성.md)
