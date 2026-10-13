import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

class ChatFileService {

  static final FirebaseStorage _storage = FirebaseStorage.instance;

  /// ================= IMAGE PICKER =================
  static Future<File?> pickImage() async {

    final picker = ImagePicker();

    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );

    if (pickedFile == null) return null;

    return File(pickedFile.path);
  }

  /// ================= FILE PICKER =================
  static Future<File?> pickFile() async {

    final result = await FilePicker.platform.pickFiles();

    if (result == null) return null;

    return File(result.files.single.path!);
  }

  /// ================= UPLOAD FILE =================
  static Future<String> uploadFile({
    required File file,
    required String projectId,
  }) async {

    final fileName = DateTime.now().millisecondsSinceEpoch.toString();

    final ref = _storage
        .ref()
        .child("chat_files")
        .child(projectId)
        .child(fileName);

    final uploadTask = await ref.putFile(file);

    final downloadUrl = await uploadTask.ref.getDownloadURL();

    return downloadUrl;
  }

}