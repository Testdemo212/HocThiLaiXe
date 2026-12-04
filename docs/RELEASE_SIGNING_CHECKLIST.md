# HocThiLaiXe.app — Android Release and Signing Checklist

## Debug key is now pinned (CI test-signing only)

Both build workflows now cache `~/.android/debug.keystore` under a fixed key (`android-debug-keystore-v1`) so every CI-built APK shares one stable debug certificate instead of a new one per run — needed so Google Sign-In (which checks the APK's SHA-1) keeps working across builds. See `docs/FIREBASE_SETUP.md`. This is still the Android debug certificate, still not a production key, and the fingerprint below is now outdated (recorded before this change; a fresh one has not been re-captured here).

## Latest CI evidence (outdated — predates the pinned debug key above)

- Workflow: Build Android APK.
- Run: #39 / ID `46423533981`.
- Commit: `d517b8b5f508bf41d70f964dfa237e5b54f5ea8a`.
- Result: SUCCESS for analysis, tests, Release APK build, and artifact upload.
- Artifact: `Release-APK` (artifact ID `15380875567`).
- Extracted APK SHA-256: `f7e46dd1d60f0c3a840883abb38182f5fdafe9eb0fbae0bf4554087fec167be7`.

## Current signing blocker

The current Gradle release build type sets:

```gradle
release {
    signingConfig = signingConfigs.debug
}
```

The downloaded APK certificate reports:
- Owner: `C=US, O=Android, CN=Android Debug`
- Signature: `SHA256withRSA`
- SHA-256 certificate fingerprint: `D6:56:81:5E:B7:8B:69:36:22:78:E2:9E:1A:FD:56:D2:71:A7:A5:2B:CD:C5:A1:D0:84:35:36:28:41:11:12:91`

Therefore, this is a Release-variant APK signed with the Android debug certificate. It is not a production-signed distribution artifact.

## Required before commercial distribution

1. Owner creates and controls the production upload/signing keystore.
2. Store the keystore and passwords only in protected GitHub Actions secrets or a dedicated secure signing service.
3. Add a release signing configuration that fails closed when required secrets are absent.
4. Ensure the workflow never falls back to debug signing for a production release.
5. `applicationId`/`namespace` đã đổi thành `app.thibanglx.gplx` (trước đây `com.example.hocthilaixe_app`, tiền tố `com.example` không dùng được khi đăng Google Play). ID không đổi được sau khi đã đăng, nên chỉ đổi nữa nếu chủ dự án muốn ID khác trước lần upload đầu tiên. Verify package/application ID, versionCode, versionName, min/target SDK, permissions, and release manifest.
6. Build the signed release APK/AAB in CI.
7. Verify APK signature and certificate fingerprint from the artifact.
8. Archive the artifact checksum, signing fingerprint, workflow run, and commit SHA.
9. Install and test on supported physical devices.
10. Do not merge or publish until owner approval.

## Current build is not device UAT

A successful CI build proves the APK was compiled and uploaded. It does not prove:
- installation and launch on a physical device;
- correct Supabase configuration at runtime;
- 600-question data availability;
- correct learning/answer behavior;
- secure exam submission;
- room Realtime behavior;
- production signing.

## Security rules

- Never commit a keystore, key password, or service-role key.
- Never embed a service-role key in the Android application.
- Do not use the debug signing key for commercial distribution.
- Do not call a Release build production-ready until the certificate is owner-controlled and device UAT is complete.
