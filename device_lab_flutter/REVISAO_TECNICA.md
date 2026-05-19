# Revisão técnica do projeto

## O que foi implementado

- Aplicativo Flutter com tela inicial e quatro módulos didáticos.
- Módulo de câmera com `availableCameras`, `CameraController`, preview, captura e troca de câmera.
- Módulo de sensores com streams de acelerômetro, giroscópio e magnetômetro.
- Estimativa simples de orientação com base no acelerômetro.
- Bússola aproximada com magnetômetro.
- Módulo de localização com verificação de serviço ativo, solicitação de permissão e leitura de GPS.
- Módulo de mapa com `flutter_map`, OpenStreetMap e marcador da localização atual.
- Módulo de telefonia e SMS com `url_launcher`, sem envio automático.
- Permissões Android e iOS documentadas e configuradas.
- Teste de widget para validar a tela inicial.
- Script de validação estática para conferir arquivos essenciais, tokens de implementação e XML.

## Validação realizada neste pacote

Foi executado o script:

```bash
python3 scripts/check_project.py
```

Resultado:

```text
Validação estática concluída com sucesso.
```

## Validação que deve ser feita no ambiente do professor

Como os recursos dependem de SDK, permissões e hardware real, execute também:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

Em seguida, teste em um celular físico:

- Permissão de câmera.
- Captura de foto.
- Sensores em movimento.
- Localização/GPS.
- Carregamento do mapa com internet.
- Abertura do discador.
- Abertura do SMS com mensagem preenchida.

## Pontos de atenção

- Emuladores podem não ter câmera, sensores, SMS ou telefonia funcionais.
- GPS em ambiente fechado pode demorar ou falhar.
- O mapa usa blocos online do OpenStreetMap; sem internet ele não carregará.
- A bússola é aproximada e pode sofrer interferência magnética.
- O app não realiza chamada nem envia SMS automaticamente; ele abre o app nativo para confirmação do usuário.
