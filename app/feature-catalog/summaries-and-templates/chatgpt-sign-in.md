---
title: "Sign in with ChatGPT"
description: "The account row in Settings signs in to a ChatGPT account and makes it the summary backend."
trigger_phrases:
  - "sign in with chatgpt"
  - "chatgpt account"
  - "chatgpt sign out"
  - "chatgpt oauth"
version: 1.0.0.0
---

# Sign in with ChatGPT

## 1. OVERVIEW

The account row in Settings signs in to a ChatGPT account and makes it the summary backend.

A user meets it in the "Account" row of the "Meeting summaries" section when ChatGPT is the summary backend.

---

## 2. HOW IT WORKS

The "Sign in with ChatGPT" button calls `signIn`. The manager creates a PKCE verifier and challenge with `generatePKCE` and opens the authorization page in the browser with `buildAuthorizationURL`.

Skilled Transcriber starts a local callback listener for the browser and stops waiting after `callbackTimeoutSeconds`. The authorization URL names `redirectURI` as the return address. Skilled Transcriber checks the returned state and sends the code through `exchangeCodeForTokens`. `CredentialFileMigration` stores the tokens in the Keychain. The browser shows "Signed in to Skilled Transcriber".

`validAccessToken` refreshes a token that has expired or is about to expire. Requests that need it at the same moment share one refresh. "Sign out" calls `signOutChatGPT` and deletes the stored tokens. The Settings account control selects ChatGPT as the summary backend after a successful sign-in. Signing out moves summaries to OpenAI.

---

## 3. SOURCE FILES

### Implementation

| File | Layer | Role |
|---|---|---|
| `native/sources/native-app/chatgpt-auth-manager.swift` | Shared | line 35: ChatGPTAuthManager runs the sign-in, token refresh and sign-out |
| `native/sources/native-app/settings-view.swift` | Handler | Shows the "Sign in with ChatGPT" and "Sign out" controls in the "Account" row |
| `native/sources/native-app/controller.swift` | Handler | Starts the sign-in, selects ChatGPT as the backend and handles sign-out |

### Validation And Tests

| File | Type | Role |
|---|---|---|
| `native/tests/transcriber-tests/chatgpt-auth-tests.swift` | Automated test | Checks PKCE, state, the authorization URL, account ID parsing and the shared token refresh |

---

## 4. SOURCE METADATA

- Group: Summaries and templates
- Canonical catalog source: `feature-catalog.md`
- Feature file path: `summaries-and-templates/chatgpt-sign-in.md`
- Origin: upstream

Related references:
- [summary-backend.md](summary-backend.md) - Chooses ChatGPT as the summary service
