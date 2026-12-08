import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../design/design.dart';
import '../services/scan_lookup_service.dart';
import '../widgets/scan_result_view.dart';
import '../widgets/state_message.dart';

/// Affiché à la place de l'aperçu quand la caméra ne démarre pas.
class ScannerCameraError extends StatelessWidget {
  const ScannerCameraError({super.key});

  @override
  Widget build(BuildContext context) {
    return const StateMessage(
      icon: Icons.error_outline,
      isError: true,
      title: 'Caméra indisponible',
      message: 'Revenez en arrière, puis réessayez.',
    );
  }
}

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
  // Non nul : le message d'état est une erreur.
  String? _errorTitle;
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
          _errorTitle = 'Caméra non autorisée';
          _statusMessage =
              'Permission de la caméra refusée. Veuillez activer la caméra dans les paramètres de l\'application.';
        });
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _result = null;
      _errorTitle = null;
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
          builder: (context) {
            final cs = Theme.of(context).colorScheme;
            final tt = Theme.of(context).textTheme;
            final route = ModalRoute.of(context);
            return Scaffold(
              appBar: AppBar(
                title: const Text('Scanner le code-barres'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Retour',
                  onPressed: () => Navigator.pop(context, null),
                ),
              ),
              body: Stack(
                // L'aperçu occupe tout l'écran, même avant le démarrage.
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _controller,
                    errorBuilder: (context, error, child) {
                      debugPrint('Caméra : $error');
                      return const ScannerCameraError();
                    },
                    onDetect: (capture) {
                      // La caméra émet encore pendant la fermeture : un second
                      // pop retirerait la page de vérification.
                      if (route?.isCurrent != true) return;
                      final barcodes = capture.barcodes;
                      if (barcodes.isNotEmpty &&
                          barcodes.first.rawValue != null) {
                        Navigator.pop(context, barcodes.first.rawValue);
                      }
                    },
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    // Sans caméra, pas de consigne de visée sur l'erreur.
                    child: ValueListenableBuilder(
                      valueListenable: _controller,
                      builder: (context, state, legend) => state.error == null
                          ? legend!
                          : const SizedBox.shrink(),
                      child: Container(
                        color: cs.surface,
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: SafeArea(
                          top: false,
                          child: Text(
                            'Placez le code-barres devant la caméra',
                            style: tt.bodyLarge,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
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
      debugPrint('Scan : $e');
      _scanning = false;
      if (!mounted) return;
      setState(() {
        _result = null;
        _errorTitle = 'Scan impossible';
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
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rc = context.riskColors;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vérification des rappels'),
      ),
      body: SingleChildScrollView(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                const SizedBox(height: AppSpacing.xl),
                Icon(
                  _result?.outcome == ScanOutcome.recalled
                      ? Icons.warning_amber_rounded
                      : Icons.qr_code_scanner,
                  size: 80,
                  color: _result?.outcome == ScanOutcome.recalled
                      ? rc.grave
                      : cs.primary,
                ),
                const SizedBox(height: AppSpacing.xxl),
                if (_isLoading)
                  AppCard(
                    margin: EdgeInsets.zero,
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          'Consultation de la base de rappels...',
                          style: tt.bodyLarge,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                if (!_isLoading && _result != null)
                  ScanResultView(result: _result!),
                if (!_isLoading && _result == null && _errorTitle != null)
                  StateMessage(
                    scrollable: false,
                    isError: true,
                    icon: Icons.error_outline,
                    title: _errorTitle!,
                    message: _statusMessage,
                  ),
                if (!_isLoading && _result == null && _errorTitle == null)
                  SizedBox(
                    width: double.infinity,
                    child: AppCard(
                      margin: EdgeInsets.zero,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Text(_statusMessage, style: tt.bodyLarge),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xxxl),
                ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 250),
                  child: AppButton(
                    label: 'Scanner un produit',
                    icon: Icons.qr_code_scanner,
                    onPressed: _isLoading ? null : _scanBarcode,
                  ),
                ),
                if (_lastScannedBarcode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: AppButton(
                      label: 'Vérifier à nouveau',
                      icon: Icons.refresh,
                      variant: AppButtonVariant.secondary,
                      onPressed: _isLoading
                          ? null
                          : () async {
                              setState(() {
                                _isLoading = true;
                                _result = null;
                                _errorTitle = null;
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
