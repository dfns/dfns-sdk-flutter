/// Creates passkeys and signs DFNS challenges with them.
library;

import 'dart:convert';

import 'package:dfns_sdk_flutter/dfns_api.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

/// The default time, in milliseconds, the passkey prompt waits for the user.
const int defaultWaitTimeout = 60000;

/// Creates passkeys for DFNS users and signs DFNS user action challenges with
/// them, on iOS, Android and web.
///
/// ```dart
/// final signer = PasskeysSigner(
///   relyingPartyId: 'acme.com',
///   relyingPartyName: 'Acme',
/// );
/// ```
class PasskeysSigner {
  /// The relying party identifies your application to users when they create
  /// or use passkeys ([WebAuthn](https://www.w3.org/TR/webauthn-2/#relying-party)).
  ///
  /// - `id` is the domain your application runs on, which passkeys are bound
  ///   to. Use the root domain (`acme.com`, not `app.acme.com`) so passkeys
  ///   also work on other subdomains later.
  /// - `name` is the name the user sees when creating or using a passkey,
  ///   such as `Acme`.
  final RelyingPartyType relyingParty;

  /// How long, in milliseconds, the passkey prompt waits for the user before
  /// it fails. Defaults to [defaultWaitTimeout] when null.
  final int? timeout;

  final PasskeyAuthenticator? _authenticator;

  /// Creates a signer for the relying party [relyingPartyId] named
  /// [relyingPartyName].
  ///
  /// [authenticator] replaces the platform passkey authenticator, for example
  /// with a fake in tests. By default a new `PasskeyAuthenticator` is used for
  /// each call.
  ///
  /// Throws an [ArgumentError] if [relyingPartyId] or [relyingPartyName] is
  /// empty.
  PasskeysSigner({
    required String relyingPartyId,
    required String relyingPartyName,
    this.timeout,
    PasskeyAuthenticator? authenticator,
  })  : relyingParty =
            RelyingPartyType(id: relyingPartyId, name: relyingPartyName),
        _authenticator = authenticator {
    if (relyingPartyId.trim().isEmpty || relyingPartyName.trim().isEmpty) {
      throw ArgumentError('Relying party ID and name must be specified');
    }
  }

  PasskeyAuthenticator get _passkeys =>
      _authenticator ?? PasskeyAuthenticator();

  /// Creates a passkey for the user of a registration [challenge] and returns
  /// the signed challenge.
  ///
  /// When the challenge does not set an authenticator attachment, the passkey
  /// is created on a `platform` authenticator (the device itself).
  ///
  /// Send `toJson()` of the result to your server as the
  /// `firstFactorCredential` that completes the registration.
  Future<Fido2Attestation> create(UserRegistrationChallenge challenge) async {
    final registerResponse = await _passkeys.register(
      RegisterRequestType(
        challenge: challenge.challenge,
        relyingParty: relyingParty,
        user: UserType(
          displayName: challenge.user.displayName,
          name: challenge.user.name,
          id: base64UrlEncode(utf8.encode(challenge.user.id)),
        ),
        authSelectionType: AuthenticatorSelectionType(
          authenticatorAttachment:
              challenge.authenticatorSelection.authenticatorAttachment ??
                  'platform',
          requireResidentKey:
              challenge.authenticatorSelection.requireResidentKey,
          residentKey: challenge.authenticatorSelection.residentKey,
          userVerification: challenge.authenticatorSelection.userVerification,
        ),
        pubKeyCredParams: List<PubKeyCredParamType>.from(
          challenge.pubKeyCredParams.map(
            (e) => PubKeyCredParamType(
              type: e.type,
              alg: e.alg,
            ),
          ),
        ),
        timeout: timeout ?? defaultWaitTimeout,
        attestation: challenge.attestation,
        excludeCredentials: List<CredentialType>.from(
          challenge.excludeCredentials.map(
            (e) => CredentialType(
              type: e.type,
              id: e.id,
              transports: [],
            ),
          ),
        ),
      ),
    );

    return Fido2Attestation(
      Fido2AttestationData(
        registerResponse.attestationObject,
        registerResponse.clientDataJSON,
        registerResponse.rawId,
      ),
      'Fido2',
    );
  }

  /// Signs a user action [challenge] with one of the user's passkeys.
  ///
  /// Only the passkeys in `challenge.allowCredentials.webauthn` are offered to
  /// the user. Wrap the result in a [UserActionAssertion] with the challenge's
  /// `challengeIdentifier` before sending it to your server.
  Future<Fido2Assertion> sign(UserActionChallenge challenge) async {
    final fido2Assertion = await _passkeys.authenticate(
      AuthenticateRequestType(
        relyingPartyId: relyingParty.id,
        challenge: challenge.challenge,
        timeout: timeout ?? defaultWaitTimeout,
        userVerification: challenge.userVerification,
        allowCredentials: List<CredentialType>.from(
          challenge.allowCredentials.webauthn.map(
            (e) => CredentialType(
              type: e.type,
              id: e.id,
              transports: [],
            ),
          ),
        ),
        mediation: MediationType.Required,
        preferImmediatelyAvailableCredentials: false,
      ),
    );

    return Fido2Assertion(
      'Fido2',
      Fido2AssertionData(
        fido2Assertion.clientDataJSON,
        fido2Assertion.rawId,
        fido2Assertion.signature,
        fido2Assertion.authenticatorData,
        fido2Assertion.userHandle,
      ),
    );
  }
}
