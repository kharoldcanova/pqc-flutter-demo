import 'package:flutter_test/flutter_test.dart';
import 'package:pqc_demo/pqc_service.dart';

void main() {
  group('ML-KEM-768 + AES-256-GCM', () {
    test('el mensaje cifrado se descifra igual y los secretos coinciden', () async {
      const msg = 'Mensaje de prueba poscuántico ñ✓';
      final r = await PqcService.encryptDemo(msg);

      expect(r.secretsMatch, isTrue);
      expect(r.decryptedText, msg);
    });

    test('los tamaños corresponden a FIPS 203 (ML-KEM-768)', () async {
      final r = await PqcService.encryptDemo('x');

      expect(r.publicKeySize, 1184);
      expect(r.secretKeySize, 2400);
      expect(r.ciphertextKemSize, 1088);
    });
  });

  group('ML-DSA-65', () {
    test('una firma válida se verifica', () {
      final (pk, sk) = PqcService.generateSigningKeys();
      final sig = PqcService.sign(sk, 'Transferir 100 USD');

      expect(PqcService.verify(pk, 'Transferir 100 USD', sig), isTrue);
    });

    test('un mensaje alterado invalida la firma', () {
      final (pk, sk) = PqcService.generateSigningKeys();
      final sig = PqcService.sign(sk, 'Transferir 100 USD');

      expect(PqcService.verify(pk, 'Transferir 900 USD', sig), isFalse);
    });

    test('una firma de otra clave no se acepta', () {
      final (_, sk) = PqcService.generateSigningKeys();
      final (otherPk, _) = PqcService.generateSigningKeys();
      final sig = PqcService.sign(sk, 'hola');

      expect(PqcService.verify(otherPk, 'hola', sig), isFalse);
    });

    test('los tamaños corresponden a FIPS 204 (ML-DSA-65)', () {
      final (pk, sk) = PqcService.generateSigningKeys();
      final sig = PqcService.sign(sk, 'hola');

      expect(pk.length, 1952);
      expect(sig.length, 3309);
    });
  });
}
