import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DeviceLabApp());
}

class DeviceLabApp extends StatelessWidget {
  const DeviceLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Device Lab Flutter',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          clipBehavior: Clip.antiAlias,
          margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = <FeatureItem>[
      FeatureItem(
        title: 'Diário de Campo (Câmera)',
        subtitle: 'Capturar foto e registrar visita com GPS.',
        icon: Icons.photo_camera,
        builder: (_) => const CameraScreen(),
      ),
      FeatureItem(
        title: 'Sensores e orientação',
        subtitle: 'Ler acelerômetro, giroscópio e magnetômetro.',
        icon: Icons.explore,
        builder: (_) => const SensorsScreen(),
      ),
      FeatureItem(
        title: 'Localização e mapa',
        subtitle: 'Obter GPS e exibir a posição no OpenStreetMap.',
        icon: Icons.map,
        builder: (_) => const LocationMapScreen(),
      ),
      FeatureItem(
        title: 'Telefone e SOS',
        subtitle: 'Abrir discador e pedir ajuda via SMS com GPS.',
        icon: Icons.sms,
        builder: (_) => const PhoneSmsScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Lab Flutter'),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Text(
              'Projeto didático com os desafios de hardware integrados.',
              style: TextStyle(fontSize: 16),
            ),
          ),
          for (final item in items)
            Card(
              elevation: 1,
              child: ListTile(
                leading: CircleAvatar(child: Icon(item.icon)),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(item.subtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: item.builder),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class FeatureItem {
  const FeatureItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final WidgetBuilder builder;
}

// DESAFIO 1: CLASSE REGISTRO DE CAMPO
class RegistroCampo {
  final DateTime data;
  final double latitude;
  final double longitude;
  final String fotoPath;

  RegistroCampo({
    required this.data,
    required this.latitude,
    required this.longitude,
    required this.fotoPath,
  });
}

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  XFile? _lastPhoto;
  bool _loading = true;
  bool _takingPicture = false;
  String? _message;

  // Lista para o Desafio 1
  final List<RegistroCampo> _registros = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      controller.dispose();
      _controller = null;
    } else if (state == AppLifecycleState.resumed) {
      _startCamera();
    }
  }

  Future<void> _startCamera([CameraDescription? selectedCamera]) async {
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        setState(() {
          _message = 'Nenhuma câmera foi encontrada neste dispositivo.';
          _loading = false;
        });
        return;
      }

      final camera = selectedCamera ?? _cameras.first;
      final oldController = _controller;
      _controller = null;
      await oldController?.dispose();

      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      _controller = controller;
      await controller.initialize();

