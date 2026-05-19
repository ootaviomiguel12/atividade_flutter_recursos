#!/usr/bin/env python3
"""Validação estática simples para o projeto Device Lab Flutter.

Este script não substitui `flutter analyze`, `flutter test` nem testes em dispositivo real.
Ele ajuda a verificar arquivos essenciais quando o Flutter SDK não está disponível.
"""
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]

required_files = [
    'pubspec.yaml',
    'lib/main.dart',
    'android/app/src/main/AndroidManifest.xml',
    'android/app/build.gradle',
    'ios/Runner/Info.plist',
    'test/widget_test.dart',
]

required_pubspec_tokens = [
    'camera:',
    'geolocator:',
    'sensors_plus:',
    'flutter_map:',
    'latlong2:',
    'url_launcher:',
]

required_dart_tokens = [
    'CameraController',
    'accelerometerEvents',
    'gyroscopeEvents',
    'magnetometerEvents',
    'Geolocator.getCurrentPosition',
    'FlutterMap',
    "Uri(scheme: 'tel'",
    "Uri(\n      scheme: 'sms'",
]


def fail(message: str) -> None:
    print(f'ERRO: {message}')
    sys.exit(1)


def check_files() -> None:
    for rel in required_files:
        if not (ROOT / rel).exists():
            fail(f'Arquivo obrigatório ausente: {rel}')


def check_pubspec() -> None:
    text = (ROOT / 'pubspec.yaml').read_text(encoding='utf-8')
    for token in required_pubspec_tokens:
        if token not in text:
            fail(f'Dependência ausente no pubspec.yaml: {token}')


def check_dart_text() -> None:
    text = (ROOT / 'lib/main.dart').read_text(encoding='utf-8')
    for token in required_dart_tokens:
        if token not in text:
            fail(f'Trecho esperado ausente no lib/main.dart: {token}')

    pairs = {'(': ')', '[': ']', '{': '}'}
    for opening, closing in pairs.items():
        if text.count(opening) != text.count(closing):
            fail(f'Quantidade incompatível de {opening} e {closing} em lib/main.dart')

    if re.search(r'print\s*\(', text):
        fail('Evite print() no código final; use mensagens de UI ou logs controlados.')


def check_android_manifest() -> None:
    manifest = ROOT / 'android/app/src/main/AndroidManifest.xml'
    ET.parse(manifest)
    text = manifest.read_text(encoding='utf-8')
    for permission in [
        'android.permission.CAMERA',
        'android.permission.ACCESS_FINE_LOCATION',
        'android.permission.ACCESS_COARSE_LOCATION',
    ]:
        if permission not in text:
            fail(f'Permissão Android ausente: {permission}')
    for scheme in ['android:scheme="sms"', 'android:scheme="tel"']:
        if scheme not in text:
            fail(f'Query Android ausente: {scheme}')


def check_ios_plist() -> None:
    plist = ROOT / 'ios/Runner/Info.plist'
    ET.parse(plist)
    text = plist.read_text(encoding='utf-8')
    for key in [
        'NSCameraUsageDescription',
        'NSMicrophoneUsageDescription',
        'NSLocationWhenInUseUsageDescription',
        'NSMotionUsageDescription',
        'LSApplicationQueriesSchemes',
    ]:
        if key not in text:
            fail(f'Chave iOS ausente: {key}')


if __name__ == '__main__':
    check_files()
    check_pubspec()
    check_dart_text()
    check_android_manifest()
    check_ios_plist()
    print('Validação estática concluída com sucesso.')
