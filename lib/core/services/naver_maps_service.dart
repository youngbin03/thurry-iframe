import 'dart:convert';
import 'package:http/http.dart' as http;

/// 네이버 지도 API 서비스
class NaverMapsService {
  static const String _baseUrl = 'https://maps.apigw.ntruss.com';
  static const String _clientId = '5c2hkb6kjs';
  static const String _clientSecret =
      'oE4qC6DfLREvYVBVsXlPgbMZ7vi9RhKgC0JE74Mz';

  /// 주소를 좌표로 변환 (Geocoding)
  ///
  /// [address] 변환할 주소
  /// Returns: {lat: double, lng: double} 또는 null
  static Future<Map<String, double>?> geocode(String address) async {
    try {
      final url = Uri.parse('$_baseUrl/map-geocode/v2/geocode');
      final response = await http.get(
        url.replace(queryParameters: {'query': address}),
        headers: {
          'X-NCP-APIGW-API-KEY-ID': _clientId,
          'X-NCP-APIGW-API-KEY': _clientSecret,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['addresses'] != null && data['addresses'].isNotEmpty) {
          final address = data['addresses'][0];
          return {
            'lat': double.parse(address['y']),
            'lng': double.parse(address['x']),
          };
        }
      } else {
        print(
            '🔴 [NaverMapsService] Geocoding 실패: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('🔴 [NaverMapsService] Geocoding 에러: $e');
    }
    return null;
  }

  /// 좌표를 주소로 변환 (Reverse Geocoding)
  ///
  /// [lat] 위도
  /// [lng] 경도
  /// Returns: 주소 문자열 또는 null
  static Future<String?> reverseGeocode(double lat, double lng) async {
    try {
      final url = Uri.parse('$_baseUrl/map-reversegeocode/v2/gc');
      final response = await http.get(
        url.replace(queryParameters: {
          'coords': '$lng,$lat',
          'output': 'json',
          'orders': 'roadaddr',
        }),
        headers: {
          'X-NCP-APIGW-API-KEY-ID': _clientId,
          'X-NCP-APIGW-API-KEY': _clientSecret,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['results'] != null && data['results'].isNotEmpty) {
          final result = data['results'][0];
          final region = result['region'];
          final land = result['land'];

          // 도로명 주소 우선, 없으면 지번 주소
          if (land != null && land['name'] != null) {
            return '${region['area1']['name']} ${region['area2']['name']} ${region['area3']['name']} ${land['name']}';
          } else {
            return '${region['area1']['name']} ${region['area2']['name']} ${region['area3']['name']}';
          }
        }
      } else {
        print(
            '🔴 [NaverMapsService] Reverse Geocoding 실패: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('🔴 [NaverMapsService] Reverse Geocoding 에러: $e');
    }
    return null;
  }

  /// 경로 탐색 (Directions)
  ///
  /// [startLat] 출발지 위도
  /// [startLng] 출발지 경도
  /// [goalLat] 도착지 위도
  /// [goalLng] 도착지 경도
  /// [waypoints] 경유지 리스트 (선택사항)
  /// Returns: 경로 정보 또는 null
  static Future<Map<String, dynamic>?> getDirections(
    double startLat,
    double startLng,
    double goalLat,
    double goalLng, {
    List<Map<String, double>>? waypoints,
  }) async {
    try {
      final url = Uri.parse('$_baseUrl/map-direction/v1/driving');

      Map<String, String> queryParams = {
        'start': '$startLng,$startLat',
        'goal': '$goalLng,$goalLat',
        'option': 'trafast', // 실시간 빠른길
      };

      // 경유지가 있는 경우 추가
      if (waypoints != null && waypoints.isNotEmpty) {
        List<String> waypointStrings = waypoints
            .map((point) => '${point['lng']},${point['lat']}')
            .toList();
        queryParams['waypoints'] = waypointStrings.join('|');
      }

      final response = await http.get(
        url.replace(queryParameters: queryParams),
        headers: {
          'X-NCP-APIGW-API-KEY-ID': _clientId,
          'X-NCP-APIGW-API-KEY': _clientSecret,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['route'] != null && data['route']['trafast'] != null) {
          final route = data['route']['trafast'][0];
          return {
            'distance': route['summary']['distance'], // 미터 단위
            'duration': route['summary']['duration'], // 밀리초 단위
            'path': route['path'], // 경로 좌표 리스트
          };
        }
      } else {
        print(
            '🔴 [NaverMapsService] Directions 실패: ${response.statusCode} - ${response.body}');
      }
    } catch (e) {
      print('🔴 [NaverMapsService] Directions 에러: $e');
    }
    return null;
  }

  /// 거리를 사람이 읽기 쉬운 형태로 변환
  ///
  /// [distanceInMeters] 미터 단위 거리
  /// Returns: "1.2km" 또는 "500m" 형태의 문자열
  static String formatDistance(int distanceInMeters) {
    if (distanceInMeters >= 1000) {
      return '${(distanceInMeters / 1000).toStringAsFixed(1)}km';
    } else {
      return '${distanceInMeters}m';
    }
  }

  /// 시간을 사람이 읽기 쉬운 형태로 변환
  ///
  /// [durationInMilliseconds] 밀리초 단위 시간
  /// Returns: "1시간 30분" 또는 "25분" 형태의 문자열
  static String formatDuration(int durationInMilliseconds) {
    final minutes = (durationInMilliseconds / 60000).round();
    if (minutes >= 60) {
      final hours = minutes ~/ 60;
      final remainingMinutes = minutes % 60;
      if (remainingMinutes > 0) {
        return '${hours}시간 ${remainingMinutes}분';
      } else {
        return '${hours}시간';
      }
    } else {
      return '${minutes}분';
    }
  }
}
