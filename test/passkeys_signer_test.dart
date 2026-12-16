import 'dart:convert';

import 'package:dfns_sdk_flutter/dfns_sdk_flutter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';

/// Records the requests and returns fixed responses, instead of showing the
/// platform passkey prompt.
class FakeAuthenticator extends Fake implements PasskeyAuthenticator {
  RegisterRequestType? registerRequest;
  AuthenticateRequestType? authenticateRequest;

  @override
  Future<RegisterResponseType> register(RegisterRequestType request) async {
    registerRequest = request;
    return const RegisterResponseType(
      id: 'cred-id',
      rawId: 'raw-cred-id',
      clientDataJSON: 'client-data',
      attestationObject: 'attestation-object',
      transports: [],
    );
  }

  @override
  Future<AuthenticateResponseType> authenticate(
    AuthenticateRequestType request,
  ) async {
    authenticateRequest = request;
    return AuthenticateResponseType(
      id: 'cred-id',
      rawId: 'raw-cred-id',
      clientDataJSON: 'client-data',
      authenticatorData: 'auth-data',
      signature: 'signature',
      userHandle: 'user-handle',
    );
  }
}

UserRegistrationChallenge registrationChallenge({
  String? authenticatorAttachment,
}) =>
    UserRegistrationChallenge.fromJson({
      'temporaryAuthenticationToken': 'temp-token',
      'user': {
        'id': 'us-1a2b3-c4d5e-6f7g8h9i0j1k2l3m',
        'displayName': 'Jane',
        'name': 'jane@acme.com',
      },
      'supportedCredentialKinds': {
        'firstFactor': ['Fido2'],
        'secondFactor': <String>[],
      },
      'otpUrl': 'otpauth://totp/acme',
      'challenge': 'registration-challenge',
      'authenticatorSelection': {
        'authenticatorAttachment': authenticatorAttachment,
        'residentKey': 'required',
        'requireResidentKey': true,
        'userVerification': 'required',
      },
      'attestation': 'direct',
      'pubKeyCredParams': [
        {'type': 'public-key', 'alg': -7},
        {'type': 'public-key', 'alg': -257},
      ],
      'excludeCredentials': [
        {'type': 'public-key', 'id': 'existing-cred'},
      ],
    });

UserActionChallenge userActionChallenge() => UserActionChallenge.fromJson({
      'attestation': 'direct',
      'userVerification': 'required',
      'externalAuthenticationUrl': '',
      'challenge': 'action-challenge',
      'challengeIdentifier': 'challenge-id',
      'supportedCredentialKinds': [
        {'kind': 'Fido2', 'factor': 'first', 'requiresSecondFactor': false},
      ],
      'allowCredentials': {
        'webauthn': [
          {'type': 'public-key', 'id': 'passkey-1'},
        ],
        'key': [
          {'type': 'public-key', 'id': 'key-1'},
        ],
      },
    });

