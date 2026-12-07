# Mobile Store Release Guide

Snapshot date: 2026-08-11

The mobile release path is fail-closed. Source configuration and automated
tests now prevent a store artifact from using a local/HTTP API, development
login bypass, missing signing values, a missing keystore, or Android debug
keys. The production upload key, store accounts, and final signed artifacts are
external release inputs and are not stored in this repository.

Latest local Android Release evidence from 2026-08-11 is bounded to the exact
artifact below. It is not Play/App Store acceptance or device-flow approval:

- Source revision: `2ffbe95d7a8e412ead47220536046501f4ac86bf`.
- Package/version: `com.aarast.aarast_mobile`, `1.0.0+8`; min SDK 24 and target
  SDK 36.
- APK path: `mobile/build/app/outputs/flutter-apk/app-release.apk`; size
  88,634,008 bytes; SHA-256
  `075D82E24BEF4DED75F34D663B76132C9A6D6F89C7FE6535009C734A0CA1C69D`.
- The APK is non-debuggable, APK Signature Scheme v2 verification passes, and
  the Aarast RSA-3072 upload signer matches the production Android
  `assetlinks.json` identity.
- The Production HTTPS API origin and private Firebase client configuration are
  embedded. The Sentry release identifier is
  `aarast-mobile@1.0.0+8-2ffbe95d7a8e412ead47220536046501f4ac86bf`, but the
  Sentry DSN is intentionally empty for this local artifact.
- This is a signed direct-install APK, not a store AAB. Play App Signing, final
  AAB upload, physical-device OTP/Push/session acceptance, iOS Archive, and
  store review remain separate gates.

## 1. Generate and protect the Android upload keystore

Generate this once, keep at least two encrypted backups, and never commit it:

```powershell
keytool -genkeypair -v `
  -keystore $env:USERPROFILE\aarast-upload.jks `
  -keyalg RSA -keysize 2048 -validity 10000 `
  -alias aarast-upload
```

`keytool` ships with a JDK. Android Studio also bundles it under
`C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`.

## 2. Configure Android signing

Use one of these two private configuration paths.

Local release workstation: copy `mobile/android/key.properties.example` to the
git-ignored `mobile/android/key.properties` and provide all four values:

```properties
storeFile=C:/Users/you/aarast-upload.jks
storePassword=...
keyAlias=aarast-upload
keyPassword=...
```

CI/private environment: provide the equivalent variables without writing a
properties file:

```text
AARAST_ANDROID_STORE_FILE
AARAST_ANDROID_STORE_PASSWORD
AARAST_ANDROID_KEY_ALIAS
AARAST_ANDROID_KEY_PASSWORD
```

Any missing/placeholder value or nonexistent keystore stops Release during
Gradle configuration. There is no debug-signing fallback.

## 3. Build Android with the production API origin

Load the approved Firebase client values and Sentry configuration from the
protected release environment. Do not copy them into this file, source control,
or shell history. `SENTRY_AUTH_TOKEN`, `SENTRY_ORG`, and `SENTRY_PROJECT` are
CI/plugin environment values only; never pass the auth token through a Dart
define.

`scripts/build-android-release.ps1` runs exactly this, with every value from
`mobile/android/.env.release` (git-ignored) checked first, and prints the
signer's SHA-256 and the bundle's path. The steps it runs:

```powershell
cd mobile
$releaseSha = git rev-parse HEAD
$versionMatch = [regex]::Match(
  (Get-Content pubspec.yaml -Raw),
  '(?m)^version:\s*([0-9]+\.[0-9]+\.[0-9]+)\+([0-9]+)\s*$'
)
if (-not $versionMatch.Success) { throw 'Invalid pubspec version.' }
$buildName = $versionMatch.Groups[1].Value
$buildNumber = $versionMatch.Groups[2].Value
$releaseId = "aarast-mobile@$buildName+$buildNumber-$releaseSha"
$env:SENTRY_RELEASE = $releaseId
flutter build appbundle --release `
  --build-name=$buildName `
  --build-number=$buildNumber `
  --dart-define=AARAST_API_BASE_URL=https://3.121.198.183 `
  --dart-define=AARAST_INVITE_HOST=3.121.198.183 `
  --dart-define=AARAST_PUBLIC_ORIGIN=https://3.121.198.183 `
  --dart-define=AARAST_SUPPORT_WHATSAPP=$env:AARAST_SUPPORT_WHATSAPP `
  --dart-define=AARAST_FIREBASE_API_KEY=$env:AARAST_FIREBASE_API_KEY `
  --dart-define=AARAST_FIREBASE_APP_ID=$env:AARAST_FIREBASE_APP_ID `
  --dart-define=AARAST_FIREBASE_MESSAGING_SENDER_ID=$env:AARAST_FIREBASE_MESSAGING_SENDER_ID `
  --dart-define=AARAST_FIREBASE_PROJECT_ID=$env:AARAST_FIREBASE_PROJECT_ID `
  --dart-define=AARAST_SENTRY_DSN=$env:AARAST_SENTRY_DSN `
  --dart-define=AARAST_ENVIRONMENT=production `
  --dart-define=AARAST_SENTRY_TRACES_SAMPLE_RATE=0.1 `
  --dart-define=SENTRY_RELEASE=$releaseId
