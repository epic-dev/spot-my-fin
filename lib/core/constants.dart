/// App-wide constants. Import this file instead of scattering magic values.
library;

/// Minimum YOLO confidence score to accept a detection.
const double kConfidenceThreshold = 0.15;

/// JPEG quality used when encoding the cropped image.
const int kJpegQuality = 95;

/// How long the "Found X!" status is shown before navigating.
const Duration kStatusDisplayDuration = Duration(milliseconds: 300);

/// Hive box names.
const String kPendingUploadsBox = 'pending_uploads';
const String kAppSettingsBox = 'app_settings';

/// Hive keys inside [kAppSettingsBox].
const String kSettingsProtocol = 'protocol';
const String kSettingsHost = 'host';
const String kSettingsPort = 'port';
