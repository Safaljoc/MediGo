# MediGo Android publishing checklist

Reviewed against official sources on 2 October 2026. Recheck at submission, since the intended project release is in 2027.

## Account type is an early decision
Google requires developers providing health apps such as Medical apps to register as an Organization. MediGo's ambulance function is likely to fall within medical/health functionality; confirm classification with Play Console support and your supervisor before buying an account. A genuine organisation/college/provider partnership may be necessary; do not invent an organisation or use misleading app classification. Organization verification may require a D-U-N-S number.
https://support.google.com/googleplay/android-developer/answer/10788890

Where applicable, new personal accounts created after 13 November 2023 require a closed test with at least 12 opted-in testers continuously for 14 days before applying for production access. This is conditional on account type; do not assume it applies to every organisation account.
https://support.google.com/googleplay/android-developer/answer/14151465

## Before release
- All promised functions implemented and tested; no fabricated provider data.
- Verified participating providers, real notification delivery and dependable request lifecycle handling.
- HTTPS public API, protected database, secret management, backups and monitoring.
- Clear location consent, location freshness and permission-denial behavior. Background location only if justified and declared under current policy.
- Public privacy policy linked inside app and Play Console; accurate Data safety form describing health/request notes, precise location and contact details.
- Health apps declaration; accurate claims and no unsupported medical benefit claims.
- Account deletion in app and an accessible external deletion-request webpage, with explicit retention explanation.
- Appropriate content rating, target audience, screenshots, app icon, support contact, description and working reviewer credentials for every protected role.
- Current target API level and compatible Android SDK; check official requirements instead of hard-coding an outdated level.
- Final unique application ID, version name/code, protected upload signing key and Play App Signing.
- Run Flutter analysis, tests, release-device verification and Play pre-launch report.

Official policies:
https://support.google.com/googleplay/android-developer/answer/14738291
https://support.google.com/googleplay/android-developer/answer/16679511
https://support.google.com/googleplay/android-developer/answer/13327111
https://support.google.com/googleplay/android-developer/answer/11926878

## Build and upload (after completion)
Follow https://docs.flutter.dev/deployment/android for creating an upload key and configuring Gradle signing. Never commit keystores or key.properties. The generated template initially uses debug signing, which must be replaced for publication.
```powershell
cd mobile
flutter build appbundle --release --dart-define=API_URL=https://your-real-api-domain
```
Upload `build/app/outputs/bundle/release/app-release.aab` to Play Console internal testing first. Then conduct required closed testing, address review findings and request production access. Building an AAB does not itself publish or approve the app.
