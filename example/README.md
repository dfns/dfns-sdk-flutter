# DFNS Flutter SDK example

This example app shows the DFNS Flutter SDK with the demo server of the [delegated registration and login tutorial](https://github.com/dfns/dfns-sdk-ts/tree/m/examples/sdk/auth-delegated#mobile-frontend).

### Configuration

Set these values with `--dart-define` when you run the app (see below). The defaults are in `lib/constants.dart`.

- `SERVER_BASE_URL` = either `http://localhost:8000` or the public url if using ngrok or equivalent to expose online (for example `https://xxxx.ngrok-free.app`). Defaults to `http://localhost:8000`.
- `PASSKEY_RELYING_PARTY_ID` = the passkey relying party id, aka, the domain to which you have associated your app for passkeys to work (read more [here](https://developer.apple.com/documentation/Xcode/supporting-associated-domains) for iOS and [here](https://developer.android.com/identity/sign-in/credential-manager#add-support-dal) for Android). We advise using the root domain (eg. `acme.com`, not `app.acme.com`) for more passkey flexibility (so that passkey is re-usable on subdomains). During development on localhost, you can set it to `localhost`. On DFNS dashboard, make sure the relying party you use (for the passkey config) is whitelisted in your DFNS organization (check dashboard setting).
- `PASSKEY_RELYING_PARTY_NAME` = A string representing the name of the relying party, aka, your company name (e.g. "Acme"). The user will be presented with that name when creating or using a passkey.

### Run

```sh
flutter run \
  --dart-define=SERVER_BASE_URL="http://localhost:8000" \
  --dart-define=PASSKEY_RELYING_PARTY_ID="localhost" \
  --dart-define=PASSKEY_RELYING_PARTY_NAME="Demo"
```