      if (!mounted) return;
      setState(() => _loading = false);
    } on CameraException catch (error) {
      if (!mounted) return;
      setState(() {
        _message = _cameraErrorMessage(error);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'Falha ao iniciar a câmera: $error';
        _loading = false;
      });
    }
  }

  String _cameraErrorMessage(CameraException error) {
    switch (error.code) {
      case 'CameraAccessDenied':
      case 'CameraAccessDeniedWithoutPrompt':
        return 'Permissão de câmera negada. Ative nas configurações.';
      default:
        return 'Erro da câmera (${error.code})';
    }
  }

  Future<void> _takePicture() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized || _takingPicture) return;

    setState(() {
      _takingPicture = true;
      _message = null;
    });

    try {
      final photo = await controller.takePicture();
      if (!mounted) return;
      setState(() => _lastPhoto = photo);
      _showSnack('Foto capturada! Agora você pode registrar a visita.');
    } catch (error) {
      if (!mounted) return;
      setState(() => _message = 'Não foi possível capturar a foto: $error');
    } finally {
      if (mounted) setState(() => _takingPicture = false);
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    final current = _controller?.description;
    final currentIndex = _cameras.indexWhere((camera) => camera.name == current?.name);
    final nextIndex = (currentIndex + 1) % _cameras.length;
    await _startCamera(_cameras[nextIndex]);
  }

  // DESAFIO 1: FUNÇÃO PARA REGISTRAR VISITA (FOTO + GPS)
  Future<void> _registrarVisita() async {
    if (_lastPhoto == null) {
      _showSnack('Falta a foto! Tire uma foto antes de registrar a visita.');
      return;
    }

    setState(() => _loading = true);

    try {
      // Validando o GPS
      final servicesEnabled = await Geolocator.isLocationServiceEnabled();
      if (!servicesEnabled) throw 'Ative o GPS do aparelho.';

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) throw 'Permissão negada.';
      }
      if (permission == LocationPermission.deniedForever) throw 'Permissão bloqueada.';

      // Pegando posição
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(timeLimit: Duration(seconds: 10)),
      );

      // Salvando no diário
      setState(() {
        _registros.add(RegistroCampo(
          data: DateTime.now(),
          latitude: position.latitude,
          longitude: position.longitude,
          fotoPath: _lastPhoto!.path,
        ));
        _lastPhoto = null; // Reseta a foto para a próxima
      });

      _showSnack('Visita salva com sucesso!');
    } catch (error) {
      _showSnack('Faltou a localização: $error');
    } finally {
      setState(() => _loading = false);
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      appBar: AppBar(title: const Text('Diário de Campo')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (_message != null) _ErrorBox(message: _message!),
          if (!_loading && controller != null && controller.value.isInitialized)
            AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: CameraPreview(controller),
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _takingPicture ? null : _takePicture,
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capturar foto'),
              ),
              OutlinedButton.icon(
                onPressed: _switchCamera,
                icon: const Icon(Icons.flip_camera_android),
                label: const Text('Trocar câmera'),
              ),
            ],
          ),
          if (_lastPhoto != null) ...[
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(File(_lastPhoto!.path), height: 150, fit: BoxFit.cover),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading ? null : _registrarVisita,
                icon: const Icon(Icons.save),
                style: FilledButton.styleFrom(backgroundColor: Colors.green),
                label: const Text('Registrar visita no Diário (Salvar GPS)'),
              ),
            ),
          ],

          // DESAFIO 1: EXIBINDO A LISTA DE REGISTROS
          if (_registros.isNotEmpty) ...[
            const Divider(height: 32),
            Text(
                'Registros Salvos (${_registros.length})',
                style: Theme.of(context).textTheme.titleLarge
            ),
            const SizedBox(height: 8),
            for (final reg in _registros.reversed)
              Card(
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(File(reg.fotoPath), width: 50, height: 50, fit: BoxFit.cover),
                  ),
                  title: Text('${reg.data.day}/${reg.data.month} às ${reg.data.hour}:${reg.data.minute}'),
                  subtitle: Text('Lat: ${reg.latitude.toStringAsFixed(4)}\nLon: ${reg.longitude.toStringAsFixed(4)}'),
                  isThreeLine: true,
                ),
              ),
          ]
        ],
      ),
    );
  }
}

class SensorsScreen extends StatefulWidget {
  const SensorsScreen({super.key});

  @override
  State<SensorsScreen> createState() => _SensorsScreenState();
}

class _SensorsScreenState extends State<SensorsScreen> {
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  StreamSubscription<MagnetometerEvent>? _magnetometerSubscription;

  AccelerometerEvent? _accelerometer;
  GyroscopeEvent? _gyroscope;
  MagnetometerEvent? _magnetometer;
  String _orientation = 'Aguardando leitura do acelerômetro...';
  String _sensorStatus = 'Sensores iniciados.';

  @override
  void initState() {
    super.initState();
    _listenSensors();
  }

  void _listenSensors() {
    _accelerometerSubscription = accelerometerEvents.listen(
          (event) {
        if (!mounted) return;

        setState(() {
          _accelerometer = event;
          _orientation = _detectOrientation(event);
        });
      },
      onError: (Object error) => _setSensorError('Acelerômetro indisponível: $error'),
      cancelOnError: false,
    );

    _gyroscopeSubscription = gyroscopeEvents.listen(
          (event) {
        if (!mounted) return;
        setState(() => _gyroscope = event);
      },
      onError: (Object error) => _setSensorError('Giroscópio indisponível: $error'),
      cancelOnError: false,
    );

    _magnetometerSubscription = magnetometerEvents.listen(
          (event) {
        if (!mounted) return;
        setState(() => _magnetometer = event);
      },
      onError: (Object error) => _setSensorError('Magnetômetro indisponível: $error'),
      cancelOnError: false,
    );
  }

  void _setSensorError(String message) {
    if (!mounted) return;
    setState(() => _sensorStatus = message);
  }

  String _detectOrientation(AccelerometerEvent event) {
    final x = event.x;
    final y = event.y;
    final z = event.z;

    if (z.abs() > 8.0) return 'Aparelho provavelmente sobre a mesa';
    if (y.abs() > x.abs()) return y > 0 ? 'Retrato: parte superior para cima' : 'Retrato invertido';
    return x > 0 ? 'Paisagem: lado esquerdo para cima' : 'Paisagem: lado direito para cima';
  }

  double? _approximateHeadingDegrees() {
    final event = _magnetometer;
    if (event == null) return null;
    final heading = math.atan2(event.y, event.x) * 180 / math.pi;
    return (heading + 360) % 360;
  }

