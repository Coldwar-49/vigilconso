import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/scan_lookup_service.dart';
import '../widgets/scan_result_view.dart';

class BarcodeScannerPage extends ConsumerStatefulWidget {
  const BarcodeScannerPage({super.key});

  @override
  // ignore: library_private_types_in_public_api
  ConsumerState<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends ConsumerState<BarcodeScannerPage>
    with WidgetsBindingObserver {
  String _statusMessage = 'Scannez un code-barres pour vérifier les rappels';
  ScanLookupResult? _result;
  bool _isLoading = false;
  late MobileScannerController _controller;
  String? _lastScannedBarcode;
  // Vrai uniquement pendant que l'écran de scan est ouvert : la caméra ne doit
  // jamais redémarrer (reprise de l'app) hors de ce cas (TECH-10).
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      autoStart: false,
      detectionSpeed: DetectionSpeed.normal,
      formats: [
        BarcodeFormat.ean8,
        BarcodeFormat.ean13,
        BarcodeFormat.qrCode,
      ],
      facing: CameraFacing.back,
    );
    _requestCameraPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_scanning) _controller.start();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      _controller.stop();
    }
  }

  Future<void> _requestCameraPermission() async {
    // Vérifier la permission de la caméra au démarrage
    var status = await Permission.camera.status;
    if (status.isDenied) {
      // Demander la permission
      await Permission.camera.request();
    }
  }

  Future<void> _scanBarcode() async {
    // Vérifier à nouveau la permission de la caméra
    var status = await Permission.camera.status;
    if (!status.isGranted) {
      // Demander la permission si elle n'est pas accordée
      status = await Permission.camera.request();
      if (!status.isGranted) {
        setState(() {
          _result = null;
          _statusMessage =
              'Permission de la caméra refusée. Veuillez activer la caméra dans les paramètres de l\'application.';
        });
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _result = null;
      _statusMessage = 'Scan en cours...';
    });

    try {
      // Démarrer le scanner et ouvrir un nouvel écran de scan
      _scanning = true;
      await _controller.start();

      if (!mounted) return;
      final result = await Navigator.push<String?>(
        context,
        MaterialPageRoute(
          builder: (context) => Scaffold(
            appBar: AppBar(
              title: const Text('Scanner le code-barres'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context, null),
              ),
            ),
            body: MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                final barcodes = capture.barcodes;
                if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
                  Navigator.pop(context, barcodes.first.rawValue);
                }
              },
            ),
          ),
        ),
      );

      // Arrêter le scanner quand on quitte l'écran de scan
      _scanning = false;
      await _controller.stop();

      if (!mounted) return;

      // Gérer le cas où l'utilisateur annule le scan
      if (result == null) {
        setState(() {
          _result = null;
          _statusMessage = 'Scan annulé';
          _isLoading = false;
        });
        return;
      }

      _lastScannedBarcode = result;

      // Vérifier le rappel via l'API
      await _checkProductRecall(result);
    } catch (e) {
      _scanning = false;
      if (!mounted) return;
      setState(() {
        _result = null;
        _statusMessage = 'Erreur lors du scan. Réessayez.';
        _isLoading = false;
      });
    }
  }

  Future<void> _checkProductRecall(String barcode) async {
    final r = await ref.read(scanLookupServiceProvider).lookup(barcode);
    if (!mounted) return;
    setState(() {
      _result = r;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vérification des rappels'),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const SizedBox(height: 20),
                Icon(
                  _result?.outcome == ScanOutcome.recalled
                      ? Icons.warning_amber_rounded
                      : Icons.qr_code_scanner,
                  size: 80,
                  color: _result?.outcome == ScanOutcome.recalled
                      ? Colors.red
                      : Theme.of(context).primaryColor,
                ),
                const SizedBox(height: 30),
                if (_isLoading)
                  const Column(
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 20),
                      Text('Consultation de la base de rappels...'),
                    ],
                  ),
                if (!_isLoading && _result != null)
                  ScanResultView(result: _result!),
                if (!_isLoading && _result == null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey),
                    ),
                    child: Text(
                      _statusMessage,
                      style: const TextStyle(fontSize: 16, height: 1.5),
                    ),
                  ),
                const SizedBox(height: 40),
                ElevatedButton.icon(
                  icon: const Icon(Icons.qr_code_scanner),
                  label: const Text('Scanner un produit'),
                  onPressed: _isLoading ? null : _scanBarcode,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 30, vertical: 15),
                    minimumSize: const Size(250, 50),
                  ),
                ),
                if (_lastScannedBarcode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16.0),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.refresh),
                      label: const Text('Vérifier à nouveau'),
                      onPressed: _isLoading
                          ? null
                          : () async {
                              setState(() {
                                _isLoading = true;
                                _result = null;
                                _statusMessage = 'Vérification en cours...';
                              });
                              await _checkProductRecall(_lastScannedBarcode!);
                            },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
