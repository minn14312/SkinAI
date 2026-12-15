import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

import '../../core/theme/app_theme.dart';
import '../../services/face_scan_service.dart';
import '../../services/scan_history_storage.dart';

class FaceScanScreen extends StatefulWidget {
  final bool isActive;

  const FaceScanScreen({super.key, required this.isActive});

  @override
  State<FaceScanScreen> createState() => _FaceScanScreenState();
}

class _FaceScanScreenState extends State<FaceScanScreen> {
  CameraController? _cameraController;

  final FaceScanService _faceScanService = FaceScanService();
  final ScanHistoryStorage _historyStorage = ScanHistoryStorage();

  bool _isInitializing = true;
  bool _isCapturing = false;

  String? _cameraError;
  String? _resultMessage;
  String? _savedImagePath;

  int? _faceCount;
  SkinTypePrediction? _prediction;

  @override
  void initState() {
    super.initState();

    if (widget.isActive) {
      _initializeCamera();
    }
  }

  @override
  void didUpdateWidget(covariant FaceScanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!oldWidget.isActive && widget.isActive) {
      _initializeCamera();
    } else if (oldWidget.isActive && !widget.isActive) {
      final controller = _cameraController;
      _cameraController = null;

      _isInitializing = true;
      _cameraError = null;

      if (controller != null) {
        unawaited(controller.dispose());
      }
    }
  }

  // Initialise the front camera.
  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception('No camera was found on this device.');
      }

      final selectedCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selectedCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await controller.initialize();

      if (!mounted) {
        await controller.dispose();
        return;
      }

      setState(() {
        _cameraController = controller;
        _isInitializing = false;
      });
    } on CameraException catch (error) {
      if (!mounted) return;

      setState(() {
        _cameraError = error.description ?? error.code;
        _isInitializing = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _cameraError = error.toString();
        _isInitializing = false;
      });
    }
  }

  // Capture an image, detect faces and save the image.
  Future<void> _captureAndAnalyze() async {
    final controller = _cameraController;

    if (controller == null || !controller.value.isInitialized) {
      setState(() {
        _resultMessage = 'Camera is not ready. Please restart the camera.';
      });
      return;
    }

    if (_isCapturing) return;

    setState(() {
      _isCapturing = true;
      _resultMessage = 'Capturing image...';
      _faceCount = null;
      _savedImagePath = null;
      _prediction = null;
    });

    try {
      debugPrint('SKINAI: Starting image capture');

      final XFile image = await controller.takePicture();

      debugPrint('SKINAI: Image captured: ${image.path}');

      if (!mounted) return;

      setState(() {
        _resultMessage = 'Image captured. Detecting face...';
      });

      final faces = await _faceScanService.detectFaces(image.path);

      debugPrint('SKINAI: Faces detected: ${faces.length}');

      final savedPath = await _faceScanService.saveScanImage(image.path);

      String? croppedPath;
      SkinTypePrediction? prediction;

      if (faces.isNotEmpty) {
        croppedPath = await _faceScanService.cropFaceImage(
          image.path,
          faces.first,
        );

        if (!mounted) return;

        setState(() {
          _resultMessage = 'Face detected. Analysing skin type...';
        });

        prediction = await _faceScanService.predictSkinType(croppedPath);

        // Save history after the model successfully returns a prediction.
        await _historyStorage.addScan(
          ScanRecord(
            imagePath: croppedPath,
            skinType: prediction.skinType,
            confidence: prediction.confidence,
            scannedAt: DateTime.now(),
          ),
        );
      }

      if (!mounted) return;

      setState(() {
        _faceCount = faces.length;
        _savedImagePath = croppedPath ?? savedPath;
        _prediction = prediction;

        _resultMessage = faces.isNotEmpty
            ? 'Face detected, analysed and saved to your scan history!'
            : 'No face detected. Please try again.';
      });
    } catch (error, stackTrace) {
      debugPrint('SKINAI ERROR: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      setState(() {
        _resultMessage = 'Scan failed: $error';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCapturing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    final controller = _cameraController;

    if (controller != null) {
      unawaited(controller.dispose());
    }

    unawaited(_faceScanService.dispose());

    super.dispose();
  }

  Widget _buildCameraPreview() {
    final controller = _cameraController;

    if (_isInitializing) {
      return const SizedBox(
        height: 430,
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryPurple),
        ),
      );
    }

    if (_cameraError != null) {
      return Container(
        height: 430,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 55,
                color: AppTheme.primaryPurple,
              ),
              const SizedBox(height: 16),
              const Text(
                'Camera unavailable',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Text(
                _cameraError!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isInitializing = true;
                    _cameraError = null;
                  });

                  _initializeCamera();
                },
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox(
        height: 430,
        child: Center(child: Text('Camera is not ready.')),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 430,
        width: double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CameraPreview(controller),

            // Face positioning guide.
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 240,
                  height: 310,
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.white, width: 3),
                    borderRadius: BorderRadius.circular(150),
                  ),
                ),
              ),
            ),

            Positioned(
              left: 12,
              right: 12,
              bottom: 18,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Position your face inside the guide',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    if (_resultMessage == null) {
      return const SizedBox.shrink();
    }

    final detected = (_faceCount ?? 0) > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                detected ? Icons.check_circle : Icons.info_outline,
                color: detected ? Colors.green : AppTheme.primaryPurple,
                size: 25,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  detected ? 'Face Detected' : 'Scan Result',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            _resultMessage!,
            style: const TextStyle(color: Colors.black54, height: 1.5),
          ),

          if (_prediction != null) ...[
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 12),

            const Text(
              'Your Skin Type',
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),

            const SizedBox(height: 6),

            Text(
              _prediction!.skinType,
              style: const TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.bold,
                color: AppTheme.primaryPurple,
              ),
            ),

            const SizedBox(height: 8),

            Text(
              'Model confidence: ${_prediction!.confidence.toStringAsFixed(2)}%',
              style: const TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],

          if (_savedImagePath != null) ...[
            const SizedBox(height: 16),

            const Text(
              'Captured Image',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.file(
                File(_savedImagePath!),
                height: 180,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lavenderBackground,
      appBar: AppBar(
        title: const Text(
          'Facial Skin Analysis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Analyse Your Face',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkText,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Position your face clearly in the camera guide before capturing your image.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),

            _buildCameraPreview(),

            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed:
                    _isInitializing || _cameraError != null || _isCapturing
                    ? null
                    : _captureAndAnalyze,
                icon: _isCapturing
                    ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.camera_alt),
                label: Text(
                  _isCapturing ? 'Analysing Face...' : 'Capture & Analyse',
                ),
              ),
            ),

            const SizedBox(height: 20),

            _buildResultCard(),

            const SizedBox(height: 18),

            const Text(
              'Note: Skin type predictions are AI-generated estimates for educational purposes and are not a medical diagnosis.',
              style: TextStyle(
                fontSize: 12,
                color: Colors.black54,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
