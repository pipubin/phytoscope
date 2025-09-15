import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;

class YoloInterpreter {
  static final YoloInterpreter instance = YoloInterpreter._internal();
  
  YoloInterpreter._internal();
  
  Interpreter? _interpreter;
  List<String> _labels = [];
  bool _isModelLoaded = false;
  String? _modelPath;
  String? _labelsPath;
  
  // Model input/output details
  late List<int> _inputShape;
  late List<int> _outputShape;
  TensorType? _inputType;
  TensorType? _outputType;
  
  // Performance tracking
  int _inferenceCount = 0;
  double _totalInferenceTime = 0.0;

  /// Initialize the YOLO interpreter with model and labels
  Future<bool> initialize({
    String modelPath = 'assets/models/yolov11_plant.tflite',
    String labelsPath = 'assets/models/labels.txt',
  }) async {
    try {
      print('🔧 [YOLO_INTERPRETER] Initializing YOLO interpreter...');
      print('📁 [YOLO_INTERPRETER] Model path: $modelPath');
      print('📁 [YOLO_INTERPRETER] Labels path: $labelsPath');
      
      _modelPath = modelPath;
      _labelsPath = labelsPath;
      
      // Load labels
      await _loadLabels();
      
      // Load model
      await _loadModel();
      
      // Allocate tensors and get shapes
      _interpreter!.allocateTensors();
      _inputShape = _interpreter!.getInputTensor(0).shape;
      _outputShape = _interpreter!.getOutputTensor(0).shape;
      
      // Log model details
      _logModelDetails();
      
      _isModelLoaded = true;
      print('✅ [YOLO_INTERPRETER] YOLO interpreter initialized successfully');
      return true;
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Failed to initialize: $e');
      return false;
    }
  }

  /// Load labels from assets
  Future<void> _loadLabels() async {
    try {
      print('📖 [YOLO_INTERPRETER] Loading labels from $_labelsPath...');
      final String labelsContent = await rootBundle.loadString(_labelsPath!);
      _labels = labelsContent.split('\n').where((label) => label.trim().isNotEmpty).toList();
      print('📖 [YOLO_INTERPRETER] Loaded ${_labels.length} labels');
      
      // Log first few labels for verification
      if (_labels.isNotEmpty) {
        print('📖 [YOLO_INTERPRETER] Sample labels: ${_labels.take(3).join(', ')}${_labels.length > 3 ? '...' : ''}');
      }
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Failed to load labels: $e');
      _labels = [];
    }
  }

  /// Load TensorFlow Lite model
  Future<void> _loadModel() async {
    try {
      print('🤖 [YOLO_INTERPRETER] Loading model from $_modelPath...');
      
      // Create interpreter options
      final options = InterpreterOptions();
      
      // Load model
      _interpreter = await Interpreter.fromAsset(_modelPath!, options: options);
      
      print('🤖 [YOLO_INTERPRETER] Model loaded successfully');
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Failed to load model: $e');
      rethrow;
    }
  }

  /// Log detailed model information
  void _logModelDetails() {
    if (_interpreter == null) {
      print('⚠️ [YOLO_INTERPRETER] Cannot log model details - interpreter not loaded');
      return;
    }

    print('🔍 [YOLO_INTERPRETER] === MODEL DETAILS ===');
    
    // Input details
    final inputTensors = _interpreter!.getInputTensors();
    if (inputTensors.isNotEmpty) {
      final inputTensor = inputTensors.first;
      _inputType = inputTensor.type;
      
      print('📥 [YOLO_INTERPRETER] Input tensor:');
      final s = _inputShape;
      final shapeStr = s.length >= 4 ? '${s[0]}x${s[1]}x${s[2]}x${s[3]}' : s.toString();
      print('   Shape: $shapeStr (H×W×C: ${_inputShape.length >= 3 ? '${_inputShape[1]}×${_inputShape[2]}×${_inputShape[3]}' : 'N/A'})');
      print('   Type: $_inputType');
      print('   Size: ${inputTensor.numBytes} bytes');
    }

    // Output details
    final outputTensors = _interpreter!.getOutputTensors();
    if (outputTensors.isNotEmpty) {
      final outputTensor = outputTensors.first;
      _outputType = outputTensor.type;
      
      print('📤 [YOLO_INTERPRETER] Output tensor:');
      print('   Shape: $_outputShape');
      print('   Type: $_outputType');
      print('   Size: ${outputTensor.numBytes} bytes');
      
      // Special handling for YOLO outputs
      if (_outputShape.length >= 2) {
        if (_outputShape[1] == 8400) {
          print('   🎯 [YOLO_INTERPRETER] YOLO format detected: [batch, 8400, classes+box]');
        } else if (_outputShape[1] == _labels.length) {
          print('   🎯 [YOLO_INTERPRETER] Classification format detected: [batch, classes]');
        }
      }
    }

    print('🔍 [YOLO_INTERPRETER] === END MODEL DETAILS ===');
  }

