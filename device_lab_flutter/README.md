# Device Lab Flutter

Projeto didático em Flutter/Dart para ensinar recursos do dispositivo no Ensino Médio Técnico:

- Câmera: pré-visualização e captura de foto.
- Sensores: acelerômetro, giroscópio e magnetômetro.
- Orientação: estimativa simples com acelerômetro e bússola aproximada com magnetômetro.
- Localização: solicitação de permissão e leitura do GPS.
- Mapas: exibição com `flutter_map` e OpenStreetMap, sem chave de API.
- Telefonia e SMS: abertura do discador e do app de mensagens com `url_launcher`.

## Requisitos recomendados

- Flutter 3.19 ou superior.
- Dart 3.3 ou superior.
- Android SDK com `compileSdk` 35 ou superior.
- Java 17.
- Para Android: aparelho físico recomendado para câmera, GPS e sensores.
- Para iOS: macOS + Xcode + CocoaPods.

> Observação importante: sensores, câmera, GPS, telefone e SMS dependem do hardware e das permissões do aparelho. Emuladores podem não ter todos os sensores.

## Como executar

Abra a pasta do projeto no terminal e execute:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Para Android físico:

```bash
flutter devices
flutter run -d <ID_DO_DISPOSITIVO>
```

## Caso o Android Studio informe ausência de arquivos gerados

Se o projeto for aberto em um ambiente que exige recriação de arquivos de plataforma, execute dentro da pasta do projeto:

```bash
flutter create . --platforms=android,ios --org br.edu --project-name device_lab_flutter
flutter pub get
```

Depois confira se as permissões abaixo continuam nos arquivos de plataforma:

- `android/app/src/main/AndroidManifest.xml`
- `ios/Runner/Info.plist`

## Permissões Android usadas

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
```

O arquivo também possui `<queries>` para que `tel:` e `sms:` possam ser verificados corretamente no Android 11 ou superior.

## Permissões iOS usadas

```xml
<key>NSCameraUsageDescription</key>
<key>NSMicrophoneUsageDescription</key>
<key>NSLocationWhenInUseUsageDescription</key>
<key>NSMotionUsageDescription</key>
<key>LSApplicationQueriesSchemes</key>
```

## Estrutura principal

```text
lib/main.dart                         Código completo da aplicação
android/app/src/main/AndroidManifest.xml Permissões Android
android/app/build.gradle              Configuração Android
ios/Runner/Info.plist                 Permissões iOS
scripts/check_project.py              Validação estática básica dos arquivos
```

## Checklist de teste em sala de aula

1. Abrir a tela inicial e confirmar os quatro módulos.
2. Câmera: permitir acesso e capturar uma foto.
3. Sensores: movimentar o celular e observar os valores X, Y e Z.
4. Localização: permitir GPS e confirmar latitude/longitude.
5. Mapa: verificar se os blocos do OpenStreetMap carregam com internet ativa.
6. Telefonia: abrir discador com número de teste.
7. SMS: abrir app de mensagens com texto preenchido.

## Observações didáticas

- O app não envia SMS automaticamente; ele abre o aplicativo de mensagens para o usuário confirmar.
- O app não realiza ligação automaticamente; ele abre o discador.
- O mapa usa OpenStreetMap via `flutter_map`, sem cobrança de API e sem chave do Google Maps.
- A bússola é aproximada, pois um cálculo profissional exigiria compensação de inclinação e calibração magnética.