void main() {
  group('PasskeysSigner constructor', () {
    test('builds the relying party from id and name', () {
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
      );

      expect(signer.relyingParty.id, 'acme.com');
      expect(signer.relyingParty.name, 'Acme');
    });

    test('timeout defaults to null when omitted', () {
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
      );

      expect(signer.timeout, isNull);
    });

    test('stores the provided timeout', () {
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        timeout: 30000,
      );

      expect(signer.timeout, 30000);
    });

    test('throws when the relying party id is empty', () {
      expect(
        () => PasskeysSigner(
          relyingPartyId: '',
          relyingPartyName: 'Acme',
        ),
        throwsArgumentError,
      );
    });

    test('throws when the relying party name is empty', () {
      expect(
        () => PasskeysSigner(
          relyingPartyId: 'acme.com',
          relyingPartyName: '',
        ),
        throwsArgumentError,
      );
    });
  });

  test('defaultWaitTimeout is 60000ms', () {
    expect(defaultWaitTimeout, 60000);
  });

  group('PasskeysSigner.create', () {
    test('maps the registration challenge to the passkey request', () async {
      final fake = FakeAuthenticator();
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        timeout: 30000,
        authenticator: fake,
      );

      await signer.create(registrationChallenge());
      final request = fake.registerRequest!;

      expect(request.challenge, 'registration-challenge');
      expect(request.relyingParty.id, 'acme.com');
      expect(request.relyingParty.name, 'Acme');
      expect(request.user.name, 'jane@acme.com');
      expect(request.user.displayName, 'Jane');
      expect(request.timeout, 30000);
      expect(request.attestation, 'direct');
      expect(request.pubKeyCredParams?.map((p) => p.alg), [-7, -257]);
      expect(request.excludeCredentials.single.id, 'existing-cred');
      // Nullable from passkeys 2.14.0, required before.
      final AuthenticatorSelectionType? selection = request.authSelectionType;
      expect(selection?.residentKey, 'required');
      expect(selection?.userVerification, 'required');
    });

    test('encodes the DFNS user id as base64url', () async {
      final fake = FakeAuthenticator();
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        authenticator: fake,
      );

      await signer.create(registrationChallenge());

      expect(
        utf8.decode(base64Url.decode(fake.registerRequest!.user.id)),
        'us-1a2b3-c4d5e-6f7g8h9i0j1k2l3m',
      );
    });

    test('uses a platform authenticator when the challenge sets none',
        () async {
      final fake = FakeAuthenticator();
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        authenticator: fake,
      );

      String? attachment() {
        final AuthenticatorSelectionType? selection =
            fake.registerRequest!.authSelectionType;
        return selection?.authenticatorAttachment;
      }

      await signer.create(registrationChallenge());
      expect(attachment(), 'platform');

      await signer.create(
        registrationChallenge(authenticatorAttachment: 'cross-platform'),
      );
      expect(attachment(), 'cross-platform');
    });

    test('returns a Fido2 attestation from the passkey response', () async {
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        authenticator: FakeAuthenticator(),
      );

      final attestation = await signer.create(registrationChallenge());

      expect(attestation.toJson(), {
        'credentialInfo': {
          'attestationData': 'attestation-object',
          'clientData': 'client-data',
          'credId': 'raw-cred-id',
        },
        'credentialKind': 'Fido2',
      });
    });
  });

  group('PasskeysSigner.sign', () {
    test('offers only the webauthn credentials to the passkey prompt',
        () async {
      final fake = FakeAuthenticator();
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        authenticator: fake,
      );

      await signer.sign(userActionChallenge());
      final request = fake.authenticateRequest!;

      expect(request.relyingPartyId, 'acme.com');
      expect(request.challenge, 'action-challenge');
      expect(request.userVerification, 'required');
      expect(request.timeout, defaultWaitTimeout);
      final List<CredentialType>? allowed = request.allowCredentials;
      expect(allowed?.map((c) => c.id), ['passkey-1']);
    });

    test('returns a Fido2 assertion from the passkey response', () async {
      final signer = PasskeysSigner(
        relyingPartyId: 'acme.com',
        relyingPartyName: 'Acme',
        authenticator: FakeAuthenticator(),
      );

      final challenge = userActionChallenge();
      final assertion = await signer.sign(challenge);

      expect(
        UserActionAssertion(challenge.challengeIdentifier, assertion).toJson(),
        {
          'challengeIdentifier': 'challenge-id',
          'firstFactor': {
            'kind': 'Fido2',
            'credentialAssertion': {
              'clientData': 'client-data',
              'credId': 'raw-cred-id',
              'signature': 'signature',
              'authenticatorData': 'auth-data',
              'userHandle': 'user-handle',
            },
          },
        },
      );
    });
  });

  test('the deprecated SupportedCredentialKinds2 name still works', () {
    // ignore: deprecated_member_use_from_same_package
    final SupportedCredentialKinds2 kind =
        userActionChallenge().supportedCredentialKinds.single;

    expect(kind, isA<UserActionCredentialKind>());
    expect(kind.kind, 'Fido2');
  });
}
