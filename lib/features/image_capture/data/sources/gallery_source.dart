import 'package:image_picker/image_picker.dart';
import '../../domain/entities/captured_image.dart';

class GallerySource {
  final ImagePicker _picker = ImagePicker();

  Future<CapturedImage?> pickImage() async {
    final XFile? image = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 100, // We will compress during crop
    );

    if (image != null) {
      return CapturedImage(
        path: image.path, 
        source: ImageSourceType.gallery,
      );
    }
    return null;
  }
}
