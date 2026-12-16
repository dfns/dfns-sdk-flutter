/// Models of the DFNS API payloads that the passkey flows exchange.
///
/// Your server gets the challenges from the DFNS API and passes them to the
/// app. The app signs them with `PasskeysSigner`
/// and sends the result back to your server, which completes the request.
library;

/// A WebAuthn relying party: the domain passkeys are bound to.
class RelyingParty {
  /// The relying party id, a domain such as `acme.com`.
  final String id;

  /// The name shown to the user, such as `Acme`.
  final String name;

  /// Creates a relying party.
  RelyingParty(this.id, this.name);

  /// Parses a relying party from DFNS API JSON.
  factory RelyingParty.fromJson(dynamic json) {
    return RelyingParty(
      json['id'] as String,
      json['name'] as String,
    );
  }
}

/// The DFNS user a registration challenge was issued for.
class UserInformation {
  /// The DFNS user id.
  final String id;

  /// The name shown to the user when the passkey is created.
  final String displayName;

  /// The user name, usually an email address.
  final String name;

  /// Creates the user information.
  UserInformation(this.id, this.displayName, this.name);

  /// Parses user information from DFNS API JSON.
  factory UserInformation.fromJson(dynamic json) {
    return UserInformation(
      json['id'] as String,
      json['displayName'] as String,
      json['name'] as String,
    );
  }
}

/// The credential kinds a user can register, by factor.
class SupportedCredentialKinds {
  /// Credential kinds allowed as a first factor, such as `Fido2`.
  final List<String> firstFactor;

  /// Credential kinds allowed as a second factor.
  final List<String> secondFactor;

  /// Creates the supported credential kinds.
  SupportedCredentialKinds(
    this.firstFactor,
    this.secondFactor,
  );

  /// Parses the supported credential kinds from DFNS API JSON.
  factory SupportedCredentialKinds.fromJson(dynamic json) {
    return SupportedCredentialKinds(
      List<String>.from(json['firstFactor']),
      List<String>.from(json['secondFactor']),
    );
  }
}

/// WebAuthn authenticator requirements for a new passkey.
class AuthenticatorSelectionCriteria {
  /// `platform`, `cross-platform`, or null when any authenticator is allowed.
  final String? authenticatorAttachment;

  /// Whether the passkey must be discoverable: `required`, `preferred` or `discouraged`.
  final String residentKey;

  /// Legacy form of [residentKey] set to `required`.
  final bool requireResidentKey;

  /// Whether the authenticator must verify the user: `required`, `preferred` or `discouraged`.
  final String userVerification;

  /// Creates the selection criteria.
  AuthenticatorSelectionCriteria(
    this.authenticatorAttachment,
    this.residentKey,
    this.requireResidentKey,
    this.userVerification,
  );

  /// Parses the selection criteria from DFNS API JSON.
  factory AuthenticatorSelectionCriteria.fromJson(dynamic json) {
    return AuthenticatorSelectionCriteria(
      json['authenticatorAttachment'] as String?,
      json['residentKey'] as String,
      json['requireResidentKey'] as bool,
      json['userVerification'] as String,
    );
  }
}

/// A key type and signature algorithm the relying party accepts.
class PublicKeyCredentialParameters {
  /// The credential type, always `public-key`.
  final String type;

  /// The COSE algorithm identifier, such as -7 for ES256.
  final int alg;

  /// Creates the credential parameters.
  PublicKeyCredentialParameters(
    this.type,
    this.alg,
  );

  /// Parses the credential parameters from DFNS API JSON.
  factory PublicKeyCredentialParameters.fromJson(dynamic json) {
    return PublicKeyCredentialParameters(
      json['type'] as String,
      json['alg'] as int,
    );
  }
}

/// Identifies an existing credential.
class PublicKeyCredentialDescriptor {
  /// The credential type, always `public-key`.
  final String type;

  /// The base64url-encoded credential id.
  final String id;

  /// Creates the descriptor.
  PublicKeyCredentialDescriptor(
    this.type,
    this.id,
  );

  /// Parses the descriptor from DFNS API JSON.
  factory PublicKeyCredentialDescriptor.fromJson(dynamic json) {
    return PublicKeyCredentialDescriptor(
      json['type'] as String,
      json['id'] as String,
    );
  }
}

/// The user's credentials that can sign a user action challenge.
class AllowCredentials {
  /// Passkeys (WebAuthn credentials). `PasskeysSigner`
  /// offers only these to the passkey prompt.
  final List<PublicKeyCredentialDescriptor> webauthn;

  /// Key credentials, signed with a private key rather than a passkey.
  final List<PublicKeyCredentialDescriptor> key;

  /// Creates the allowed credentials.
  AllowCredentials(
    this.webauthn,
    this.key,
  );

  /// Parses the allowed credentials from DFNS API JSON. A missing list is
  /// read as empty.
  factory AllowCredentials.fromJson(dynamic json) {
    final webauthn = json['webauthn'] ?? const [];
    final key = json['key'] ?? const [];
    return AllowCredentials(
      List<PublicKeyCredentialDescriptor>.from(
        webauthn.map((e) => PublicKeyCredentialDescriptor.fromJson(e)),
      ),
      List<PublicKeyCredentialDescriptor>.from(
        key.map((e) => PublicKeyCredentialDescriptor.fromJson(e)),
      ),
    );
  }
}

