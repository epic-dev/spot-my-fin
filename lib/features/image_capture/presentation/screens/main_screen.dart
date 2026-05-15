import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../../core/settings/endpoint_provider.dart';
import '../../../../features/speech/speech_service.dart';
import '../providers/gallery_provider.dart';
import '../providers/image_processing_provider.dart';
import '../widgets/processing_overlay.dart';
import 'camera_detection_screen.dart';
import 'camera_screen.dart';
import 'preview_screen.dart';

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  late TextEditingController _hostController;
  late TextEditingController _portController;
  final SpeechService _speechService = SpeechService();
  bool _isRecording = false;
  String? _lastTranscription;

  @override
  void initState() {
    super.initState();
    final endpoint = ref.read(endpointProvider);
    _hostController = TextEditingController(text: endpoint.host);
    _portController =
        TextEditingController(text: endpoint.port.toString());
  }

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _speechService.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission is required.')),
        );
      }
      return;
    }

    if (_isRecording) {
      setState(() => _isRecording = false);
      try {
        final text = await _speechService.stopAndTranscribe();
        if (mounted) {
          setState(() => _lastTranscription = text.isEmpty ? '(nothing recognised)' : text);
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Transcription failed: $e')),
          );
        }
      }
    } else {
      await _speechService.startRecording();
      setState(() {
        _isRecording = true;
        _lastTranscription = null;
      });
    }
  }

  void _saveEndpoint() {
    final port = int.tryParse(_portController.text) ?? 80;
    ref.read(endpointProvider.notifier).save(
          protocol: ref.read(endpointProvider).protocol,
          host: _hostController.text.trim(),
          port: port,
        );
  }

  @override
  Widget build(BuildContext context) {
    final processing = ref.watch(imageProcessingProvider);
    final endpoint = ref.watch(endpointProvider);

    ref.listen<ProcessingState>(imageProcessingProvider, (prev, next) {
      if (next.errorMessage != null) {
        ref.read(imageProcessingProvider.notifier).reset();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(next.errorMessage!)),
        );
        return;
      }
      if (next.result != null && !next.isProcessing) {
        ref.read(imageProcessingProvider.notifier).reset();
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) =>
                PreviewScreen(result: next.result!),
          ),
        );
      }
    });

    return Scaffold(
      appBar: AppBar(title: const Text('Fin - Image Capture')),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => FocusScope.of(context).unfocus(),
        child: Stack(
        children: [
          Column(
            children: [
              const Spacer(),
              // ── Action buttons ──────────────────────────────────────────
              ElevatedButton.icon(
                onPressed: processing.isProcessing
                    ? null
                    : () async {
                        final status = await Permission.camera.request();
                        if (status.isGranted && context.mounted) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const CameraScreen()),
                          );
                        } else if (status.isPermanentlyDenied &&
                            context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Camera permission denied. Opening settings...')),
                          );
                          openAppSettings();
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Camera permission is required.')),
                          );
                        }
                      },
                icon: const Icon(Icons.camera_alt),
                label: const Text('Capture Photo'),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: processing.isProcessing
                    ? null
                    : () async {
                        final status = await Permission.camera.request();
                        if (status.isGranted && context.mounted) {
                          Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => CameraDetectionScreen(),
                          ));
                        } else if (status.isPermanentlyDenied &&
                            context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Camera permission denied. Opening settings...')),
                          );
                          openAppSettings();
                        } else if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content:
                                    Text('Camera permission is required.')),
                          );
                        }
                      },
                icon: const Icon(Icons.videocam),
                label: const Text('Live Detection'),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: processing.isProcessing ? null : _toggleRecording,
                style: _isRecording
                    ? ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      )
                    : null,
                icon: Icon(_isRecording ? Icons.stop : Icons.mic),
                label: Text(_isRecording ? 'Stop Recording' : 'Record Speech'),
              ),
              if (_lastTranscription != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    _lastTranscription!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: processing.isProcessing
                    ? null
                    : () async {
                        final image =
                            await ref.read(gallerySourceProvider).pickImage();
                        if (image == null) return;
                        ref
                            .read(imageProcessingProvider.notifier)
                            .processImage(image.path);
                      },
                icon: const Icon(Icons.photo_library),
                label: const Text('Select from Gallery'),
              ),
              const Spacer(),

              // ── Server endpoint configuration ────────────────────────────
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Server Endpoint',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            // Protocol dropdown
                            DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: endpoint.protocol,
                                items: const [
                                  DropdownMenuItem(
                                      value: 'https',
                                      child: Text('https')),
                                  DropdownMenuItem(
                                      value: 'http', child: Text('http')),
                                ],
                                onChanged: (value) {
                                  if (value == null) return;
                                  ref
                                      .read(endpointProvider.notifier)
                                      .save(
                                        protocol: value,
                                        host: _hostController.text.trim(),
                                        port: int.tryParse(
                                                _portController.text) ??
                                            80,
                                      );
                                },
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Host input
                            Expanded(
                              child: TextField(
                                controller: _hostController,
                                decoration: const InputDecoration(
                                  hintText: 'hostname or IP',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                ),
                                keyboardType: TextInputType.url,
                                textInputAction: TextInputAction.next,
                                onEditingComplete: _saveEndpoint,
                                onSubmitted: (_) => _saveEndpoint(),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Port input
                            SizedBox(
                              width: 72,
                              child: TextField(
                                controller: _portController,
                                decoration: const InputDecoration(
                                  hintText: 'port',
                                  isDense: true,
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 10),
                                ),
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly
                                ],
                                textInputAction: TextInputAction.done,
                                onEditingComplete: _saveEndpoint,
                                onSubmitted: (_) => _saveEndpoint(),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SafeArea(top: false, child: SizedBox(height: 8)),
            ],
          ),

          // Processing overlay
          if (processing.isProcessing)
            ProcessingOverlay(
              statusMessage: processing.statusMessage,
              progress: processing.progress,
            ),
        ],
        ),
      ),
    );
  }
}
