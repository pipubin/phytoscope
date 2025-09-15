import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/image_processing_service.dart';
import '../models/diagnosis_result.dart';
import '../core/inference/yolo_interpreter.dart';
import 'result_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> {
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  bool _isProcessing = false;
  final ImageProcessingService _imageProcessingService = ImageProcessingService();
  final YoloInterpreter _yoloInterpreter = YoloInterpreter.instance;
  bool _isYoloInitialized = false;
  bool _isFirstScan = true;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _loadModels();
  }

  Future<void> _loadModels() async {
    // Load both models
    await _imageProcessingService.loadModel();
    await _initializeYolo();
  }

  Future<void> _initializeYolo() async {
    try {
      print('🚀 [CAMERA_SCREEN] Initializing YOLO interpreter...');
      _isYoloInitialized = await _yoloInterpreter.initialize();
      if (_isYoloInitialized) {
        print('✅ [CAMERA_SCREEN] YOLO interpreter initialized successfully');
      } else {
        print('⚠️ [CAMERA_SCREEN] YOLO interpreter initialization failed');
      }
    } catch (e) {
      print('❌ [CAMERA_SCREEN] YOLO initialization error: $e');
      _isYoloInitialized = false;
    }
  }

  Future<void> _initializeCamera() async {
    // Request camera permission
    final status = await Permission.camera.request();
    if (status != PermissionStatus.granted) {
      _showPermissionDeniedDialog();
      return;
    }

    // Get available cameras
    _cameras = await availableCameras();
    if (_cameras == null || _cameras!.isEmpty) {
      _showNoCameraDialog();
      return;
    }

    // Initialize camera controller
    _cameraController = CameraController(
      _cameras![0],
      ResolutionPreset.high,
      enableAudio: false,
    );

    try {
      await _cameraController!.initialize();
      setState(() {
        _isCameraInitialized = true;
      });
    } catch (e) {
      print('Error initializing camera: $e');
      _showCameraErrorDialog();
    }
  }

  Future<void> _captureImage() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized) {
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      // Capture image
      final XFile imageFile = await _cameraController!.takePicture();
      print('📸 [CAMERA_SCREEN] Image captured: ${imageFile.path}');
      
      // Run smoke test on first scan
      if (_isFirstScan && _isYoloInitialized) {
        print('🔥 [CAMERA_SCREEN] === RUNNING SMOKE TEST ===');
        await _runSmokeTest(File(imageFile.path));
        _isFirstScan = false;
        print('🔥 [CAMERA_SCREEN] === SMOKE TEST COMPLETED ===');
      }
      
      // Process image with regular service
      final DiagnosisResult? result = await _imageProcessingService.processImage(
        File(imageFile.path),
      );

      if (result != null) {
        // Navigate to result screen
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ResultScreen(
                imagePath: imageFile.path,
                result: result,
              ),
            ),
          );
        }
      } else {
        _showErrorDialog('Failed to process image. Please try again.');
      }
    } catch (e) {
      print('Error capturing image: $e');
      _showErrorDialog('Error capturing image: $e');
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  /// Run smoke test with YOLO interpreter
  Future<void> _runSmokeTest(File imageFile) async {
    try {
      print('🧪 [SMOKE_TEST] Starting YOLO smoke test...');
      
      // Run YOLO inference
      final results = await _yoloInterpreter.run(imageFile);
      
      // Log smoke test results
      print('🧪 [SMOKE_TEST] === SMOKE TEST RESULTS ===');
      print('🧪 [SMOKE_TEST] Total detections: ${results.length}');
      
      // Log TOP-3 results
      final top3 = results.take(3).toList();
      for (int i = 0; i < top3.length; i++) {
        final result = top3[i];
        print('🧪 [SMOKE_TEST] ${i + 1}. ${result['label']}: ${(result['confidence'] * 100).toStringAsFixed(1)}%');
      }
      
      // Count detection boxes if YOLO format
      final detectionCount = results.where((r) => r['type'] == 'detection').length;
      print('🧪 [SMOKE_TEST] Detection boxes: $detectionCount');
      
      // Log performance stats
      final perfStats = _yoloInterpreter.getPerformanceStats();
      print('🧪 [SMOKE_TEST] Performance: ${perfStats['averageTime'].toStringAsFixed(2)}ms avg, ${perfStats['fps'].toStringAsFixed(1)} FPS');
      
      print('🧪 [SMOKE_TEST] === END SMOKE TEST RESULTS ===');
      
    } catch (e) {
      print('❌ [SMOKE_TEST] Smoke test failed: $e');
    }
  }

  /// Test model with dummy data
  Future<void> _testModel() async {
    if (!_isYoloInitialized) {
      _showErrorDialog('YOLO interpreter not initialized');
      return;
    }

    setState(() {
      _isProcessing = true;
    });

    try {
      print('🧪 [TEST_MODEL] Starting model test...');
      final result = await _yoloInterpreter.runDummy();
      print('🧪 [TEST_MODEL] Test result: $result');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result),
            duration: const Duration(seconds: 5),
            backgroundColor: result.startsWith('OK') ? Colors.green : Colors.red,
          ),
        );
      }
    } catch (e) {
      print('❌ [TEST_MODEL] Test failed: $e');
      if (mounted) {
        _showErrorDialog('Test failed: $e');
      }
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  void _showPermissionDeniedDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera Permission Required'),
        content: const Text(
          'This app needs camera permission to take photos for plant disease detection.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('Settings'),
          ),
        ],
      ),
    );
  }

  void _showNoCameraDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('No Camera Found'),
        content: const Text('No camera was found on this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showCameraErrorDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Camera Error'),
        content: const Text('Failed to initialize camera. Please try again.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _initializeCamera();
            },
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _imageProcessingService.dispose();
    _yoloInterpreter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Photoscop'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        centerTitle: true,
      ),
      body: _isCameraInitialized
          ? Stack(
              children: [
                // Camera preview
                Positioned.fill(
                  child: CameraPreview(_cameraController!),
                ),
                
                // Capture button
                Positioned(
                  bottom: 50,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: FloatingActionButton(
                      onPressed: _isProcessing ? null : _captureImage,
                      backgroundColor: _isProcessing 
                          ? Colors.grey 
                          : Theme.of(context).colorScheme.primary,
                      child: _isProcessing
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : const Icon(Icons.camera_alt, color: Colors.white),
                    ),
                  ),
                ),
                
                // Test Model button
                Positioned(
                  bottom: 120,
                  right: 20,
                  child: FloatingActionButton.small(
                    onPressed: _isProcessing ? null : _testModel,
                    backgroundColor: _isYoloInitialized 
                        ? Colors.orange 
                        : Colors.grey,
                    child: const Icon(Icons.science, color: Colors.white),
                  ),
                ),
                
                // Instructions
                Positioned(
                  top: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'Point the camera at a plant leaf to detect diseases',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            )
          : const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Initializing camera...'),
                ],
              ),
            ),
    );
  }
}