/// The challenge returned when a user registration starts, for example by
/// the DFNS delegated registration endpoint.
///
/// Pass it to `PasskeysSigner.create` to create the user's passkey.
class UserRegistrationChallenge {
  /// Token your server sends back with the signed challenge to complete the registration.
  final String temporaryAuthenticationToken;

  /// The user being registered.
  final UserInformation user;

  /// The credential kinds the user can register.
  final SupportedCredentialKinds supportedCredentialKinds;

  /// TOTP provisioning URL, for registering a TOTP second factor.
  final String otpUrl;

  /// The base64url-encoded WebAuthn challenge.
  final String challenge;

  /// Authenticator requirements for the new passkey.
  final AuthenticatorSelectionCriteria authenticatorSelection;

  /// The attestation conveyance preference, such as `direct` or `none`.
  final String attestation;

  /// Key types and algorithms the relying party accepts, in order of preference.
  final List<PublicKeyCredentialParameters> pubKeyCredParams;

  /// Credentials the user already has, which must not be registered again.
  final List<PublicKeyCredentialDescriptor> excludeCredentials;

  /// Creates a registration challenge.
  UserRegistrationChallenge(
    this.temporaryAuthenticationToken,
    this.user,
    this.supportedCredentialKinds,
    this.otpUrl,
    this.challenge,
    this.authenticatorSelection,
    this.attestation,
    this.pubKeyCredParams,
    this.excludeCredentials,
  );

  /// Parses a registration challenge from DFNS API JSON.
  factory UserRegistrationChallenge.fromJson(dynamic json) {
    return UserRegistrationChallenge(
      json['temporaryAuthenticationToken'] as String,
      UserInformation.fromJson(json['user']),
      SupportedCredentialKinds.fromJson(json['supportedCredentialKinds']),
      json['otpUrl'] as String,
      json['challenge'] as String,
      AuthenticatorSelectionCriteria.fromJson(json['authenticatorSelection']),
      json['attestation'] as String,
      List<PublicKeyCredentialParameters>.from(json['pubKeyCredParams']
          .map((e) => PublicKeyCredentialParameters.fromJson(e))),
      List<PublicKeyCredentialDescriptor>.from(json['excludeCredentials']
          .map((e) => PublicKeyCredentialDescriptor.fromJson(e))),
    );
  }
}

/// The new passkey's attestation, as the DFNS API expects it.
class Fido2AttestationData {
  /// The base64url-encoded attestation object.
  final String attestationData;

  /// The base64url-encoded client data JSON.
  final String clientData;

  /// The base64url-encoded credential id.
  final String credId;

  /// Creates the attestation data.
  Fido2AttestationData(
    this.attestationData,
    this.clientData,
    this.credId,
  );

  /// Parses the attestation data from JSON.
  factory Fido2AttestationData.fromJson(dynamic json) {
    return Fido2AttestationData(
      json['attestationData'] as String,
      json['clientData'] as String,
      json['credId'] as String,
    );
  }

  /// Converts to the JSON the DFNS API expects.
  Map<String, dynamic> toJson() => {
        'attestationData': attestationData,
        'clientData': clientData,
        'credId': credId,
      };
}

/// A signed registration challenge, returned by `PasskeysSigner.create`.
///
/// Send `toJson()` to your server as the `firstFactorCredential` of the
/// registration's signed challenge.
class Fido2Attestation {
  /// The passkey's attestation.
  final Fido2AttestationData credentialInfo;

  /// The credential kind, `Fido2`.
  final String credentialKind;

  /// Creates the attestation.
  Fido2Attestation(
    this.credentialInfo,
    this.credentialKind,
  );

  /// Parses the attestation from JSON.
  factory Fido2Attestation.fromJson(dynamic json) {
    return Fido2Attestation(
      Fido2AttestationData.fromJson(json['credentialInfo']),
      json['credentialKind'] as String,
    );
  }

  /// Converts to the JSON the DFNS API expects.
  Map<String, dynamic> toJson() => {
        'credentialInfo': credentialInfo.toJson(),
        'credentialKind': credentialKind,
      };
}

/// A credential kind the user can sign a user action challenge with.
class UserActionCredentialKind {
  /// The credential kind, such as `Fido2` or `Key`.
  final String kind;

  /// `first`, `second` or `either`.
  final String factor;

  /// Deprecated in the DFNS API: always false.
  final bool requiresSecondFactor;

  /// Creates the credential kind.
  UserActionCredentialKind(
    this.kind,
    this.factor,
    this.requiresSecondFactor,
  );

  /// Parses the credential kind from DFNS API JSON.
  factory UserActionCredentialKind.fromJson(dynamic json) {
    return UserActionCredentialKind(
      json['kind'] as String,
      json['factor'] as String,
      json['requiresSecondFactor'] as bool,
    );
  }
}

