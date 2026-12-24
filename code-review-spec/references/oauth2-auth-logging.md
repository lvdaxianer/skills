# OAuth2 Auth Login Exception Logging Examples

## Java Example

```java
// WARN logging examples in an OAuth2 authentication flow
public class OAuth2AuthenticationHandler {

    public AuthenticationResult authenticate(String token) {
        // Scenario 1: token is missing or blank
        if (token == null || token.isEmpty()) {
            log.warn("[OAuth2] Token missing or blank, requestIp={}", requestIp);
            return AuthenticationResult.fail("Token must not be empty");
        }

        // Scenario 2: malformed token format
        if (!isValidTokenFormat(token)) {
            log.warn("[OAuth2] Invalid token format, token={}", maskToken(token));
            return AuthenticationResult.fail("Malformed token");
        }

        try {
            // Authentication logic
            Claims claims = jwtParser.parseClaimsJws(token).getBody();
            // ...
        } catch (ExpiredJwtException e) {
            log.warn("[OAuth2] Token expired, expiredAt={}", e.getClaims().getExpiration());
            return AuthenticationResult.fail("Token expired");
        } catch (JwtException e) {
            log.warn("[OAuth2] Token parse failed, error={}", e.getMessage());
            return AuthenticationResult.fail("Invalid token");
        }

        // Scenario 3: user disabled
        if (user.isDisabled()) {
            log.warn("[OAuth2] User account disabled, userId={}", user.getId());
            return AuthenticationResult.fail("User account disabled");
        }

        // Scenario 4: insufficient permissions
        if (!hasRequiredRole(user, requiredRole)) {
            log.warn("[OAuth2] Insufficient permission, userId={}, requiredRole={}", user.getId(), requiredRole);
            return AuthenticationResult.fail("Insufficient permission");
        }

        return AuthenticationResult.success(user);
    }
}
```

## Core Principles

- **Every exception branch** in an authentication/login flow must log at WARN level.
- Logs must carry sufficient safe context (`tokenId`, `userId`, `error`, expiry time, etc.) — never the raw token.
- Never silently swallow exceptions in auth flows or log them only at DEBUG.
- WARN logs make auth failures quick to locate and reduce security incident triage cost.
