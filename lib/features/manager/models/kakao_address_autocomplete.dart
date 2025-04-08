// lib/widgets/kakao_address_autocomplete.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

/// 카카오 주소 검색 API를 호출하여 결과(주소 목록)를 반환하는 함수
Future<List<dynamic>> fetchKakaoAddressSuggestions(String query, String kakaoApiKey) async {
  final Uri url = Uri.parse(
    'https://dapi.kakao.com/v2/local/search/address.json?query=${Uri.encodeComponent(query)}',
  );
  
  final response = await http.get(url, headers: {
    'Authorization': 'KakaoAK $kakaoApiKey',
  });
  
  if (response.statusCode == 200) {
    final Map<String, dynamic> data = json.decode(response.body);
    return data['documents'];
  } else {
    throw Exception('주소 검색 실패: ${response.statusCode}');
  }
}

/// 사용자가 주소를 입력하면 자동완성 결과를 표시하고,
/// 결과를 선택하면 onAddressSelected 콜백을 호출하는 위젯입니다.
class KakaoAddressAutoComplete extends StatefulWidget {
  final String kakaoApiKey;
  final void Function(Map<String, dynamic> selectedAddress) onAddressSelected;

  const KakaoAddressAutoComplete({
    Key? key,
    required this.kakaoApiKey,
    required this.onAddressSelected,
  }) : super(key: key);

  @override
  _KakaoAddressAutoCompleteState createState() => _KakaoAddressAutoCompleteState();
}

class _KakaoAddressAutoCompleteState extends State<KakaoAddressAutoComplete> {
  final TextEditingController _controller = TextEditingController();
  List<dynamic> _suggestions = [];
  bool _isLoading = false;

  void _onTextChanged(String query) async {
    if (query.isEmpty) {
      setState(() {
        _suggestions = [];
      });
      return;
    }
    setState(() {
      _isLoading = true;
    });
    try {
      final suggestions = await fetchKakaoAddressSuggestions(query, widget.kakaoApiKey);
      setState(() {
        _suggestions = suggestions;
      });
    } catch (e) {
      debugPrint("주소 검색 오류: $e");
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onSuggestionTap(Map<String, dynamic> suggestion) {
    widget.onAddressSelected(suggestion);
    _controller.text = suggestion['address_name'] ?? '';
    setState(() {
      _suggestions = [];
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 주소 입력 TextField
        TextField(
          controller: _controller,
          onChanged: _onTextChanged,
          decoration: InputDecoration(
            hintText: '주소를 입력해주세요',
            suffixIcon: _isLoading
                ? Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : const Icon(Icons.search),
            border: const OutlineInputBorder(),
          ),
        ),
        // 자동완성 결과 ListView
        if (_suggestions.isNotEmpty)
          Container(
            constraints: const BoxConstraints(maxHeight: 200),
            margin: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _suggestions.length,
              itemBuilder: (context, index) {
                final suggestion = _suggestions[index];
                return ListTile(
                  title: Text(suggestion['address_name'] ?? ''),
                  subtitle: suggestion['road_address'] != null
                      ? Text(suggestion['road_address']['address_name'] ?? '')
                      : null,
                  onTap: () => _onSuggestionTap(suggestion),
                );
              },
            ),
          ),
      ],
    );
  }
}
