import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;

class StorageService {
  // Cau hinh dich vu Cloudinary
  final String cloudName = "dnqyrrggm"; //ten cloudinary
  final String uploadPreset = "my_social_app"; // ten upload preset

  Future<String?> uploadImage(File imageFile) async {
    var url = Uri.parse('https://api.cloudinary.com/v1_1/$cloudName/image/upload');

    var request = http.MultipartRequest('POST', url);
    request.fields['upload_preset'] = uploadPreset;
    request.files.add(await http.MultipartFile.fromPath('file', imageFile.path));

    try {
      var response = await request.send();

      if (response.statusCode == 200) {
        var responseData = await response.stream.toBytes();
        var responseString = String.fromCharCodes(responseData);
        var jsonMap = jsonDecode(responseString);
        return jsonMap['secure_url']; // Trả về link ảnh
      } else {
        print("Lỗi upload Cloudinary: ${response.statusCode}");
        return null;
      }
    } catch (e) {
      print("Lỗi upload: $e");
      return null;
    }
  }
}