  /// Run inference on an image file
  Future<List<Map<String, dynamic>>> run(File imageFile) async {
    if (!_isModelLoaded || _interpreter == null) {
      throw Exception('YOLO interpreter not initialized');
    }

    try {
      print('🚀 [YOLO_INTERPRETER] Starting inference...');
      print('📸 [YOLO_INTERPRETER] Image file: ${imageFile.path}');
      
      // Measure inference time
      final stopwatch = Stopwatch()..start();
      
      // Load and preprocess image
      final inputData = await _preprocessImage(imageFile);
      
      // Run inference
      final outputData = await _runInference(inputData);
      
      stopwatch.stop();
      final inferenceTime = stopwatch.elapsedMicroseconds / 1000.0; // Convert to milliseconds
      
      // Update performance metrics
      _inferenceCount++;
      _totalInferenceTime += inferenceTime;
      
      print('⏱️ [YOLO_INTERPRETER] Inference completed in ${inferenceTime.toStringAsFixed(2)}ms');
      print('📊 [YOLO_INTERPRETER] Average inference time: ${(_totalInferenceTime / _inferenceCount).toStringAsFixed(2)}ms');
      print('📊 [YOLO_INTERPRETER] FPS: ${(1000.0 / inferenceTime).toStringAsFixed(1)}');
      
      // Process results
      final results = _processOutput(outputData);
      
      // Log top results
      _logTopResults(results);
      
      return results;
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Inference failed: $e');
      rethrow;
    }
  }

  /// Preprocess image for YOLO input
  Future<Float32List> _preprocessImage(File imageFile) async {
    try {
      print('🖼️ [YOLO_INTERPRETER] Preprocessing image...');
      
      // Read image
      final imageBytes = await imageFile.readAsBytes();
      final image = img.decodeImage(imageBytes);
      
      if (image == null) {
        throw Exception('Failed to decode image');
      }
      
      print('🖼️ [YOLO_INTERPRETER] Original image size: ${image.width}×${image.height}');
      
      // Get target size from model input shape
      if (_inputShape.length < 4) {
        throw Exception('Invalid input shape: $_inputShape');
      }
      
      final targetHeight = _inputShape[1];
      final targetWidth = _inputShape[2];
      final channels = _inputShape[3];
      
      print('🖼️ [YOLO_INTERPRETER] Target size: ${targetWidth}×${targetHeight}×${channels}');
      
      // Use the new fast image processing method
      final inputData = _toInputTensor(image, size: targetWidth);
      
      print('🖼️ [YOLO_INTERPRETER] Preprocessed input shape: [1, $targetHeight, $targetWidth, $channels]');
      print('🖼️ [YOLO_INTERPRETER] Input data range: [${inputData.reduce((a, b) => a < b ? a : b).toStringAsFixed(3)}, ${inputData.reduce((a, b) => a > b ? a : b).toStringAsFixed(3)}]');
      
      return inputData;
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Image preprocessing failed: $e');
      rethrow;
    }
  }

