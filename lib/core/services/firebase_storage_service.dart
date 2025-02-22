import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadImage(File file, String path) async {
    try {
      // 파일 존재 여부 확인
      if (!await file.exists()) {
        throw Exception('파일이 존재하지 않습니다');
      }

      // 파일 크기 확인
      final fileSize = await file.length();
      if (fileSize == 0) {
        throw Exception('파일이 비어있습니다');
      }

      //print('파일 업로드 시작: $path');
      final ref = _storage.ref().child(path);

      final metadata = SettableMetadata(
        contentType: 'image/jpeg', // 이미지 타입 명시
      );

      final uploadTask = ref.putFile(file, metadata);

      // 업로드 진행상황 모니터링
      uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
        print(
            '업로드 진행률: ${(snapshot.bytesTransferred / snapshot.totalBytes) * 100}%');
      });

      final snapshot = await uploadTask.whenComplete(() => print('업로드 완료'));
      final downloadUrl = await snapshot.ref.getDownloadURL();
      //print('다운로드 URL: $downloadUrl');

      return downloadUrl;
    } catch (e) {
      //print('이미지 업로드 실패: $e');
      throw Exception('이미지 업로드에 실패했습니다: $e');
    }
  }

  Future<List<String>> uploadMultipleImages(
      List<File> files, String basePath) async {
    try {
      List<String> urls = [];
      for (var file in files) {
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final path = '$basePath/$timestamp.jpg'; // 확장자 추가
        final url = await uploadImage(file, path);
        urls.add(url);
      }
      return urls;
    } catch (e) {
      print('다중 이미지 업로드 실패: $e');
      throw Exception('이미지 업로드에 실패했습니다: $e');
    }
  }
}
