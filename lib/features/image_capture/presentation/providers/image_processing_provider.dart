import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants.dart';
import '../../domain/services/auto_crop_service.dart';

final imageProcessingProvider =
    NotifierProvider<ImageProcessingNotifier, ProcessingState>(
  ImageProcessingNotifier.new,
);

class ProcessingState {
  final bool isProcessing;
  final String statusMessage;
  final double progress;
  final AutoCropResult? result;

  /// Non-null when [processImage] fails. Cleared by [reset].
  final String? errorMessage;

  const ProcessingState({
    this.isProcessing = false,
    this.statusMessage = '',
    this.progress = 0.0,
    this.result,
    this.errorMessage,
  });

  ProcessingState copyWith({
    bool? isProcessing,
    String? statusMessage,
    double? progress,
    AutoCropResult? result,
    String? errorMessage,
    bool clearResult = false,
    bool clearError = false,
  }) {
    return ProcessingState(
      isProcessing: isProcessing ?? this.isProcessing,
      statusMessage: statusMessage ?? this.statusMessage,
      progress: progress ?? this.progress,
      result: clearResult ? null : result ?? this.result,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

class ImageProcessingNotifier extends Notifier<ProcessingState> {
  @override
  ProcessingState build() => const ProcessingState();

  Future<void> processImage(String imagePath) async {
    state = const ProcessingState(
      isProcessing: true,
      statusMessage: 'Preparing image...',
      progress: 0.1,
    );

    try {
      final result = await ref.read(autoCropServiceProvider).detectAndCrop(
        imagePath,
        onProgress: (message, progress) {
          state = state.copyWith(statusMessage: message, progress: progress);
        },
      );

      if (result != null) {
        state = state.copyWith(
          statusMessage: result.targetFound
              ? 'Found ${result.crops.length} object(s)!'
              : 'No target found.',
          progress: 1.0,
        );

        await Future.delayed(kStatusDisplayDuration);
        state = state.copyWith(isProcessing: false, result: result);
      } else {
        state = const ProcessingState(
          errorMessage: 'Could not process image. Please try again.',
        );
      }
    } catch (e) {
      state = ProcessingState(errorMessage: e.toString());
    }
  }

  void reset() => state = const ProcessingState();
}
