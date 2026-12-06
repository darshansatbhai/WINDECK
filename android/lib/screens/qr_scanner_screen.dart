import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/windeck_theme.dart';
import '../theme/theme_controller.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({Key? key}) : super(key: key);

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen> {
  MobileScannerController cameraController = MobileScannerController();
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    // Repaint this route when the theme flips.
    context.watch<ThemeController>();
    return Scaffold(
      backgroundColor: Wd.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text('Scan QR to Pair', style: TextStyle(color: Wd.fg)),
        iconTheme: IconThemeData(color: Wd.fg),
        actions: [
          IconButton(
            color: Wd.fg,
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: cameraController,
              builder: (context, state, child) {
                switch (state.torchState) {
                  case TorchState.off:
                    return Icon(Icons.flash_off, color: Wd.grey);
                  case TorchState.on:
                    return Icon(Icons.flash_on, color: Wd.yellow);
                  default:
                    return Icon(Icons.flash_off, color: Wd.grey);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.toggleTorch(),
          ),
          IconButton(
            color: Wd.fg,
            icon: ValueListenableBuilder<MobileScannerState>(
              valueListenable: cameraController,
              builder: (context, state, child) {
                switch (state.cameraDirection) {
                  case CameraFacing.front:
                    return const Icon(Icons.camera_front);
                  case CameraFacing.back:
                    return const Icon(Icons.camera_rear);
                  default:
                    return const Icon(Icons.camera_rear);
                }
              },
            ),
            iconSize: 32.0,
            onPressed: () => cameraController.switchCamera(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: cameraController,
            onDetect: (capture) {
              if (_isProcessing) return;
              final List<Barcode> barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                if (barcode.rawValue != null) {
                  final String code = barcode.rawValue!;
                  try {
                    final data = jsonDecode(code);
                    if (data['ip'] != null && data['otp'] != null) {
                      setState(() => _isProcessing = true);
                      Navigator.pop(context, data);
                      return;
                    }
                  } catch (e) {
                    // Not a valid WinDeck JSON QR
                  }
                }
              }
            },
          ),
          // Add a scanner overlay UI here
          Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Wd.accent, width: 3),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: Wd.bg.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Point your camera at the PC screen',
                  style: TextStyle(color: Wd.fg, fontSize: 16),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
