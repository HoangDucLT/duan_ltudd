# Email Verification & Password Recovery Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add email verification on registration and email-based 2-step password recovery (email -> link/6-digit code -> new password) while preserving the existing SQLite + Provider architecture.

**Architecture:** Extend `users` with `email_verified` and add an `email_tokens` table in `DatabaseHelper` (v4). Introduce `EmailService` using `package:http` to send via EmailJS REST API when `--dart-define` keys are present, falling back to a local simulated mode returning the code/link for UI display when unconfigured. Update `AuthController`, `RegisterScreen`, `LoginScreen`, and `Translations` to enforce verification and 2-step recovery, including Web query-parameter link handling (`?action=verify-email|reset-password&email=...&code=...`).

**Tech Stack:** Flutter, Dart (`>=3.5.0 <4.0.0`), `sqflite` / `sqflite_common_ffi_web`, `provider`, `http`, `flutter_test`.

**Spec:** [2026-12-26-email-auth-verification-design.md](file:///D:/duan_ltudd/docs/superpowers/specs/2026-12-26-email-auth-verification-design.md)

## Global Constraints
- Preserve existing SQLite storage (`quan_ly_chi_tieu.db`) and existing user/transaction/budget data; migrate safely via `_onUpgrade`.
- Demo account (`demo@gmail.com`) and Google Sign-In accounts default to `email_verified = 1`.
- Tokens expire after 15 minutes (`Duration(minutes: 15)`), are 6-digit numeric strings, and are single-use (`used = 1`).
- Must work on both Flutter Web and Android/iOS without `dart:io` dependencies in shared services.
- Existing tests in `test/` must continue to pass.

## Review Focus
- Expired token submitted -> must be rejected with clear error and not verify email or reset password.
- Reused token submitted twice -> second attempt must be rejected (`used = 1`).
- Unverified user tries to log in -> `login()` must reject and signal UI to open email verification flow.
- Forgot password with unregistered email -> must return clear "email not found" error without creating a token or calling email send.
- EmailJS HTTP failure (non-2xx or network error) -> must return failure result without crashing, surfacing an error message.

---

### Task 1: Schema, `UserModel`, and Token Persistence in `DatabaseHelper`

**Files:**
- Modify: `lib/models/user_model.dart`
- Modify: `lib/services/database_helper.dart`
- Test: `test/email_token_db_test.dart`

**Interfaces:**
- Produces:
  - `UserModel.emailVerified` (`bool`, default `true` in constructor, mapped to `email_verified` `0`/`1` in SQLite).
  - `DatabaseHelper.tableEmailTokens = 'email_tokens'`
  - `Future<String> createEmailToken({required String email, required String purpose})`
  - `Future<bool> verifyAndConsumeEmailToken({required String email, required String code, required String purpose})`
  - `Future<bool> markEmailVerified(String email)`
  - `registerUser(..., {bool emailVerified = false})`

- [ ] **Step 1: Write failing unit tests for `UserModel.emailVerified` mapping and token lifecycle**
  - Test `UserModel.fromMap` / `toMap` with `email_verified: 0` and `1` (defaulting to `true` when omitted).
  - Test token validation logic (valid code succeeds once, second use fails, wrong code fails, expired token fails).

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test test/email_token_db_test.dart`
  - Expected: FAIL (`emailVerified` and token methods not defined).

- [ ] **Step 3: Update `UserModel` and `DatabaseHelper`**
  - Add `final bool emailVerified;` (default `true`) to `UserModel`, `toMap()`, `fromMap()`, `copyWith()`.
  - Bump `DatabaseHelper._databaseVersion` from `3` to `4`.
  - Add `email_verified INTEGER NOT NULL DEFAULT 1` to `users` table in `_createTables` and migrate in `_onUpgrade` when `oldVersion < 4`.
  - Create `email_tokens` table (`id`, `email`, `code`, `purpose`, `expires_at`, `used`, `created_at`).
  - Update `registerUser` to accept `bool emailVerified = false` (keeping `seedDemoData` and `loginOrRegisterWithGoogle` verified = `true`).
  - Implement `createEmailToken` (invalidating previous unused tokens for same email+purpose, generating 6-digit code via `Random.secure()`), `verifyAndConsumeEmailToken`, and `markEmailVerified`.

- [ ] **Step 4: Run test to verify it passes**
  - Run: `flutter test test/email_token_db_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add lib/models/user_model.dart lib/services/database_helper.dart test/email_token_db_test.dart`
  - `git commit -m "feat: add email_verified column and email_tokens persistence"`

---

### Task 2: `EmailService` (EmailJS HTTP API + Simulated Fallback)

**Files:**
- Modify: `pubspec.yaml`
- Create: `lib/services/email_service.dart`
- Test: `test/email_service_test.dart`

**Interfaces:**
- Consumes: `package:http/http.dart`
- Produces:
  - `class EmailSendResult { final bool success; final bool isSimulated; final String? actionLink; final String? code; final String? errorMessage; }`
  - `class EmailService` with `isConfigured`, `buildActionLink({required String action, required String email, required String code, Uri? baseUri})`, and `sendVerificationEmail` / `sendPasswordResetEmail`.

- [ ] **Step 1: Add `http: ^1.2.2` to `pubspec.yaml` and run `flutter pub get`**

- [ ] **Step 2: Write failing tests in `test/email_service_test.dart`**
  - Test `buildActionLink` produces expected query params (`action`, `email`, `code`).
  - Test unconfigured `EmailService` returns `EmailSendResult(success: true, isSimulated: true, code: ..., actionLink: ...)`.
  - Test configured `EmailService` with mocked `http.Client` returning `200` -> `success: true, isSimulated: false`; returning `400` -> `success: false`.

- [ ] **Step 3: Run test to verify it fails**
  - Run: `flutter test test/email_service_test.dart`

- [ ] **Step 4: Implement `lib/services/email_service.dart`**
  - Support `--dart-define=EMAILJS_SERVICE_ID`, `EMAILJS_TEMPLATE_ID`, `EMAILJS_PUBLIC_KEY` (plus optional constructor injection for testing).
  - Send POST to `https://api.emailjs.com/api/v1.0/email/send` with `template_params` (`to_email`, `to_name`, `code`, `action_link`, `subject`, `message`).

- [ ] **Step 5: Run test to verify it passes**
  - Run: `flutter test test/email_service_test.dart`

- [ ] **Step 6: Commit**
  - `git add pubspec.yaml pubspec.lock lib/services/email_service.dart test/email_service_test.dart`
  - `git commit -m "feat: add EmailService with EmailJS API and simulated fallback"`

---

### Task 3: `AuthController` Email Verification & 2-Step Password Recovery

**Files:**
- Modify: `lib/controllers/auth_controller.dart`
- Test: `test/auth_controller_test.dart`

**Interfaces:**
- Consumes: `DatabaseHelper` token/verification methods, `EmailService`
- Produces:
  - `Future<EmailSendResult?> register(...)` or `bool register(...)` + `lastEmailSendResult` & `pendingVerificationEmail` on `AuthController` (keep `Future<bool> register(...)` signature compatible if needed, or expose `EmailSendResult? lastEmailSendResult` and `bool requiresEmailVerification`).
  - `Future<EmailSendResult?> resendVerificationEmail(String email)`
  - `Future<bool> verifyEmailWithCode({required String email, required String code})`
  - `Future<EmailSendResult?> requestPasswordReset(String email)`
  - `Future<bool> confirmPasswordReset({required String email, required String code, required String newPassword})`

- [ ] **Step 1: Write failing tests in `test/auth_controller_test.dart`**
  - Test `register` creates unverified user (`currentUser == null`, `pendingVerificationEmail == email`, `lastEmailSendResult != null`).
  - Test `login` rejects unverified user and sets `pendingVerificationEmail`.
  - Test `verifyEmailWithCode` marks verified and logs user in.
  - Test `requestPasswordReset` fails for unknown email and succeeds for known email.
  - Test `confirmPasswordReset` validates password length (>= 6) and consumes token.

- [ ] **Step 2: Run test to verify it fails**
  - Run: `flutter test test/auth_controller_test.dart`

- [ ] **Step 3: Implement methods in `AuthController`**
  - Inject optional collaborators for testability while defaulting to `DatabaseHelper.instance` and `EmailService()`.

- [ ] **Step 4: Run test to verify it passes**
  - Run: `flutter test test/auth_controller_test.dart`

- [ ] **Step 5: Commit**
  - `git add lib/controllers/auth_controller.dart test/auth_controller_test.dart`
  - `git commit -m "feat: add email verification and 2-step password reset in AuthController"`

---

### Task 4: UI Flows (`RegisterScreen`, `LoginScreen`, Deep-link Query Handling, `Translations`)

**Files:**
- Modify: `lib/services/translations.dart`
- Modify: `lib/views/auth/register_screen.dart`
- Modify: `lib/views/auth/login_screen.dart`
- Test: `test/widget_test.dart`

**Interfaces:**
- Consumes: `AuthController` methods from Task 3.

- [ ] **Step 1: Add bilingual Vietnamese/English strings to `lib/services/translations.dart`**

- [ ] **Step 2: Update `RegisterScreen` & add shared Email Verification dialog/sheet**
  - On register success, open the Email Verification dialog showing the target email, simulated notice/link/code (when `isSimulated == true`), 6-digit code input, "Gửi lại email" button, and "Xác nhận" button.
  - When verified, show success SnackBar and pop to root (`MainScreen`).

- [ ] **Step 3: Update `LoginScreen`**
  - If `login()` fails because `pendingVerificationEmail != null`, offer/open the Email Verification dialog directly.
  - Update `_ForgotPasswordDialog` to 2 steps:
    - Step 1: Email input only + "Gửi mã / liên kết khôi phục".
    - Step 2: Code input + New password + Confirm new password + "Đặt lại mật khẩu" + "Gửi lại mã".
  - On `LoginScreen.initState()`, inspect `Uri.base.queryParameters['action']` (`verify-email` / `reset-password`) with `email` & `code` to automatically open the matching dialog pre-filled!

- [ ] **Step 4: Run `flutter analyze` and `flutter test`**
  - Run: `flutter analyze` and `flutter test`
  - Expected: 0 errors, all tests pass.

- [ ] **Step 5: Commit**
  - `git add lib/services/translations.dart lib/views/auth/register_screen.dart lib/views/auth/login_screen.dart`
  - `git commit -m "feat: update register and forgot password UI for email verification"`
