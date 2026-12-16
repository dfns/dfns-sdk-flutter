# DFNS Flutter SDK

Sign DFNS API requests with passkeys from Flutter apps on iOS, Android and web. Useful links:

- [DFNS website](https://www.dfns.co)
- [Flutter SDK guide](https://docs.dfns.co/sdks/frontend/flutter)
- [DFNS API docs](https://docs.dfns.co)

## Requirements

Minimum device requirements are driven by passkey support:

- **Android 9 (API 28) or later**, with a screen lock set and a Google account. On Android 13 and below, passkeys come from Google Play services.
- **iOS 15.0 or later.** On iOS 15 passkeys were a developer preview. They are enabled by default from **iOS 16**, which is the practical minimum for production use. The device needs a passcode and iCloud Keychain.
- **Web:** a browser with WebAuthn passkey support.
- **Domain association.** The relying party domain must serve an `apple-app-site-association` file (iOS) and a Digital Asset Links file (Android) that match your app.

Desktop platforms are not supported.

## Installation

```sh
flutter pub add dfns_sdk_flutter
```

```dart
import 'package:dfns_sdk_flutter/dfns_sdk_flutter.dart';
```

## How it works

All state-changing requests to the DFNS API must be signed by a credential registered with the user.
More precisely, the user signs a "user action challenge" issued by DFNS, not the request itself.
This signature proves that only authorized users can make the request. Without it, the API returns an Unauthorized error.

Your backend talks to the DFNS API: it gets the challenge, passes it to your app, and sends the signed result back to DFNS.
In the app, `PasskeysSigner` creates the user's passkey and signs challenges with it.

```dart
final passkeysSigner = PasskeysSigner(
  relyingPartyId: 'acme.com',
  relyingPartyName: 'Acme',
);
```

Use the root domain as the relying party id (`acme.com`, not `app.acme.com`), so the passkeys also work on its subdomains.
The relying party must be allowed in your DFNS organization.

### Register a user

Your backend starts the registration (see [registration flows](https://docs.dfns.co/api-reference/auth/registration-flows)) and passes the `UserRegistrationChallenge` to the app:

```dart
final attestation = await passkeysSigner.create(registrationChallenge);
// Your backend completes the registration with the temporaryAuthenticationToken and:
// {'firstFactorCredential': attestation.toJson()}
```

### Sign a user action

Your backend creates a user action challenge for the request and passes the `UserActionChallenge` to the app.
Wrap the signature in a `UserActionAssertion` before sending it back:

```dart
final assertion = await passkeysSigner.sign(userActionChallenge);
final signedChallenge = UserActionAssertion(
  userActionChallenge.challengeIdentifier,
  assertion,
);
// Your backend sends signedChallenge.toJson() to DFNS to get the user action signature.
```

### Testing

`PasskeysSigner` takes an optional `authenticator`.
Pass a fake `PasskeyAuthenticator` in tests to check your flows without the platform passkey prompt.

## Example app

The [example app](https://github.com/dfns/dfns-sdk-flutter/tree/m/example) runs with the demo server of the [delegated registration and login tutorial](https://github.com/dfns/dfns-sdk-ts/tree/m/examples/sdk/auth-delegated#mobile-frontend).
