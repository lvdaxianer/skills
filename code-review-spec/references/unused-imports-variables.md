# Unused Imports and Variables Cleanup Standard

> **Note**: `{author}` in examples is a placeholder — resolve per §2 "Author Tag" in [../spec.md](../spec.md); never hardcode a fixed author.

## 1. Unused Imports Cleanup

> **Mandatory**: Every `import` statement must actually be used — no redundant imports.

**Harms**:
- Slower compilation (Java resolves more files)
- Slower class loading
- Poor readability — dependency relationships are hard to see
- Can hide circular dependency issues

### 1.1 Java Unused Imports

<details>
<summary><b>Wrong Example</b></summary>

```java
package com.example.service;

import cn.dev33.satoken.stp.StpUtil;           // unused
import com.uino.hundun.base.bean.auth.bo.Subject;  // used
import com.uino.hundun.common.properties.SprayAuthProperties;  // unused
import com.uino.hundun.common.util.SprayUtil;    // used
import com.uino.hundun.hundunauthoffline.sso.loginauth.login.impl.GanziOauthLogin;  // used
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthConstants;  // used
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthUrlBuilder;  // used
import io.swagger.annotations.Api;              // unused
import io.swagger.annotations.ApiOperation;     // used
import lombok.RequiredArgsConstructor;          // used
import lombok.extern.slf4j.Slf4j;               // used
import org.springframework.web.bind.annotation.GetMapping;    // used
import org.springframework.web.bind.annotation.RequestMapping; // used
import org.springframework.web.bind.annotation.RestController; // used

import javax.servlet.http.HttpServletRequest;   // used
import javax.servlet.http.HttpServletResponse;   // used
import java.io.IOException;                     // used
import java.util.Optional;                      // used
```

</details>

<details>
<summary><b>Correct Example</b></summary>

```java
package com.example.service;

import com.uino.hundun.base.bean.auth.bo.Subject;
import com.uino.hundun.common.util.SprayUtil;
import com.uino.hundun.hundunauthoffline.sso.loginauth.login.impl.GanziOauthLogin;
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthConstants;
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthUrlBuilder;
import io.swagger.annotations.ApiOperation;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Optional;
```

</details>

### 1.2 TypeScript Unused Imports

```typescript
// Wrong: unusedFunction and unusedValue are imported but never used
import { usedFunction, usedValue, unusedFunction, unusedValue } from './utils';

// Correct: import only what is used
import { usedFunction, usedValue } from './utils';
```

```typescript
// Wrong: InterfaceA and TypeB are never used
import { InterfaceA, TypeB, ClassC } from './types';

// Correct
import { ClassC } from './types';
```

## 2. Unused Variables Cleanup

> **Mandatory**: Every declared variable (local or member field) must actually be used — no redundant declarations.

**Harms**:
- Wastes memory (member fields held by long-lived beans)
- Confuses readers about what the code actually depends on
- Can mask missing business logic ("computed but never used")
- Increases maintenance cost

### 2.1 Java Unused Variables

<details>
<summary><b>Wrong Example</b></summary>

```java
/**
 * OAuth2 login controller
 */
@RestController
@RequestMapping("oauth")
public class OauthController {

    /**
     * Auth config (used)
     */
    private final SprayAuthProperties sprayAuthProperties;

    /**
     * Unused config field
     */
    private final UnusedConfig unusedConfig;  // Wrong: unused member field

    /**
     * Login endpoint
     */
    public void login(HttpServletRequest request) {
        // Load config
        Sys ganzi = sprayAuthProperties.getSys("ganzi");

        // Wrong: declared local variables never used
        String unusedLocalVar = "this is not used";
        String anotherUnused = ganzi.getClientId();  // Fetched but never used

        if (ganzi != null) {
            log.info("[OAuth2] Config found, clientId={}", ganzi.getClientId());
        }
    }
}
```

</details>

<details>
<summary><b>Correct Example</b></summary>

```java
/**
 * OAuth2 login controller
 */
@RestController
@RequestMapping("oauth")
public class OauthController {

    /**
     * Auth config
     */
    private final SprayAuthProperties sprayAuthProperties;

    /**
     * Login delegate
     */
    private final OauthLogin oauthLogin;

    /**
     * Login endpoint
     */
    public void login(HttpServletRequest request) {
        // Load config
        Sys ganzi = sprayAuthProperties.getSys("ganzi");

        // Correct: every variable is used
        if (ganzi != null) {
            log.info("[OAuth2] Config found, clientId={}", ganzi.getClientId());
            oauthLogin.login(ganzi);
        }
    }
}
```

</details>

### 2.2 TypeScript Unused Variables

```typescript
// Wrong
const unusedVariable = "this is not used";
const result = calculate(); // result never used

// Correct
const result = calculate();
console.log(result);
```