```

The production server is the AWS host on its Elastic IP. The
`shadowgardn.com` names still point to the old server on rk-server, whose API
name answers 502 (NEW-961, D162), so a build made on them never reaches
production. They come back here only after their DNS records point to AWS.

Every Android release names `AARAST_INVITE_HOST` (RA-MO-01): the public site
host that serves the invite links, `assetlinks.json` and the privacy, terms and
support pages. It must be the host of the server's `INVITE_PUBLIC_ORIGIN`
(`AARAST_PUBLIC_ORIGIN` on AWS, which defaults to the Elastic IP
`3.121.198.183` because sslip.io names do not resolve on many networks in
Yemen; the domain once it exists). Without it the build fails; it used to fall
back to `aarast.shadowgardn.com`, which today is the old server on rk-server.
App Link verification is for domain names, so on the IP the link is expected
to open the invite page in the browser (not yet tried on a device), and its
button opens the app through the custom scheme.

RA-OP-30: the release also names `AARAST_PUBLIC_ORIGIN`, the server's
`INVITE_PUBLIC_ORIGIN` (`https://<host>`, no port, path or credentials), and
the build fails unless its host is `AARAST_INVITE_HOST`. The server writes every
link on that origin; an app that listens on another host (the sslip.io name
while the links are on the IP) never opens them.

RA-ST-09: a store bundle (`bundleRelease`) fails without
`AARAST_SUPPORT_WHATSAPP`, the support team's real number as
`+<country code><digits>`. The number is the owner's and is never committed;
the documentation's old example `+967777000111` is refused too, so the app
cannot ship with the support card silently left out or pointed at a number
nobody answers.

Release also rejects `AARAST_DEV_BYPASS_LOGIN_GATES=true`. The API URL must be
an explicit public HTTPS host without credentials, query, fragment, localhost,
private IPv4, malformed numeric IPv4, or IPv6 literal. Android Release also
fails closed when any of the four Firebase client values is absent. A
Production store build must use a real Sentry DSN and protected symbol-upload
credentials. Android `bundleRelease` enforces those inputs, a Production
environment, an explicit trace sample rate, and a revision-bound release ID.
An empty DSN is suitable only for local APK Release validation.

Expected output after a successful build:
`mobile/build/app/outputs/bundle/release/app-release.aab`.

For a non-store QA Release that must coexist with an already installed build,
the Android application ID and launcher label may be overridden explicitly:

```powershell
$env:AARAST_ANDROID_APPLICATION_ID = 'com.aarast.aarast_mobile.qa'
$env:AARAST_ANDROID_APP_LABEL = 'اعّرست QA'
flutter build apk --release `
  --dart-define=AARAST_API_BASE_URL=https://your-staging-api.example `
  --dart-define=AARAST_INVITE_HOST=your-staging-site.example `
  --dart-define=AARAST_FIREBASE_API_KEY=$env:AARAST_FIREBASE_API_KEY `
  --dart-define=AARAST_FIREBASE_APP_ID=$env:AARAST_FIREBASE_APP_ID `
  --dart-define=AARAST_FIREBASE_MESSAGING_SENDER_ID=$env:AARAST_FIREBASE_MESSAGING_SENDER_ID `
  --dart-define=AARAST_FIREBASE_PROJECT_ID=$env:AARAST_FIREBASE_PROJECT_ID `
  --dart-define=AARAST_ENVIRONMENT=staging
```

The default remains `com.aarast.aarast_mobile` with the production launcher
label. Never use a QA application ID for a store artifact or production App
Links; Play signing and `assetlinks.json` must reference the production ID.