  String _formatVector(num? x, num? y, num? z) {
    String f(num? value) => value == null ? '--' : value.toStringAsFixed(2);
    return 'X: ${f(x)} | Y: ${f(y)} | Z: ${f(z)}';
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    _gyroscopeSubscription?.cancel();
    _magnetometerSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final heading = _approximateHeadingDegrees();

    return Scaffold(
      appBar: AppBar(title: const Text('Sensores e orientação')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _InfoBox(
            title: 'Objetivo didático',
            text: 'Nesta tela o app lê sensores físicos do dispositivo e transforma números em uma interpretação simples de orientação.',
          ),
          const SizedBox(height: 12),
          _StatusTile(
            icon: Icons.screen_rotation,
            title: 'Orientação estimada',
            subtitle: _orientation,
          ),
          _StatusTile(
            icon: Icons.explore,
            title: 'Bússola aproximada',
            subtitle: heading == null
                ? 'Aguardando magnetômetro...'
                : '${heading.toStringAsFixed(0)}° em relação ao campo magnético local',
          ),
          _SensorCard(
            title: 'Acelerômetro',
            description: 'Mede aceleração incluindo a gravidade. Útil para detectar inclinação.',
            value: _formatVector(_accelerometer?.x, _accelerometer?.y, _accelerometer?.z),
          ),
          _SensorCard(
            title: 'Giroscópio',
            description: 'Mede rotação do aparelho. Útil em jogos, realidade aumentada e estabilidade.',
            value: _formatVector(_gyroscope?.x, _gyroscope?.y, _gyroscope?.z),
          ),
          _SensorCard(
            title: 'Magnetômetro',
            description: 'Mede campo magnético. Serve como base para bússola aproximada.',
            value: _formatVector(_magnetometer?.x, _magnetometer?.y, _magnetometer?.z),
          ),
          _InfoBox(title: 'Status', text: _sensorStatus),
        ],
      ),
    );
  }
}

// O LocationMapScreen se mantém intacto do seu código original
class LocationMapScreen extends StatefulWidget {
  const LocationMapScreen({super.key});

  @override
  State<LocationMapScreen> createState() => _LocationMapScreenState();
}

class _LocationMapScreenState extends State<LocationMapScreen> {
  Position? _position;
  String? _message;
  bool _loading = false;

  static const LatLng _fallbackCenter = LatLng(-23.55052, -46.63331);

