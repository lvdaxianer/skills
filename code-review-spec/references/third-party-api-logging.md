# Third-Party API Call Logging Examples

> **Note**: `{author}` in examples is a placeholder — resolve per §2 "Author Tag" in [../spec.md](../spec.md); never hardcode a fixed author.

## Full File Example

`ThirdPartyTokenClient.java`

```java
package com.example.oauth2.client;

import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.util.Optional;

/**
 * Third-party OAuth2 token client.
 * <p>
 * Talks to a third-party identity provider to obtain an access_token.
 *
 * @author {author}
 * @date 2024-01-15
 */
@Slf4j
@Component
public class ThirdPartyTokenClient {

    /** Token exchange endpoint URL */
    private static final String TOKEN_URL = "https://third-party.example.com/oauth2/token";
    /** HTTP method for token request */
    private static final String REQUEST_METHOD_POST = "POST";

    /**
     * Exchange an authorization code for an access token.
     *
     * @param code OAuth2 authorization code
     * @return access token wrapped in Optional
     * @author {author}
     * @date 2024-01-15
     */
    public Optional<String> exchangeCodeForToken(String code) {
        long startTime = System.currentTimeMillis();
        // Normal third-party call logs target and start time at DEBUG.
        log.debug("[ThirdPartyCall] token request start, method={}, url={}, startTime={}",
            REQUEST_METHOD_POST, TOKEN_URL, startTime);
        String response = sendTokenRequest(code);
        long endTime = System.currentTimeMillis();
        long durationMs = endTime - startTime;
        if (response == null || response.isEmpty()) {
            // Empty response branch
            log.warn("[ThirdPartyCall] token response empty, method={}, url={}, startTime={}, endTime={}, durationMs={}",
                REQUEST_METHOD_POST, TOKEN_URL, startTime, endTime, durationMs);
            return Optional.empty();
        }
        log.debug("[ThirdPartyCall] token response ok, method={}, url={}, status={}, startTime={}, endTime={}, durationMs={}",
            REQUEST_METHOD_POST, TOKEN_URL, 200, startTime, endTime, durationMs);
        return parseTokenResponse(response);
    }

    /**
     * Send token request.
     *
     * @param code authorization code
     * @return raw response string
     * @author {author}
     * @date 2024-01-15
     */
    private String sendTokenRequest(String code) {
        // Actual HTTP invocation logic
        return "";
    }

    /**
     * Parse token response.
     *
     * @param response raw response string
     * @return access token
     * @author {author}
     * @date 2024-01-15
     */
    private Optional<String> parseTokenResponse(String response) {
        // Parsing logic
        return Optional.ofNullable(response);
    }

}
```

## Sample Log Output

```text
DEBUG [ThirdPartyCall] token request start, method=POST, url=https://third-party.example.com/oauth2/token, startTime=1723795200000
DEBUG [ThirdPartyCall] token response ok, method=POST, url=https://third-party.example.com/oauth2/token, status=200, startTime=1723795200000, endTime=1723795200125, durationMs=125
WARN  [ThirdPartyCall] token response empty, method=POST, url=https://third-party.example.com/oauth2/token, startTime=1723795200000, endTime=1723795200125, durationMs=125
```

## Core Principles

- Normal third-party calls must log target, start time, end time, and duration at DEBUG.
- Slow calls, failures, or timeouts must log safe context and available timing at WARN.
- Request, response, and return values may only be logged as uniformly redacted, length-capped safe snapshots.
- Never log authorization codes, raw tokens, cookies, passwords, API keys, or unbounded raw request/response bodies.
- Logging exists to support troubleshooting, integration debugging, and clear ownership boundaries — never to leak secrets.
