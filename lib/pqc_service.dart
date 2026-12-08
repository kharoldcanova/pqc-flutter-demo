// Lógica criptográfica, separada de la UI.
//
// Dos ideas clave:
//   1. ML-KEM NO cifra mensajes: sirve para que dos partes acuerden un
//      secreto compartido. Con ese secreto derivamos una clave AES-256 y
//      ciframos el mensaje con AES-GCM (esquema "KEM + DEM").
//   2. ML-DSA firma mensajes: cualquiera con la clave pública puede verificar
//      que el mensaje no fue alterado y que lo firmó quien tiene la privada.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:pqcrypto/pqcrypto.dart';

/// Resultado de la demo de cifrado, para mostrar en pantalla.
class KemDemoResult {
  KemDemoResult({
    required this.publicKeySize,
    required this.secretKeySize,
    required this.ciphertextKemSize,
    required this.sharedSecretPreview,
    required this.secretsMatch,
    required this.encryptedPreview,
    required this.decryptedText,
    required this.elapsedMs,
  });

  final int publicKeySize;
  final int secretKeySize;
  final int ciphertextKemSize;
  final String sharedSecretPreview;
  final bool secretsMatch;
  final String encryptedPreview;
  final String decryptedText;
  final double elapsedMs;
}

class PqcService {
  // ML-KEM-768: nivel de seguridad NIST 3 (el que usan Chrome, Cloudflare, etc.)
  static final _kem = PqcKem.kyber768;

  // ML-DSA-65: nivel NIST 3, el equilibrio recomendado para firmas.
  static final _dsaParams = DilithiumParams.mlDsa65;

  // Contexto de dominio para las firmas: evita que una firma hecha para
  // esta app se reutilice en otro protocolo. Versionarlo ayuda a migrar.
  static final _ctx = Uint8List.fromList(utf8.encode('pqc-demo-flutter-v1'));

  static final _aes = AesGcm.with256bits();
  static final _hkdf = Hkdf(hmac: Hmac.sha256(), outputLength: 32);

  // ---------------------------------------------------------------------------
  // 1) CIFRADO: ML-KEM-768 + HKDF + AES-256-GCM
  // ---------------------------------------------------------------------------

  /// Simula a Alice enviándole un mensaje cifrado a Bob.
  static Future<KemDemoResult> encryptDemo(String message) async {
    final sw = Stopwatch()..start();

    // Paso 1 (Bob): genera su par de claves y publica la clave pública.
    final (bobPublicKey, bobSecretKey) = _kem.generateKeyPair();

    // Paso 2 (Alice): con la clave pública de Bob "encapsula" un secreto.
    // Obtiene un secreto compartido + un ciphertext que le manda a Bob.
    final (kemCiphertext, aliceSharedSecret) = _kem.encapsulate(bobPublicKey);

    // Paso 3 (Alice): deriva una clave AES del secreto y cifra el mensaje.
    final aliceAesKey = await _deriveAesKey(aliceSharedSecret);
    final secretBox = await _aes.encrypt(
      utf8.encode(message),
      secretKey: aliceAesKey,
    );
    // Alice envía a Bob: kemCiphertext + secretBox (nonce, cifrado, MAC).

    // Paso 4 (Bob): "desencapsula" con su clave privada => mismo secreto.
    final bobSharedSecret = _kem.decapsulate(bobSecretKey, kemCiphertext);

    // Paso 5 (Bob): deriva la misma clave AES y descifra.
    final bobAesKey = await _deriveAesKey(bobSharedSecret);
    final clearBytes = await _aes.decrypt(secretBox, secretKey: bobAesKey);

    sw.stop();

    return KemDemoResult(
      publicKeySize: bobPublicKey.length,
      secretKeySize: bobSecretKey.length,
      ciphertextKemSize: kemCiphertext.length,
      sharedSecretPreview: toHex(aliceSharedSecret),
      secretsMatch: _equals(aliceSharedSecret, bobSharedSecret),
      encryptedPreview: toHex(secretBox.cipherText),
      decryptedText: utf8.decode(clearBytes),
      elapsedMs: sw.elapsedMicroseconds / 1000,
    );
  }

  /// Nunca uses el secreto del KEM directo como clave: pásalo por un KDF.
  /// El "info" ata la clave a su propósito (aquí, cifrar con AES-GCM).
  static Future<SecretKey> _deriveAesKey(List<int> sharedSecret) {
    return _hkdf.deriveKey(
      secretKey: SecretKey(sharedSecret),
      nonce: const <int>[],
      info: utf8.encode('pqc-demo aes-256-gcm v1'),
    );
  }

  // ---------------------------------------------------------------------------
  // 2) FIRMAS: ML-DSA-65
  // ---------------------------------------------------------------------------

  /// Devuelve (clavePública, clavePrivada).
  static (List<int>, List<int>) generateSigningKeys() {
    final (pk, sk) = MlDsa.generateKeyPair(_dsaParams);
    return (pk, sk);
  }

  static List<int> sign(List<int> secretKey, String message) {
    return MlDsa.sign(
      Uint8List.fromList(secretKey),
      Uint8List.fromList(utf8.encode(message)),
      _dsaParams,
      ctx: _ctx,
    );
  }

  static bool verify(List<int> publicKey, String message, List<int> signature) {
    return MlDsa.verify(
      Uint8List.fromList(publicKey),
      Uint8List.fromList(utf8.encode(message)),
      Uint8List.fromList(signature),
      _dsaParams,
      ctx: _ctx,
    );
  }

  // ---------------------------------------------------------------------------
  // Utilidades
  // ---------------------------------------------------------------------------

  /// Hex de los primeros [max] bytes, para mostrar sin saturar la pantalla.
  static String toHex(List<int> bytes, [int max = 16]) {
    final shown = bytes.take(max).map((b) => b.toRadixString(16).padLeft(2, '0'));
    return '${shown.join()}${bytes.length > max ? '…' : ''}';
  }

  // Comparación en tiempo constante (buena práctica con secretos).
  static bool _equals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
