import 'dart:convert';

import 'package:http/http.dart' as http;

/// Uploads photos to Cloudinary (unsigned preset) and returns the image URL.
/// Fill in your own values from the Cloudinary dashboard.
class ImageService {
  static const _cloudName = 'cqi2wq1p';
  static const _preset = 'refind_unsigned';

  static Future<String> upload(String path) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('https://api.cloudinary.com/v1_1/$_cloudName/image/upload'),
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