  Future<void> _getCurrentLocation() async {
    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      final servicesEnabled = await Geolocator.isLocationServiceEnabled();
      if (!servicesEnabled) throw 'O serviço de localização está desligado.';

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) throw 'Permissão negada.';
      if (permission == LocationPermission.deniedForever) throw 'Permissão negada permanentemente.';

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 15)),
      );

      if (!mounted) return;
      setState(() {
        _position = position;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _message = 'Erro ao obter localização: $error';
        _loading = false;
      });
    }
  }

  LatLng get _mapCenter {
    final position = _position;
    if (position == null) return _fallbackCenter;
    return LatLng(position.latitude, position.longitude);
  }

  @override
  Widget build(BuildContext context) {
    final center = _mapCenter;

    return Scaffold(
      appBar: AppBar(title: const Text('Localização e mapa')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: _loading ? null : _getCurrentLocation,
            icon: _loading
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.my_location),
            label: const Text('Obter localização atual'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            _ErrorBox(message: _message!),
          ],
          const SizedBox(height: 12),
          _StatusTile(
            icon: Icons.place,
            title: _position == null ? 'Mapa demonstrativo' : 'Localização atual',
            subtitle: _position == null
                ? 'Toque no botão acima para usar o GPS.'
                : 'Lat: ${_position!.latitude.toStringAsFixed(6)} | Lon: ${_position!.longitude.toStringAsFixed(6)}',
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 360,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: FlutterMap(
                key: ValueKey('${center.latitude},${center.longitude}'),
                options: MapOptions(
                  initialCenter: center,
                  initialZoom: _position == null ? 12 : 16,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'br.edu.devicelab',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: center,
                        width: 70,
                        height: 70,
                        child: const Icon(Icons.location_pin, color: Colors.red, size: 42),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PhoneSmsScreen extends StatefulWidget {
  const PhoneSmsScreen({super.key});

  @override
  State<PhoneSmsScreen> createState() => _PhoneSmsScreenState();
}

class _PhoneSmsScreenState extends State<PhoneSmsScreen> {
  final _phoneController = TextEditingController(text: '11999999999');
  final _messageController = TextEditingController(text: 'Olá! Esta mensagem foi preparada no app.');
  String? _feedback;
  bool _loadingLocation = false;

  Future<void> _openPhoneDialer() async {
    final phone = _sanitizePhone(_phoneController.text);
    if (phone.isEmpty) {
      _setFeedback('Informe um número de telefone antes de abrir o discador.');
      return;
    }
    await _launchExternal(Uri(scheme: 'tel', path: phone), 'Não foi possível abrir o discador.');
  }

  Future<void> _openSmsApp() async {
    final phone = _sanitizePhone(_phoneController.text);
    if (phone.isEmpty) {
      _setFeedback('Informe um número de telefone antes de abrir o SMS.');
      return;
    }

    final message = _messageController.text.trim();
    final uri = Uri(
      scheme: 'sms',
      path: phone,
      queryParameters: message.isEmpty ? null : {'body': message},
    );

    await _launchExternal(uri, 'Não foi possível abrir o aplicativo de mensagens.');
  }


  // DESAFIO 3:
  Future<void> _pedirAjudaComLocalizacao() async {
    final phone = _sanitizePhone(_phoneController.text);
    if (phone.isEmpty) {
      _setFeedback('Informe para qual número deseja mandar o pedido de ajuda.');
      return;
    }

    setState(() => _loadingLocation = true);

    try {
      final servicesEnabled = await Geolocator.isLocationServiceEnabled();
      if (!servicesEnabled) throw 'GPS está desligado.';

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw 'Permissão de localização negada.';
      }

      // Obtendo latitude e longitude atuais
      final pos = await Geolocator.getCurrentPosition();

      // Montando a mensagem com o link do mapa
      final linkMapa = 'https://maps.google.com/?q=${pos.latitude},${pos.longitude}';
      final mensagemSocorro = 'Preciso de ajuda! Minha localização atual é: $linkMapa';

      final uri = Uri(
        scheme: 'sms',
        path: phone,
        queryParameters: {'body': mensagemSocorro},
      );

      // Abrindo o app de SMS (ação explícita do usuário confirmada aqui)
      await _launchExternal(uri, 'Não foi possível abrir o SMS.');
      _setFeedback('App de mensagens aberto com o link de GPS!');
    } catch (e) {
      _setFeedback('Falha ao pedir ajuda: $e');
    } finally {
      setState(() => _loadingLocation = false);
    }
  }

  String _sanitizePhone(String value) {
    final buffer = StringBuffer();
    for (final codeUnit in value.codeUnits) {
      final char = String.fromCharCode(codeUnit);
      if (RegExp(r'[0-9+]').hasMatch(char)) buffer.write(char);
    }
    return buffer.toString();
  }

  Future<void> _launchExternal(Uri uri, String failureMessage) async {
    setState(() => _feedback = null);

    try {
      final supported = await canLaunchUrl(uri);
      if (!supported) {
        _setFeedback('$failureMessage Recurso não suportado: $uri');
        return;
      }
      final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) _setFeedback(failureMessage);
    } catch (error) {
      _setFeedback('$failureMessage Detalhe: $error');
    }
  }

  void _setFeedback(String message) {
    if (!mounted) return;
    setState(() => _feedback = message);
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Telefone e SMS')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Telefone de Destino',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.phone),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Mensagem Padrão SMS',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.message),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _openPhoneDialer,
                icon: const Icon(Icons.call),
                label: const Text('Abrir discador'),
              ),
              OutlinedButton.icon(
                onPressed: _openSmsApp,
                icon: const Icon(Icons.sms),
                label: const Text('Abrir SMS Padrão'),
              ),
            ],
          ),
          const Divider(height: 32),


          // DESAFIO 3: BOTÃO NA INTERFACE
          const Text('Emergência', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.red, padding: const EdgeInsets.all(16)),
              onPressed: _loadingLocation ? null : _pedirAjudaComLocalizacao,
              icon: _loadingLocation
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.emergency),
              label: const Text('Pedir ajuda com localização (SMS)', style: TextStyle(fontSize: 16)),
            ),
          ),

          if (_feedback != null) ...[
            const SizedBox(height: 12),
            _ErrorBox(message: _feedback!),
          ],
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: colors.onPrimaryContainer)),
            const SizedBox(height: 6),
            Text(text, style: TextStyle(color: colors.onPrimaryContainer)),
          ],
        ),
      ),
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: colors.errorContainer, borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(child: Text(message, style: TextStyle(color: colors.onErrorContainer))),
          ],
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({required this.title, required this.description, required this.value});
  final String title;
  final String description;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(description),
            const SizedBox(height: 8),
            SelectableText(value, style: const TextStyle(fontFamily: 'monospace')),
          ],
        ),
      ),
    );
  }
}