import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../config/app_theme.dart';
import '../config/validators.dart';

/// Camera barcode & QR scanner for Device Inspection, Intermediate QC, and Final QC.
/// Validates scanned codes against the same rules as the web identifier fields
/// and includes a manual entry fallback for emulators or damaged labels.
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({
    super.key,
    this.title = 'Scan Device Barcode',
    this.fieldLabel = 'Serial / Unit Number',
  });

  final String title;
  final String fieldLabel;

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final _manualController = TextEditingController();
  bool _torchOn = false;
  bool _handled = false;
  String? _validationError;

  @override
  void dispose() {
    _controller.dispose();
    _manualController.dispose();
    super.dispose();
  }

  void _acceptCode(String rawValue) {
    if (_handled) return;
    final trimmed = rawValue.trim();
    final err = FormValidators.deviceIdentifier(
      trimmed,
      label: widget.fieldLabel,
    );
    if (err != null) {
      setState(() => _validationError = err);
      return;
    }
    _handled = true;
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: AppTheme.navyPrimary,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: 'Toggle Flashlight',
            onPressed: () {
              _controller.toggleTorch();
              setState(() => _torchOn = !_torchOn);
            },
            icon: Icon(_torchOn ? Icons.flash_on : Icons.flash_off),
          ),
          IconButton(
            tooltip: 'Switch Camera',
            onPressed: () => _controller.switchCamera(),
            icon: const Icon(Icons.cameraswitch_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controller,
                  errorBuilder: (context, error, _) {
                    final message = switch (error.errorCode) {
                      MobileScannerErrorCode.permissionDenied =>
                        'Camera permission denied. Enable camera access in settings or enter ${widget.fieldLabel} manually below.',
                      MobileScannerErrorCode.unsupported =>
                        'Camera scanning is not supported on this device. Enter ${widget.fieldLabel} manually below.',
                      _ =>
                        'Unable to start camera (${error.errorCode.name}). Enter ${widget.fieldLabel} manually below.',
                    };
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.videocam_off_outlined,
                              color: Colors.white70,
                              size: 44,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              message,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  onDetect: (capture) {
                    for (final barcode in capture.barcodes) {
                      final val = barcode.rawValue;
                      if (val != null && val.trim().isNotEmpty) {
                        _acceptCode(val);
                        break;
                      }
                    }
                  },
                ),
                Center(
                  child: Container(
                    width: 260,
                    height: 160,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: AppTheme.tealAccent,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 18,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _validationError ??
                          'Align barcode or QR code inside the frame to populate ${widget.fieldLabel}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _validationError != null
                            ? const Color(0xFFFCA5A5)
                            : Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: AppTheme.cardBg,
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _manualController,
                      decoration: InputDecoration(
                        labelText: 'Or enter ${widget.fieldLabel} manually',
                        hintText: 'e.g. QF400X-2612-0084',
                        isDense: true,
                      ),
                      onSubmitted: _acceptCode,
                    ),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: () => _acceptCode(_manualController.text),
                    child: const Text('Apply'),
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