/// The former name of [UserActionCredentialKind].
@Deprecated('Use UserActionCredentialKind. This name will be removed in 2.0.0.')
typedef SupportedCredentialKinds2 = UserActionCredentialKind;

/// The challenge returned when a user action signature starts (the DFNS
/// "create user action challenge" endpoint).
///
/// Pass it to `PasskeysSigner.sign`, then wrap the result in a
/// [UserActionAssertion] for your server.
class UserActionChallenge {
  /// The attestation conveyance preference.
  final String attestation;

  /// Whether the authenticator must verify the user: `required`, `preferred` or `discouraged`.
  final String userVerification;

  /// URL holding a secret value, used to sign the challenge on another device
  /// or origin.
  final String externalAuthenticationUrl;

  /// The base64url-encoded WebAuthn challenge.
  final String challenge;

  /// Identifies the challenge when the signed result is sent back.
  final String challengeIdentifier;

  /// The credential kinds the user can sign with.
  final List<UserActionCredentialKind> supportedCredentialKinds;

  /// The user's credentials that can sign this challenge.
  final AllowCredentials allowCredentials;

  /// Creates a user action challenge.
  UserActionChallenge(
    this.attestation,
    this.userVerification,
    this.externalAuthenticationUrl,
    this.challenge,
    this.challengeIdentifier,
    this.supportedCredentialKinds,
    this.allowCredentials,
  );

  /// Parses a user action challenge from DFNS API JSON.
  factory UserActionChallenge.fromJson(dynamic json) {
    return UserActionChallenge(
      json['attestation'] as String,
      json['userVerification'] as String,
      json['externalAuthenticationUrl'] as String,
      json['challenge'] as String,
      json['challengeIdentifier'] as String,
      List<UserActionCredentialKind>.from(json['supportedCredentialKinds']
          .map((e) => UserActionCredentialKind.fromJson(e))),
      AllowCredentials.fromJson(json['allowCredentials']),
    );
  }
}

/// The passkey's signature of a user action challenge.
class Fido2AssertionData {
  /// The base64url-encoded client data JSON.
  final String clientData;

  /// The base64url-encoded id of the passkey that signed.
  final String credId;

  /// The base64url-encoded signature.
  final String signature;

  /// The base64url-encoded authenticator data.
  final String authenticatorData;

  /// The base64url-encoded user handle, when the authenticator returns one.
  final String? userHandle;

  /// Creates the assertion data.
  Fido2AssertionData(
    this.clientData,
    this.credId,
    this.signature,
    this.authenticatorData,
    this.userHandle,
  );

  /// Parses the assertion data from JSON. `userHandle` may be missing or null.
  factory Fido2AssertionData.fromJson(dynamic json) {
    return Fido2AssertionData(
      json['clientData'] as String,
      json['credId'] as String,
      json['signature'] as String,
      json['authenticatorData'] as String,
      json['userHandle'] as String?,
    );
  }

  /// Converts to the JSON the DFNS API expects.
  Map<String, dynamic> toJson() => {
        'clientData': clientData,
        'credId': credId,
        'signature': signature,
        'authenticatorData': authenticatorData,
        // The API types userHandle as an optional string: omit it rather than send null.
        if (userHandle != null) 'userHandle': userHandle,
      };
}

/// A signed user action challenge, returned by `PasskeysSigner.sign`.
///
/// Wrap it in a [UserActionAssertion] before sending it to your server.
class Fido2Assertion {
  /// The credential kind, `Fido2`.
  final String kind;

  /// The passkey's signature.
  final Fido2AssertionData credentialAssertion;

  /// Creates the assertion.
  Fido2Assertion(
    this.kind,
    this.credentialAssertion,
  );

  /// Parses the assertion from JSON.
  factory Fido2Assertion.fromJson(dynamic json) {
    return Fido2Assertion(
      json['kind'] as String,
      Fido2AssertionData.fromJson(json['credentialAssertion']),
    );
  }

  /// Converts to the JSON the DFNS API expects.
  Map<String, dynamic> toJson() => {
        'kind': kind,
        'credentialAssertion': credentialAssertion.toJson(),
      };
}

/// The signed user action challenge your server sends to the DFNS API to get
/// a user action signature.
///
/// ```dart
/// final assertion = await signer.sign(challenge);
/// final signed = UserActionAssertion(challenge.challengeIdentifier, assertion);
/// // Send signed.toJson() to your server.
/// ```
class UserActionAssertion {
  /// The [UserActionChallenge.challengeIdentifier] of the signed challenge.
  final String challengeIdentifier;

  /// The first factor signature.
  final Fido2Assertion firstFactor;

  /// Creates the signed user action challenge.
  UserActionAssertion(
    this.challengeIdentifier,
    this.firstFactor,
  );

  /// Parses the signed user action challenge from JSON.
  factory UserActionAssertion.fromJson(dynamic json) {
    return UserActionAssertion(
      json['challengeIdentifier'] as String,
      Fido2Assertion.fromJson(json['firstFactor']),
    );
  }

  /// Converts to the JSON the DFNS API expects.
  Map<String, dynamic> toJson() => {
        'challengeIdentifier': challengeIdentifier,
        'firstFactor': firstFactor.toJson(),
      };
}