Flutter requires Android command-line tools, including `apkanalyzer`, to prove
that native debug symbols were stripped into `BUNDLE-METADATA`. A stripping
verification failure is a release blocker even if an AAB file exists; do not
upload that artifact.

## 4. Verify the Android signer

```powershell
keytool -printcert -jarfile build\app\outputs\bundle\release\app-release.aab
```

Confirm the owner is the production upload certificate and never
`CN=Android Debug`. Record the production SHA-256 fingerprint for Play Console
and `assetlinks.json`. Never substitute a temporary verification certificate.

## 5. iOS release gate

Run Archive from a macOS/Xcode host with the real Apple team and provisioning
profile. The Runner target includes:

- `NSContactsUsageDescription` for selected contact import.
- `Runner.entitlements` with `applinks:aarast.shadowgardn.com`.
- a Release-only configuration validation phase for the HTTPS API origin and
  disabled development login bypass.
- branded AppIcon and LaunchImage assets.

Windows static checks cannot prove Xcode signing, archive creation, App Store
validation, or real-device Universal Links. Those remain external release
gates.

### App account sign-in

The app's sign-in shows only the ways the server has on (`GET /api/v1/auth/methods`)
and the phone can run (D139): Apple on iOS only, Google on Android and, on
iOS, only beside Apple (App Store rule 4.8). A way that is off is hidden, never
shown disabled. The administration login has its own configuration.

- Apple enrollment reached payment after accepting the individual program
  license on 2026-11-29. The portal showed US$99 for one year. Payment and
  Apple membership confirmation are pending. Resume the steps below once the
  membership is active, then test on a signed iPhone build and the admin web
  staging site as applicable.

- Production server values: run `pwsh -File deploy/aws/sign-in-settings.ps1`
  after `aws login`. It stores the Google client IDs, the email SMTP URL and
  sender, and Apple's five settings as SecureString parameters under
  `/aarast/sign-in/` in SSM, through a hidden prompt and a temporary file,
  never on a command line. The next `go-live.ps1` reads them
  (`release_sign_in_env` in `deploy/aws/host/release-lib.sh`). It enables each
  configured method and stops the release if a method is half configured.
- Google: create the OAuth clients in the Google Cloud project of each
  environment: an Android client per application ID and SHA-1 of each
  installable signing certificate (including Play App Signing), an iOS
  client for the bundle ID, and a Web client for the app's server client ID.
  Set `AUTH_GOOGLE_CLIENT_IDS` on the backend to the client IDs whose ID
  tokens it accepts (comma-separated; the server client ID is the audience
  of the tokens the app sends). Build Flutter with
  `--dart-define=AARAST_GOOGLE_SERVER_CLIENT_ID=<server-client-id>`.
  On iOS put the iOS client ID without `.apps.googleusercontent.com` in
  `mobile/ios/Flutter/GoogleSignIn.local.xcconfig` (not tracked) as
  `AARAST_GOOGLE_IOS_CLIENT = <id>`: `Info.plist` builds both `GIDClientID` and
  the reversed URL scheme from that one value. The backend
  verifies the Google ID token directly (Google's signature, issuer, expiry
  and one of these audiences) and issues the Aarast session; no Firebase
  user is created for the application (D139 (7)), so erasure has nothing to
  remove at Google.
- Apple: enable Sign in with Apple on the iOS App ID and provisioning profile.
  Then put the capability back in `mobile/ios/Runner/Runner.entitlements`; it
  was taken out on 2026-11-29 because, without an active membership, it makes
  every iOS build fail to sign:

  ```xml
  <key>com.apple.developer.applesignin</key>
  <array>
      <string>Default</string>
  </array>
  ```

  Configure `AUTH_APPLE_CLIENT_ID` (the bundle ID), `AUTH_APPLE_TEAM_ID`,
  `AUTH_APPLE_KEY_ID`, `AUTH_APPLE_PRIVATE_KEY` (PEM or escaped newlines),
  and `AUTH_APPLE_TOKEN_KEY` (a stable, random 32-byte key encoded in base64).
  Preserve the token key for revocation of credentials stored before a redeploy.
  On final erasure, on removing Apple from an account, and for a fresh
  credential no account kept (a refused sign-in or link), the backend queues
  Apple revocation. The outbox retries it for about 44 hours and drops the
  encrypted credential from the record when it succeeds or gives up.
