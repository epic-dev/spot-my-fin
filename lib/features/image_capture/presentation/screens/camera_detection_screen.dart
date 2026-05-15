import 'package:flutter/material.dart';
import 'package:spot_my_fin/features/image_capture/domain/services/model_manager.dart';
import 'package:spot_my_fin/models/models.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';
import 'package:ultralytics_yolo/widgets/yolo_controller.dart';

class CameraDetectionScreen extends StatefulWidget {
  const CameraDetectionScreen({super.key});

  @override
  State<CameraDetectionScreen> createState() => _CameraDetectionScreenState();
}

class _CameraDetectionScreenState extends State<CameraDetectionScreen> {
  late YOLOViewController _controller;
  final ModelManager _modelManager = ModelManager();
  List<YOLOResult> _currentResults = [];
  String? _modelPath;
  String _statusMessage = 'Loading model...';
  String _processingTime = '';

  @override
  void initState() {
    super.initState();
    _controller = YOLOViewController();
    _controller.setConfidenceThreshold(0.1);
    _initModel();
  }

  Future<void> _initModel() async {
    final path = await _modelManager.getModelPath(ModelType.detect11);
    if (!mounted) return;
    if (path == null) {
      setState(() => _statusMessage = 'Failed to load model');
    } else {
      setState(() => _modelPath = path);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          if (_modelPath == null)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(_statusMessage),
                ],
              ),
            )
          else
            YOLOView(
              modelPath: _modelPath!,
              task: YOLOTask.detect,
              controller: _controller,
              onResult: (results) {
                setState(() => _currentResults = results);
              },
              onPerformanceMetrics: (metrics) {
                setState(() {
                  _statusMessage = 'FPS: ${metrics.fps.toStringAsFixed(1)}';
                  _processingTime =
                      'Processing time: ${metrics.processingTimeMs.toStringAsFixed(1)}ms';
                });
              },
            ),

          // Detection count overlay
          if (_modelPath != null)
            Positioned(
              top: 50,
              left: 20,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Objects: ${_currentResults.length}',
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),
          if (_modelPath != null && _processingTime.isNotEmpty)
            Positioned(
              top: 100,
              left: 20,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _processingTime,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),
          if (_modelPath != null)
            Positioned(
              top: 150,
              left: 20,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  _statusMessage,
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                ),
              ),
            ),

          // Close button
          Positioned(
            top: 44,
            right: 16,
            child: SafeArea(
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
