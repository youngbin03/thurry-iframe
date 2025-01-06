import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

void main() async {
  // Firebase 초기화
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // 앱 실행
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: Text('Firebase Test')),
        body: Center(
          child: ElevatedButton(
            onPressed: () async {
              // Firebase Realtime Database에 데이터 쓰기
              await setTestData();
              print("Data written to Firebase Database");
            },
            child: Text('Write Data to Firebase'),
          ),
        ),
      ),
    );
  }
}

// 데이터 쓰기 함수
Future<void> setTestData() async {
  FirebaseDatabase database = FirebaseDatabase.instance;
  await database.ref("test").set({
    "testId": 123,
  });
}
