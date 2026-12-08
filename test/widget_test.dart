import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pqc_demo/main.dart';

void main() {
  testWidgets('la app arranca con las dos pestañas', (tester) async {
    await tester.pumpWidget(const PqcDemoApp());

    expect(find.text('Cifrar (ML-KEM)'), findsOneWidget);
    expect(find.text('Firmar (ML-DSA)'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
