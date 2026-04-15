// lib/core/utils/url_utils.dart
import 'package:fidelidapp/core/logging/app_logger.dart';

class UrlUtils {
  /// Converts a Google Drive sharing link into a direct download link.
  /// 
  /// Format from: https://drive.google.com/file/d/FILE_ID/view?usp=sharing
  /// Format from: https://drive.google.com/open?id=FILE_ID
  /// Format to:   https://drive.google.com/uc?export=download&id=FILE_ID
  static String convertToDirectDownloadLink(String url) {
    if (!url.contains('drive.google.com')) return url;

    try {
      String? fileId;
      
      if (url.contains('/file/d/')) {
        // Pattern: /file/d/ID/...
        final start = url.indexOf('/file/d/') + 8;
        final end = url.indexOf('/', start);
        fileId = end == -1 ? url.substring(start) : url.substring(start, end);
        // Handle query params if no slash at the end
        if (fileId.contains('?')) {
          fileId = fileId.substring(0, fileId.indexOf('?'));
        }
      } else if (url.contains('id=')) {
        // Pattern: ?id=ID
        final start = url.indexOf('id=') + 3;
        final end = url.indexOf('&', start);
        fileId = end == -1 ? url.substring(start) : url.substring(start, end);
      }

      if (fileId != null && fileId.isNotEmpty) {
        return 'https://drive.google.com/uc?export=download&id=$fileId';
      }
    } catch (e) {
      AppLogger.e('UrlUtils', 'Error parsing Drive URL: $url', e);
    }

    return url;
  }
}
