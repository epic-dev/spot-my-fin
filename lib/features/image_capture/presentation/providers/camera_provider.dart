import 'package:camera/camera.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'camera_provider.g.dart';

@riverpod
class CameraNotifier extends _$CameraNotifier {
  @override
  Future<CameraController> build() async {
    final cameras = await availableCameras();
    if (cameras.isEmpty) {
      throw Exception('No cameras available');
    }

    final controller = CameraController(
      cameras.first,
      ResolutionPreset.high,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );

    await controller.initialize();

    // We bind the lifecycle of the controller to the provider
    ref.onDispose(() {
      controller.dispose();
    });

    return controller;
  }

  /// Returns null only when the controller is not yet ready.
  /// All other failures (hardware errors, storage errors) are propagated
  /// so [ImageProcessingNotifier] can surface them to the user.
  Future<XFile?> takePicture() async {
    if (!state.hasValue) return null;
    final controller = state.value!;
    if (controller.value.isTakingPicture) return null;
    return await controller.takePicture();
  }
}