## 3. IDE Auto-Cleanup Tools

### 3.1 IntelliJ IDEA

| Action | Shortcut |
|------|--------|
| Optimize imports | `Ctrl + Alt + O` (Windows/Linux) / `Cmd + Option + O` (macOS) |
| Optimize all files | `Ctrl + Alt + O` repeatedly, or Code → Optimize Imports |

**Enable automatic cleanup**:
1. `Settings` → `Editor` → `General` → `Auto Import`
2. Check `Optimize imports on the fly`
3. Check `Add unambiguous imports on the fly`

### 3.2 VS Code

Install extensions: `ESLint` + TypeScript language features.

Manual cleanup: `Cmd/Ctrl + Shift + P` → `ESLint: Fix all auto-fixable problems` or `Organize Imports`.

### 3.3 Eclipse

| Action | Shortcut |
|------|--------|
| Organize imports | `Ctrl + Shift + O` |

## 4. Reference Example: GanziOauthController

A reference implementation following the rules above:

```java
package com.uino.hundun.hundunauthoffline.um.controller;

import cn.dev33.satoken.stp.StpUtil;
import com.uino.hundun.base.bean.auth.bo.Subject;
import com.uino.hundun.common.properties.SprayAuthProperties;
import com.uino.hundun.common.util.SprayUtil;
import com.uino.hundun.hundunauthoffline.sso.loginauth.login.impl.GanziOauthLogin;
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthConstants;
import com.uino.hundun.hundunauthoffline.sso.loginauth.oauth.GanziOauthUrlBuilder;
import io.swagger.annotations.Api;
import io.swagger.annotations.ApiOperation;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.Optional;

/**
 * Unified OAuth2 login controller (Ganzi).
 * Provides login redirect, callback, and logout for the OAuth2 authorization-code flow.
 *
 * @author {author}
 * @date 2026-04-22
 */
@Api("Ganzi OAuth2 Login")
@RestController
@RequiredArgsConstructor
@Slf4j
@RequestMapping("ganzi/oauth")
public class GanziOauthController {

    // ========== Dependencies ==========

    private final SprayAuthProperties sprayAuthProperties;
    private final GanziOauthLogin ganziOauthLogin;
    private final GanziOauthUrlBuilder urlBuilder = new GanziOauthUrlBuilder();

    // ========== Endpoints ==========

    /**
     * OAuth2 login entry point.
     */
    @GetMapping("redirect")
    @ApiOperation("Ganzi OAuth2 login entry")
    public void redirect(HttpServletRequest request, HttpServletResponse response) throws IOException {
        log.info("[GanziOAuth2] Starting login flow");

        Sys ganzi = sprayAuthProperties.getSys("ganzi");
        if (!validateConfig(ganzi)) {
            redirectConfigError(ganzi, request, response);
            return;
        }

        String state = urlBuilder.generateAndSaveState(request);
        String callbackUrl = urlBuilder.buildCallbackUrl(ganzi, request);
        log.info("[GanziOAuth2] Callback URL built for clientId={}", ganzi.getClientId());

        String authorizeUrl = urlBuilder.buildAuthorizeUrl(ganzi.getServerUrl(), ganzi.getClientId(), callbackUrl, state);
        log.info("[GanziOAuth2] Redirecting to authorize URL host");
        response.sendRedirect(authorizeUrl);
    }

    /**
     * OAuth2 callback handler.
     */
    @GetMapping("callback")
    @ApiOperation("Ganzi OAuth2 callback")
    public void callback(HttpServletRequest request, HttpServletResponse response, String code, String state, String error) throws IOException {
        log.info("[GanziOAuth2] Callback received, state={}, hasError={}", state, SprayUtil.isEmpty(error));

        Sys ganzi = sprayAuthProperties.getSys("ganzi");
        if (!SprayUtil.isEmpty(error)) {
            log.warn("[GanziOAuth2] OAuth error received — aborting flow");
            redirectOAuthError(ganzi, request, response, error);
            return;
        }

        if (!urlBuilder.validateState(request, state)) {
            log.warn("[GanziOAuth2] State validation failed — aborting flow");
            redirectStateError(ganzi, request, response);
            return;
        }

        Optional<Subject> userOpt = loginUser(code);
        if (!userOpt.isPresent()) {
            log.warn("[GanziOAuth2] Failed to fetch user info — aborting flow");
            redirectUserInfoError(ganzi, request, response);
            return;
        }

        handleLoginSuccess(ganzi, request, response, userOpt.get());
    }

    /**
     * OAuth2 logout handler.
     */
    @GetMapping("logout")
    @ApiOperation("Ganzi OAuth2 logout")
    public void logout(HttpServletRequest request, HttpServletResponse response) throws IOException {
        log.info("[GanziOAuth2] Starting logout flow");

        Sys ganzi = sprayAuthProperties.getSys("ganzi");

        Optional<String> accessTokenOpt = getAccessToken();
        log.info("[GanziOAuth2] Access token lookup present={}", accessTokenOpt.isPresent());

        StpUtil.logout();
        log.info("[GanziOAuth2] Local Sa-Token logout succeeded");

        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String logoutUrl = accessTokenOpt.isPresent()
            ? urlBuilder.buildLogoutUrl(ganzi.getServerUrl(), ganzi.getClientId(), accessTokenOpt.get(), frontendUrl)
            : urlBuilder.buildLogoutUrl(ganzi.getServerUrl(), frontendUrl);

        log.info("[GanziOAuth2] Redirecting to provider logout page");
        response.sendRedirect(logoutUrl);
    }

    // ========== Private Helpers ==========

    private boolean validateConfig(Sys ganzi) {
        if (ganzi == null || SprayUtil.isEmpty(ganzi.getClientId()) || SprayUtil.isEmpty(ganzi.getServerUrl())) {
            log.error("[GanziOAuth2] OAuth2 client config missing");
            return false;
        }
        log.info("[GanziOAuth2] OAuth2 client config validated");
        return true;
    }

    private Optional<Subject> loginUser(String code) {
        log.info("[GanziOAuth2] Exchanging code for user info");
        Subject user = ganziOauthLogin.loginByTk(code);
        return Optional.ofNullable(user);
    }

    private void handleLoginSuccess(Sys ganzi, HttpServletRequest request, HttpServletResponse response, Subject user) throws IOException {
        log.info("[GanziOAuth2] User info retrieved, userId={}", user.getUserName());

        StpUtil.login(user.getOpenid());
        log.info("[GanziOAuth2] Sa-Token login succeeded");

        saveAccessToken();

        String token = StpUtil.getTokenValue();
        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String redirectUrl = urlBuilder.buildSuccessRedirectUrl(frontendUrl, token);
        log.info("[GanziOAuth2] Login complete — redirecting to frontend");
        response.sendRedirect(redirectUrl);
    }

    private Optional<String> getAccessToken() {
        if (!StpUtil.isLogin()) {
            log.warn("[GanziOAuth2] User not logged in — cannot fetch access_token");
            return Optional.empty();
        }
        String token = (String) StpUtil.getSession().get(GanziOauthConstants.SESSION_ACCESS_TOKEN_KEY);
        return Optional.ofNullable(token);
    }

    private void saveAccessToken() {
        String token = ganziOauthLogin.getLastAccessToken();
        if (!SprayUtil.isEmpty(token)) {
            StpUtil.getSession().set(GanziOauthConstants.SESSION_ACCESS_TOKEN_KEY, token);
            log.info("[GanziOAuth2] Saved access_token to session");
        } else {
            log.warn("[GanziOAuth2] access_token was empty — skipped saving");
        }
    }

    private void redirectConfigError(Sys ganzi, HttpServletRequest request, HttpServletResponse response) throws IOException {
        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String errorUrl = urlBuilder.buildErrorUrl(frontendUrl, GanziOauthConstants.ERROR_CONFIG_MISSING);
        response.sendRedirect(errorUrl);
    }

    private void redirectOAuthError(Sys ganzi, HttpServletRequest request, HttpServletResponse response, String error) throws IOException {
        log.error("[GanziOAuth2] Authentication failed: {}", error);
        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String errorUrl = urlBuilder.buildErrorUrl(frontendUrl, error);
        response.sendRedirect(errorUrl);
    }

    private void redirectStateError(Sys ganzi, HttpServletRequest request, HttpServletResponse response) throws IOException {
        log.error("[GanziOAuth2] State validation failed");
        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String errorUrl = urlBuilder.buildErrorUrl(frontendUrl, GanziOauthConstants.ERROR_STATE_INVALID);
        response.sendRedirect(errorUrl);
    }

    private void redirectUserInfoError(Sys ganzi, HttpServletRequest request, HttpServletResponse response) throws IOException {
        log.error("[GanziOAuth2] Failed to obtain user info");
        String frontendUrl = urlBuilder.getFrontendUrl(ganzi, request);
        String errorUrl = urlBuilder.buildErrorUrl(frontendUrl, GanziOauthConstants.ERROR_USER_INFO_FAILED);
        response.sendRedirect(errorUrl);
    }
}
```

**Compliance points demonstrated**:
- Every `import` is used (and `SprayAuthProperties` is explicitly imported rather than missing).
- Every member field (`sprayAuthProperties`, `ganziOauthLogin`, `urlBuilder`) is used.
- Every local variable has a real purpose, and raw tokens are never logged.
- Logs carry business tags (`[GanziOAuth2]`) and placeholders.
- OAuth error/abort branches use `WARN` level logs.
