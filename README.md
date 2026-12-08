# 🔐 PQC Flutter Demo: criptografía poscuántica frente a la era de la IA

[![CI y despliegue](https://github.com/kharoldcanova/pqc-flutter-demo/actions/workflows/ci.yml/badge.svg)](https://github.com/kharoldcanova/pqc-flutter-demo/actions/workflows/ci.yml)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)
![NIST](https://img.shields.io/badge/NIST-FIPS%20203%20%7C%20FIPS%20204-green)
![License](https://img.shields.io/badge/licencia-MIT-blue)

**🌐 Demo en vivo:** https://kharoldcanova.github.io/pqc-flutter-demo/

Aplicación Flutter que implementa, de punta a punta y en Dart puro, los nuevos estándares de criptografía poscuántica del NIST: **ML-KEM-768** para establecer claves y **ML-DSA-65** para firmas digitales, combinados con **HKDF** y **AES-256-GCM**. Funciona en Android, iOS, web, Linux, macOS y Windows desde una sola base de código.

> Proyecto de investigación y aprendizaje de [Kharold Canova](https://kharoldcanova.github.io/), AI Engineer. Lo hice para entender y poner en práctica la respuesta de la industria a una de las discusiones de seguridad más relevantes de 2026.

---

## 📰 El problema: la IA entra en la ecuación criptográfica

Durante años se pensó que la principal amenaza para la criptografía de clave pública (RSA, curvas elípticas) llegaría con el **"Q-Day"**: el día en que un computador cuántico suficientemente grande pueda ejecutar el algoritmo de Shor. A fines de 2026 apareció un segundo frente: **la IA aplicada al criptoanálisis**.

| Fecha | Hecho |
|---|---|
| **Jul 2026** | Un modelo de frontera encontró, con un benchmark de criptoanálisis, debilidades nuevas en la firma poscuántica candidata **HAWK** y en versiones reducidas de AES. |
| **30 nov 2026** | Anthropic publicó investigaciones en las que modelos de IA analizaron debilidades teóricas en esquemas basados en **retículas** (lattices), la familia de ML-KEM y ML-DSA. Según el grupo independiente de criptógrafos *Cryptography Incident Review Group*, los ataques requieren más cómputo que los ya conocidos, que de por sí son impracticables. |
| **2 dic 2026** | La **NSA**, junto con CISA y ONCD, informó que laboratorios de IA le comunicaron hallazgos que afectan "algunos sistemas criptográficos en uso". Evaluaron que **no es una amenaza inmediata ni generalizada**, pero pidieron **acelerar de inmediato** la migración a criptografía poscuántica. Amazon, Anthropic, Apple, Cloudflare, Google, Microsoft, OpenAI y Oracle firmaron un comunicado conjunto de apoyo. |
| **3 dic 2026** | El **NIST** reafirmó su confianza en los estándares poscuánticos y anunció un calendario más agresivo para retirar la criptografía vulnerable. Cloudflare adelantó su propia migración de 2029 a 2027. |

### ¿Por qué importa aunque nada esté "roto" hoy?

1. **Recolectar ahora, descifrar después.** Un adversario puede guardar hoy tráfico cifrado con RSA o ECDH y descifrarlo cuando tenga la capacidad, sea cuántica o algorítmica. Los datos con vida larga (salud, finanzas, datos de entrenamiento de IA) ya están expuestos a ese riesgo.
2. **Los estándares podrían durar menos.** Si la IA acelera el criptoanálisis, un algoritmo puede pasar de "seguro" a "debilitado" en meses en lugar de décadas.
3. **El hardware tarda en renovarse.** Un dispositivo que se compra hoy podría seguir en uso cuando su criptografía ya no sirva.

La conclusión práctica en la que coinciden la NSA, el NIST y la ANSSI de Francia es esta: **migrar ya a criptografía poscuántica, usar esquemas híbridos y diseñar sistemas criptoágiles.** Este proyecto pone en práctica esa respuesta.

---

## 🧮 Algoritmos implementados y por qué

| Componente | Algoritmo | Estándar | Rol en la app | Por qué este y no otro |
|---|---|---|---|---|
| Establecer claves | **ML-KEM-768** (Kyber) | NIST FIPS 203 | Alice y Bob acuerdan un secreto compartido de 32 bytes | Reemplaza a RSA y ECDH, que son vulnerables al algoritmo de Shor. El nivel 768 (seguridad NIST 3) es el que ya usan Chrome, Cloudflare y OpenSSH en sus modos híbridos. |
| Derivar la clave | **HKDF-SHA256** | RFC 5869 | Convierte el secreto del KEM en una clave AES con un propósito definido | Nunca se usa el secreto crudo como clave. El campo `info` ata la clave a su uso (separación de dominios). |
| Cifrar | **AES-256-GCM** | NIST SP 800-38D | Cifra y autentica el mensaje | La criptografía simétrica resiste a la computación cuántica. El algoritmo de Grover solo reduce la seguridad a la mitad, así que AES-256 mantiene unos 128 bits efectivos. GCM además detecta manipulación. |
| Firmar | **ML-DSA-65** (Dilithium) | NIST FIPS 204 | Firma y verifica mensajes; detecta alteraciones | Reemplaza a ECDSA, Ed25519 y RSA-PSS. ML-DSA-65 (nivel 3) es el balance recomendado entre seguridad y tamaño, y forma parte de la suite CNSA 2.0 que prioriza la NSA. |

### Flujo de cifrado (KEM + DEM)

```mermaid
sequenceDiagram
    participant A as Alice
    participant B as Bob
    B->>B: (pk, sk) = ML-KEM-768.KeyGen()
    B->>A: pk (1.184 bytes)
    A->>A: (ct, ss) = Encaps(pk)
    A->>A: k = HKDF(ss, info)
    A->>A: c = AES-256-GCM(k, mensaje)
    A->>B: ct (1.088 bytes) + c
    B->>B: ss = Decaps(sk, ct)
    B->>B: k = HKDF(ss, info)
    B->>B: mensaje = AES-256-GCM⁻¹(k, c)
```

> **Idea clave:** ML-KEM **no cifra mensajes**. Es un *Key Encapsulation Mechanism*: produce un secreto compartido, y el mensaje se cifra con un algoritmo simétrico. Es el mismo patrón que usan TLS 1.3 híbrido y HPKE.

### El costo de la seguridad poscuántica: el tamaño

| | Clásico | Poscuántico | Factor |
|---|---|---|---|
| Clave pública para establecer claves | X25519: 32 B | ML-KEM-768: 1.184 B | ~37× |
| Clave pública de firma | Ed25519: 32 B | ML-DSA-65: 1.952 B | ~61× |
| Firma | Ed25519: 64 B | ML-DSA-65: 3.309 B | ~52× |

La app muestra estos tamaños en pantalla. En sistemas reales esto afecta el diseño de APIs, los esquemas de base de datos, los tokens (un JWT firmado con ML-DSA es mucho más pesado) y el rendimiento en redes móviles.

---

## 🧠 Decisiones de diseño

- **Separación entre criptografía y UI:** toda la lógica vive en [`lib/pqc_service.dart`](lib/pqc_service.dart), comentada paso a paso. La UI solo la consume.
- **Contexto de firma con versión** (`pqc-demo-flutter-v1`): ML-DSA admite un *context string* que impide reutilizar una firma en otro protocolo. Al tener versión, se puede migrar de algoritmo sin ambigüedad. Es criptoagilidad aplicada.
- **Comparación de secretos en tiempo constante**, para no filtrar información por tiempos de ejecución.
- **Dart puro, sin FFI:** el paquete [`pqcrypto`](https://pub.dev/packages/pqcrypto) implementa FIPS 203 y 204, valida contra los vectores de prueba oficiales del NIST (KAT) y compila incluso a web.
- **Pruebas automáticas:** [`test/pqc_service_test.dart`](test/pqc_service_test.dart) verifica que el descifrado funcione de ida y vuelta, que una firma alterada se rechace, que la firma de otra clave no se acepte y que los tamaños coincidan exactamente con los de FIPS 203 y 204.
- **CI/CD:** GitHub Actions analiza, prueba, compila para web y publica la demo en GitHub Pages en cada push.

## ⚖️ Una nota honesta sobre las retículas

ML-KEM y ML-DSA se basan en retículas, la misma familia que analizó la investigación de noviembre de 2026. El consenso actual es que siguen siendo seguros: los ataques conocidos son teóricos y no se pueden ejecutar en la práctica, y el NIST reafirmó su confianza. Pero esa investigación es justamente la razón por la que las agencias recomiendan **no depender de una sola familia matemática**. Por eso la hoja de ruta incluye:

## 🗺️ Hoja de ruta

- [ ] **Intercambio de claves híbrido X-Wing** (X25519 + ML-KEM-768): seguro mientras **al menos uno** de los dos algoritmos lo sea.
- [ ] **SLH-DSA** (FIPS 205) como firma alternativa basada solo en funciones hash, una suposición matemática más conservadora que las retículas.
- [ ] Selección de algoritmo por configuración (criptoagilidad completa) con metadatos de algoritmo y versión en cada mensaje.
- [ ] Ejecutar las operaciones en un `Isolate` para no bloquear la UI.
- [ ] Guardar las claves privadas en Keychain o Keystore con `flutter_secure_storage`.

---

## 🚀 Ejecutar localmente

```bash
git clone https://github.com/kharoldcanova/pqc-flutter-demo.git
cd pqc-flutter-demo
flutter create --project-name pqc_demo .   # genera las carpetas de plataforma
flutter pub get
flutter test                               # corre las pruebas criptográficas
flutter run -d chrome                      # o -d linux / android / ios
```

## 📁 Estructura

```
lib/
├── main.dart            # UI: pestañas de Cifrar (ML-KEM) y Firmar (ML-DSA)
└── pqc_service.dart     # ML-KEM-768, HKDF, AES-256-GCM, ML-DSA-65
test/
├── pqc_service_test.dart
└── widget_test.dart
.github/workflows/ci.yml # análisis, pruebas, build web y despliegue en Pages
```

## ⚠️ Aviso

Es un proyecto **educativo y de demostración**. No ha pasado una auditoría de seguridad ni está validado bajo FIPS 140. En producción conviene priorizar TLS híbrido bien configurado, módulos validados, almacenamiento seguro de claves y esquemas híbridos.

## 📚 Referencias

- NIST FIPS 203: [ML-KEM](https://csrc.nist.gov/pubs/fips/203/final) · FIPS 204: [ML-DSA](https://csrc.nist.gov/pubs/fips/204/final) · FIPS 205: [SLH-DSA](https://csrc.nist.gov/pubs/fips/205/final)
- NIST CSWP 39: [Considerations for Achieving Crypto Agility](https://nvlpubs.nist.gov/nistpubs/CSWP/NIST.CSWP.39.pdf)
- Axios: [Encryption's new race against time](https://www.axios.com/2026/12/01/ai-anthropic-encryption-quantum-agility)
- MIT Technology Review: [What you need to know about AI's potential threat to encryption](https://technologyreview.com/2026/11/30/1150115/explain-ai-potential-threat-encryption)
- CSO Online: [NSA urges immediate post-quantum shift after AI labs report cryptography breakthroughs](https://www.csoonline.com/article/4256210/nsa-urges-immediate-post-quantum-shift-after-ai-labs-report-cryptography-breakthroughs.html)
- Info-Tech: [NSA Issues Advisory on Post-Quantum Cryptography](https://www.infotech.com/research/nsa-issues-advisory-on-post-quantum-cryptography-what-cios-and-cisos-need-to-do-now)
- Bruce Schneier: [Measuring LLMs' Ability to Perform Cryptanalysis](https://schneier.com/blog/archives/2026/07/measuring-llms-ability-to-perform-cryptanalysis.html)
- Paquete Dart: [pqcrypto](https://pub.dev/packages/pqcrypto)

---

Hecho por **Kharold Canova** · [Portafolio](https://kharoldcanova.github.io/) · Licencia MIT