- Email: configure `AUTH_EMAIL_SMTP_URL` with authenticated SMTP over TLS and
  `AUTH_EMAIL_FROM` with a verified sender. Configure the sender's DNS with
  the provider. Verify code delivery to test inboxes and confirm the body
  contains no account or wedding details.
- Test signed builds with new accounts, returning to the same plan, Apple Hide
  My Email, linking and deletion. Apple on Android is a later browser flow
  associated with the published iOS App ID via a Services ID.

### Administration sign-in

Existing administrators link their own sign-in methods under «طرق الدخول»
after verifying their current administration phone. Email linking also
verifies the mailbox. Every sign-in with Google, Apple or email starts the
same WhatsApp challenge before the API issues an administration session.

- Register the admin web app in the environment's Firebase project and add
  the admin domain to Authentication Authorized Domains. Set the project ID
  once on the host, `ADMIN_FIREBASE_PROJECT_ID`: Compose gives it to the
  backend as `AUTH_ADMIN_FIREBASE_PROJECT_ID` and to the admin container for
  its security policy. On the backend also set the public
  `AUTH_ADMIN_FIREBASE_WEB_API_KEY`, `AUTH_ADMIN_FIREBASE_APP_ID` and
  `AUTH_ADMIN_FIREBASE_PROVIDERS` (comma-separated `google` and `apple` for the
  configured providers). Firebase serves the administration only.
- For Apple on the web, associate a Services ID with the primary App ID and
  register the Firebase auth domain and its HTTPS callback
  `https://<project-id>.firebaseapp.com/__/auth/handler`. Configure the Apple
  provider in Firebase with that Services ID and the corresponding key.
- Use the verified SMTP sender above for email codes and verify the
  administration WhatsApp delivery channel in the same environment. A staged
  release walk should link each configured method, sign out, and return to the
  same administrator after the second factor.

## 6. Public pages and external link association

Production revision `959c47b756d0bebc3e4e4fda5f81ae3349d05e62` now serves
the allowlisted public-site image for:

- `https://aarast.shadowgardn.com/privacy`
- `https://aarast.shadowgardn.com/support`
- `https://aarast.shadowgardn.com/invites/:token`
- `https://aarast.shadowgardn.com/.well-known/assetlinks.json`

The privacy and support pages contain no JavaScript, forms, analytics, or
third-party resources. The invite page uses a small first-party script that
keeps the validated token in page memory only. Every unlisted route returns
`404`, and Apple association deliberately remains `404` until the real Apple
identity is available.

External TLS, headers, expected `200` routes, fail-closed routes, and the
Android package/upload-signing identity passed from outside the hosting
environment. Before store submission, repeat Android association with the
final Play App Signing certificate. Apple association remains `404` and must be
published only with the real Apple Team ID and bundle ID.

Test both canonical invite forms on real devices:

- `https://aarast.shadowgardn.com/invites/TOKEN`
- `aarast://open/invites/TOKEN`

## 7. Upload sequence

- Increment the `+build` integer in `mobile/pubspec.yaml` for every upload.
- Upload Android to the Play internal-testing track first and enable Play App
  Signing.
- Upload iOS through TestFlight first.
- Complete `STORE_LISTING.md`, `PLAY_DATA_SAFETY.md`, screenshots, privacy
  policy hosting, and store declarations from observed production behavior.

## Pre-submission checklist

- [ ] Production Android upload key generated and backed up
- [ ] Signing secrets configured outside Git
- [ ] Public HTTPS API dart-define supplied; dev bypass disabled
- [ ] `flutter analyze` and full Flutter tests pass on the release commit
- [ ] Android AAB builds without symbol-stripping verification failure
- [ ] AAB signer is the production upload key, not debug/temporary
- [ ] iOS Archive succeeds on macOS with the real team/profile
- [ ] Android App Links and iOS Universal Links pass on physical devices
- [x] Privacy and support URLs return the reviewed static pages over HTTPS
- [x] Public-site random routes return `404`; Apple association stays `404`
      until the real Team ID association is published
- [ ] `versionCode`/`CFBundleVersion` incremented
- [ ] Privacy policy, data-safety form, listing text, and screenshots are ready

Final Android/iOS signing, Play/App Store accounts, store graphics and
screenshots, the Apple Team ID and provisioning profile, AAB/IPA upload, and
physical-device link/session checks are external gates. The web/API production
deployment is recorded separately and does not imply store submission.
