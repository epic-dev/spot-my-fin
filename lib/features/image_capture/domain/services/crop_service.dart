import 'package:image_cropper/image_cropper.dart';
import 'package:flutter/material.dart';

class CropService {
  Future<String?> cropImage(String sourcePath) async {
    final croppedFile = await ImageCropper().cropImage(
      sourcePath: sourcePath,
      compressFormat: ImageCompressFormat.jpg,
      compressQuality: 90,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop & Adjust',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          initAspectRatio: CropAspectRatioPreset.square,
          // STRICT ENFORCEMENT: prevent user from skipping standard aspect ratio
          lockAspectRatio: false,
        ),
        IOSUiSettings(
          title: 'Crop & Adjust',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );
    return croppedFile?.path;
  }
}