  /// Fast image to tensor conversion
  Float32List _toInputTensor(img.Image src, {int size = 640}) {
    final resized = img.copyResize(src, width: size, height: size, interpolation: img.Interpolation.average);
    // RGB bytes in row-major order
    final rgb = resized.getBytes(order: img.ChannelOrder.rgb); // Uint8List length = size*size*3
    final floats = Float32List(rgb.length);
    for (int i = 0; i < rgb.length; i++) {
      floats[i] = rgb[i] / 255.0;
    }
    return floats;
  }

  /// Run TensorFlow Lite inference
  Future<List<dynamic>> _runInference(Float32List inputData) async {
    try {
      print('🧠 [YOLO_INTERPRETER] Running TensorFlow Lite inference...');
      
      // Prepare input
      final input = [inputData];
      
      // Prepare output
      final outputShape = _outputShape;
      final outputSize = outputShape.reduce((a, b) => a * b);
      final output = <dynamic>[];
      
      if (outputShape.length == 2) {
        output.add(Float32List(outputSize));
      } else if (outputShape.length == 3) {
        output.add(List.generate(outputShape[0], (i) => 
          List.generate(outputShape[1], (j) => Float32List(outputShape[2]))));
      } else {
        output.add(Float32List(outputSize));
      }
      
      // Run inference
      _interpreter!.run(input, output);
      
      print('🧠 [YOLO_INTERPRETER] Inference completed');
      print('📤 [YOLO_INTERPRETER] Output shape: $outputShape');
      
      return output;
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] TensorFlow Lite inference failed: $e');
      rethrow;
    }
  }

  /// Process YOLO output to extract detections
  List<Map<String, dynamic>> _processOutput(List<dynamic> output) {
    try {
      print('🔍 [YOLO_INTERPRETER] Processing output...');
      
      final results = <Map<String, dynamic>>[];
      
      if (_outputShape.isEmpty) {
        print('⚠️ [YOLO_INTERPRETER] No output shape available');
        return results;
      }
      
      // Handle different output formats
      if (_outputShape.length == 2 && _outputShape[1] == _labels.length) {
        // Classification format: [batch, classes]
        results.addAll(_processClassificationOutput(output[0] as Float32List));
      } else if (_outputShape.length == 3 && _outputShape[1] == 8400) {
        // YOLO format: [batch, 8400, classes+box]
        results.addAll(_processYoloOutput(output[0] as List<List<Float32List>>));
      } else {
        print('⚠️ [YOLO_INTERPRETER] Unknown output format: $_outputShape');
        // Try to process as classification anyway
        if (output[0] is Float32List) {
          results.addAll(_processClassificationOutput(output[0] as Float32List));
        }
      }
      
      // Sort by confidence
      results.sort((a, b) => (b['confidence'] as double).compareTo(a['confidence'] as double));
      
      print('🔍 [YOLO_INTERPRETER] Found ${results.length} detections');
      
      return results;
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Output processing failed: $e');
      return [];
    }
  }

  /// Process classification output
  List<Map<String, dynamic>> _processClassificationOutput(Float32List output) {
    final results = <Map<String, dynamic>>[];
    
    for (int i = 0; i < output.length && i < _labels.length; i++) {
      final confidence = output[i];
      if (confidence > 0.01) { // Only include results with >1% confidence
        results.add({
          'label': _labels[i],
          'confidence': confidence,
          'type': 'classification',
        });
      }
    }
    
    return results;
  }

  /// Process YOLO detection output
  List<Map<String, dynamic>> _processYoloOutput(List<List<Float32List>> output) {
    final results = <Map<String, dynamic>>[];
    
    // YOLO output format: [batch, 8400, classes+box]
    // Each detection has: [x, y, w, h, confidence, class1_prob, class2_prob, ...]
    final numClasses = _labels.length;
    final boxSize = 4; // x, y, w, h
    final confidenceIndex = boxSize;
    final classStartIndex = boxSize + 1;
    
    for (int i = 0; i < output[0].length; i++) {
      final detection = output[0][i];
      
      // Get confidence
      final confidence = detection[confidenceIndex];
      if (confidence < 0.5) continue; // Skip low confidence detections
      
      // Find best class
      double maxClassProb = 0.0;
      int bestClassIndex = 0;
      
      for (int j = 0; j < numClasses; j++) {
        final classProb = detection[classStartIndex + j];
        if (classProb > maxClassProb) {
          maxClassProb = classProb;
          bestClassIndex = j;
        }
      }
      
      final finalConfidence = confidence * maxClassProb;
      if (finalConfidence > 0.3) { // Only include high confidence detections
        results.add({
          'label': _labels[bestClassIndex],
          'confidence': finalConfidence,
          'bbox': {
            'x': detection[0],
            'y': detection[1],
            'w': detection[2],
            'h': detection[3],
          },
          'type': 'detection',
        });
      }
    }
    
    return results;
  }

  /// Log top detection results
  void _logTopResults(List<Map<String, dynamic>> results) {
    print('🏆 [YOLO_INTERPRETER] === TOP RESULTS ===');
    
    final topResults = results.take(3).toList();
    for (int i = 0; i < topResults.length; i++) {
      final result = topResults[i];
      print('   ${i + 1}. ${result['label']}: ${(result['confidence'] * 100).toStringAsFixed(1)}%');
    }
    
    if (results.isNotEmpty) {
      final detectionCount = results.where((r) => r['type'] == 'detection').length;
      print('   📦 Total detections: $detectionCount');
    }
    
    print('🏆 [YOLO_INTERPRETER] === END TOP RESULTS ===');
  }

  /// Get performance statistics
  Map<String, dynamic> getPerformanceStats() {
    return {
      'inferenceCount': _inferenceCount,
      'totalTime': _totalInferenceTime,
      'averageTime': _inferenceCount > 0 ? _totalInferenceTime / _inferenceCount : 0.0,
      'fps': _inferenceCount > 0 ? 1000.0 / (_totalInferenceTime / _inferenceCount) : 0.0,
    };
  }

  /// Check if model is loaded
  bool get isModelLoaded => _isModelLoaded;

  /// Get loaded labels
  List<String> get labels => List.unmodifiable(_labels);

  /// Get model input shape
  List<int> get inputShape => List.unmodifiable(_inputShape);

  /// Get model output shape
  List<int> get outputShape => List.unmodifiable(_outputShape);

  /// Run dummy test with synthetic data
  Future<String> runDummy() async {
    if (!_isModelLoaded || _interpreter == null) {
      throw Exception('YOLO interpreter not initialized');
    }

    try {
      print('🧪 [YOLO_INTERPRETER] Running dummy test...');
      
      // Create dummy image 640x640 grey
      final test = img.Image(width: 640, height: 640);
      img.fill(test, color: img.ColorRgb8(128, 128, 128));
      final inputFloats = _toInputTensor(test, size: 640);
      
      // Build input tensor [1, H, W, 3]
      final input = inputFloats.reshape([1, 640, 640, 3]);
      
      // Prepare output buffer according to real shape:
      final outShape = _outputShape;
      Object output;
      if (outShape.length == 2) {
        output = List.filled(outShape[1], 0.0);                 // [1, C]
      } else if (outShape.length == 3) {
        output = List.generate(outShape[1], (_) => List.filled(outShape[2], 0.0)); // [1,N,K]
      } else if (outShape.length == 4) {
        output = List.generate(outShape[1], (_) => List.generate(outShape[2], (_) => List.filled(outShape[3], 0.0))); // [1,H,W,C]
      } else {
        output = List.filled(outShape.reduce((a,b)=>a*b), 0.0); // fallback 1D
      }

      final sw = Stopwatch()..start();
      _interpreter!.run(input, output);
      sw.stop();

      return 'OK: ran dummy input. in=$_inputShape out=$_outputShape time=${sw.elapsedMilliseconds}ms';
      
    } catch (e) {
      print('❌ [YOLO_INTERPRETER] Dummy test failed: $e');
      return 'ERROR: $e';
    }
  }

  /// Dispose resources
  void dispose() {
    print('🧹 [YOLO_INTERPRETER] Disposing YOLO interpreter...');
    _interpreter?.close();
    _interpreter = null;
    _isModelLoaded = false;
    _labels.clear();
    print('🧹 [YOLO_INTERPRETER] YOLO interpreter disposed');
  }
}


