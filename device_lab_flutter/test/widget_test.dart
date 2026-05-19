import 'package:device_lab_flutter/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a tela inicial mostra os quatro módulos principais', (tester) async {
    await tester.pumpWidget(const DeviceLabApp());

    expect(find.text('Device Lab Flutter'), findsWidgets);
    expect(find.text('Câmera'), findsOneWidget);
    expect(find.text('Sensores e orientação'), findsOneWidget);
    expect(find.text('Localização e mapa'), findsOneWidget);
    expect(find.text('Telefone e SMS'), findsOneWidget);
    expect(find.byIcon(Icons.photo_camera), findsOneWidget);
    expect(find.byIcon(Icons.explore), findsOneWidget);
    expect(find.byIcon(Icons.map), findsOneWidget);
    expect(find.byIcon(Icons.sms), findsOneWidget);
  });
}
