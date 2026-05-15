import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:camera/camera.dart';
import '../providers/camera_provider.dart';
import '../providers/image_processing_provider.dart';
import '../widgets/processing_overlay.dart';
import 'preview_screen.dart';

class CameraScreen extends ConsumerWidget {
  const CameraScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cameraState = ref.watch(cameraProvider);
    final processing = ref.watch(imageProcessingProvider);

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
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) =>
                PreviewScreen(result: next.result!),
          ),
        );
      }
    });

    return Scaffold(
      backgroundColor: Colors.black,
      body: cameraState.when(
        data: (controller) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final previewSize = controller.value.previewSize!;
              final isPortrait =
                  MediaQuery.of(context).orientation == Orientation.portrait;
              final previewW =
                  isPortrait ? previewSize.height : previewSize.width;
              final previewH =
                  isPortrait ? previewSize.width : previewSize.height;

              final scaleX = constraints.maxWidth / previewW;
              final scaleY = constraints.maxHeight / previewH;
              final scale = scaleX < scaleY ? scaleX : scaleY;

              return Stack(
                fit: StackFit.expand,
                children: [
                  Center(
                    child: SizedBox(
                      width: previewW * scale,
                      height: previewH * scale,
                      child: CameraPreview(controller),
                    ),
                  ),

                  // Shutter button
                  Positioned(
                    bottom: 40,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: FloatingActionButton.large(
                        onPressed: processing.isProcessing
                            ? null
                            : () async {
                                final image = await ref
                                    .read(cameraProvider.notifier)
                                    .takePicture();
                                if (image == null) return;
                                ref
                                    .read(imageProcessingProvider.notifier)
                                    .processImage(image.path);
                              },
                        shape: const CircleBorder(),
                        backgroundColor: processing.isProcessing
                            ? Colors.grey
                            : Colors.white,
                        child: processing.isProcessing
                            ? const SizedBox(
                                width: 36,
                                height: 36,
                                child: CircularProgressIndicator(
                                  strokeWidth: 3,
                                  color: Colors.black54,
                                ),
                              )
                            : const Icon(Icons.camera,
                                color: Colors.black, size: 40),
                      ),
                    ),
                  ),

                  // Close button
                  Positioned(
                    top: 50,
                    left: 20,
                    child: IconButton(
                      icon: const Icon(Icons.close,
                          color: Colors.white, size: 30),
                      onPressed: processing.isProcessing
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ),

                  // Processing overlay
                  if (processing.isProcessing)
                    ProcessingOverlay(
                      statusMessage: processing.statusMessage,
                      progress: processing.progress,
                    ),
                ],
              );
            },
          );
        },
        loading: () => const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
        error: (err, stack) => Center(
          child: Text(
            'Camera error: ${err.toString()}',
            style: const TextStyle(color: Colors.red),
          ),
        ),
      ),
    );
  }
}
