library;

import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';

class ConnectorConfig {
  final String region;
  final String environment;
  final String client;

  ConnectorConfig(this.region, this.environment, this.client);
}

class DefaultConnector {
  static final ConnectorConfig connectorConfig = ConnectorConfig(
    'us-central1',
    'default',
    'thurry-client',
  );

  final DatabaseReference dataReference;

  DefaultConnector._({required this.dataReference});

  static DefaultConnector? _instance;

  static DefaultConnector get instance {
    _instance ??= DefaultConnector._(
        dataReference: FirebaseDatabase.instance.ref().child(connectorConfig
            .client)); // 예시로 client 이름을 사용하여 DatabaseReference를 설정
    return _instance!;
  }
}
