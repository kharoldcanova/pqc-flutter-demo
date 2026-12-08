import 'package:flutter/material.dart';

import 'pqc_service.dart';

void main() => runApp(const PqcDemoApp());

class PqcDemoApp extends StatelessWidget {
  const PqcDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Demo criptografía poscuántica',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Criptografía poscuántica')),
      body: IndexedStack(
        index: _tab,
        children: const [EncryptPage(), SignPage()],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.lock), label: 'Cifrar (ML-KEM)'),
          NavigationDestination(icon: Icon(Icons.draw), label: 'Firmar (ML-DSA)'),
        ],
      ),
    );
  }
}

// =============================================================================
// Pestaña 1: cifrado con ML-KEM-768 + AES-256-GCM
// =============================================================================

class EncryptPage extends StatefulWidget {
  const EncryptPage({super.key});

  @override
  State<EncryptPage> createState() => _EncryptPageState();
}

class _EncryptPageState extends State<EncryptPage> {
  final _msg = TextEditingController(text: 'Hola Bob, este mensaje es poscuántico');
  KemDemoResult? _result;
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    final r = await PqcService.encryptDemo(_msg.text);
    setState(() {
      _result = r;
      _busy = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Alice cifra un mensaje para Bob. ML-KEM acuerda un secreto '
          'compartido; con él se deriva una clave AES-256 que cifra el mensaje.',
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _msg,
          decoration: const InputDecoration(
            labelText: 'Mensaje de Alice',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _run,
          icon: const Icon(Icons.play_arrow),
          label: const Text('Ejecutar intercambio'),
        ),
        if (r != null) ...[
          const SizedBox(height: 16),
          _InfoCard(title: '1. Bob genera claves ML-KEM-768', lines: [
            'Clave pública: ${r.publicKeySize} bytes',
            'Clave privada: ${r.secretKeySize} bytes',
            '(Una clave X25519 clásica mide 32 bytes: las PQC son más grandes)',
          ]),
          _InfoCard(title: '2. Alice encapsula', lines: [
            'Ciphertext KEM enviado a Bob: ${r.ciphertextKemSize} bytes',
            'Secreto compartido: ${r.sharedSecretPreview}',
          ]),
          _InfoCard(title: '3. Alice cifra con AES-256-GCM', lines: [
            'Mensaje cifrado: ${r.encryptedPreview}',
          ]),
          _InfoCard(title: '4. Bob desencapsula y descifra', lines: [
            r.secretsMatch
                ? '✅ Ambos obtuvieron el mismo secreto'
                : '❌ Los secretos no coinciden',
            'Texto descifrado: "${r.decryptedText}"',
          ]),
          Text(
            'Tiempo total: ${r.elapsedMs.toStringAsFixed(1)} ms',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ],
    );
  }
}

// =============================================================================
// Pestaña 2: firmas con ML-DSA-65
// =============================================================================

class SignPage extends StatefulWidget {
  const SignPage({super.key});

  @override
  State<SignPage> createState() => _SignPageState();
}

class _SignPageState extends State<SignPage> {
  final _original = TextEditingController(text: 'Transferir 100 USD a la cuenta 42');
  final _received = TextEditingController();

  List<int>? _publicKey;
  List<int>? _secretKey;
  List<int>? _signature;
  bool? _valid;

  void _generateKeys() {
    final (pk, sk) = PqcService.generateSigningKeys();
    setState(() {
      _publicKey = pk;
      _secretKey = sk;
      _signature = null;
      _valid = null;
    });
  }

  void _sign() {
    final sig = PqcService.sign(_secretKey!, _original.text);
    setState(() {
      _signature = sig;
      _received.text = _original.text; // el receptor recibe el mismo mensaje
      _valid = null;
    });
  }

  void _verify() {
    final ok = PqcService.verify(_publicKey!, _received.text, _signature!);
    setState(() => _valid = ok);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Firma un mensaje y verifícalo. Luego modifica el "mensaje recibido" '
          '(simulando un atacante) y verás que la firma deja de ser válida.',
        ),
        const SizedBox(height: 12),
        FilledButton.tonalIcon(
          onPressed: _generateKeys,
          icon: const Icon(Icons.key),
          label: const Text('1. Generar claves ML-DSA-65'),
        ),
        if (_publicKey != null)
          _InfoCard(title: 'Claves generadas', lines: [
            'Clave pública: ${_publicKey!.length} bytes  (Ed25519: 32)',
            'Clave privada: ${_secretKey!.length} bytes',
          ]),
        const SizedBox(height: 12),
        TextField(
          controller: _original,
          decoration: const InputDecoration(
            labelText: 'Mensaje a firmar',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: _publicKey == null ? null : _sign,
          icon: const Icon(Icons.draw),
          label: const Text('2. Firmar'),
        ),
        if (_signature != null) ...[
          _InfoCard(title: 'Firma', lines: [
            'Tamaño: ${_signature!.length} bytes  (Ed25519: 64)',
            PqcService.toHex(_signature!),
          ]),
          const SizedBox(height: 12),
          TextField(
            controller: _received,
            decoration: const InputDecoration(
              labelText: 'Mensaje recibido (edítalo para simular un ataque)',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() => _valid = null),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: _verify,
            icon: const Icon(Icons.verified),
            label: const Text('3. Verificar'),
          ),
        ],
        if (_valid != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              _valid!
                  ? '✅ Firma válida: el mensaje es auténtico'
                  : '❌ Firma inválida: el mensaje fue alterado',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
      ],
    );
  }
}

// =============================================================================
// Widget auxiliar
// =============================================================================

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.lines});

  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            for (final l in lines)
              SelectableText(l, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
