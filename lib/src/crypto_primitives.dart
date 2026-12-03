import 'dart:typed_data';

import 'package:crypto/crypto.dart' as dart_crypto;
import 'package:cryptography/cryptography.dart';

/// The two primitives the checks need. The only file that imports a crypto
/// library, so a reviewer reads one place (docs/dependencies.md).
class CryptoPrimitives {
  const CryptoPrimitives();

  static final _ed25519 = Ed25519();

  /// SHA-256 of [data] (package `crypto`, by the Dart team).
  Uint8List sha256(List<int> data) =>
      Uint8List.fromList(dart_crypto.sha256.convert(data).bytes);

  /// Ed25519 (RFC 8032) verification of [signature] over [message] with a
  /// 32-byte [publicKey] (package `cryptography`, pure Dart). A key or
  /// signature of the wrong length is a failed verification, not an error.
  Future<bool> ed25519Verify({
    required List<int> publicKey,
    required List<int> message,
    required List<int> signature,
  }) async {
    if (publicKey.length != 32 || signature.length != 64) return false;
    try {
      return await _ed25519.verify(
        message,
        signature: Signature(
          signature,
          publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519),
        ),
      );
    } on Object {
      return false;
    }
  }
}
