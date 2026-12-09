import 'dart:convert';

import 'package:http/http.dart' as http;

/// Uploads photos and voice messages to Cloudinary (unsigned preset)
class ImageService {
  static const _cloudName = 'cqi2wq1p';
  static const _preset = 'refind_unsigned';

  static Future<String> upload(String path) => _send(path, 'image');

  /// Cloudinary stores audio under the "video" resource type.
  static Future<String> uploadAudio(String path) => _send(path, 'video');

  static Future<String> _send(String path, String type) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/$type/upload'),
    )
      ..fields['upload_preset'] = _preset
      ..files.add(await http.MultipartFile.fromPath('file', path));
    final response = await http.Response.fromStream(
        await request.send().timeout(const Duration(seconds: 60)));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw Exception(body['error']?['message'] ?? 'Upload failed');
    }
    return body['secure_url'] as String;
  }
}
