import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/sources/gallery_source.dart';

final gallerySourceProvider = Provider<GallerySource>((ref) => GallerySource());
