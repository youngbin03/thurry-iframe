import 'package:Thurry/features/auth/views/register_view.dart';
import 'package:Thurry/features/owner/views/store_edit_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class Useridentity extends StatefulWidget {
  const Useridentity({super.key});

  @override
  State<Useridentity> createState() => _UseridentityState();
}

class _UseridentityState extends State<Useridentity> {
  int? selectedOption;

  Future<void> _updateUserRole(String role) async {
    // Firebase에서 현재 사용자 정보를 가져옵니다.
    User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/${user.uid}");

      // 현재 사용자 정보를 업데이트합니다.
      await userRef.update({
        "role": role,
      });
      print("Firebase에 role: $role 업데이트 완료");
    } else {
      print("로그인된 사용자가 없습니다.");
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    final double screenHeight = size.height;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // 프로필 생성 텍스트
            Padding(
              padding: EdgeInsets.only(top: screenHeight * 0.02),
              child: Text(
                '프로필 생성',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: screenWidth * 0.056,
                  fontFamily: 'Pretendard',
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            // 구분선
            Padding(
              padding: EdgeInsets.only(top: screenHeight * 0.02),
              child: Container(
                width: screenWidth,
                height: 2,
                color: const Color(0xFFCECECE),
              ),
            ),

            // 질문 텍스트
            Padding(
              padding: EdgeInsets.only(
                left: screenWidth * 0.05,
                top: screenHeight * 0.05,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '어떤 목적으로 떠리를 가입하시나요?',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: screenWidth * 0.051,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),

            // 선택 옵션들
            Expanded(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: screenWidth * 0.05),
                child: Column(
                  children: [
                    // 첫 번째 선택 옵션
                    Padding(
                      padding: EdgeInsets.only(top: screenHeight * 0.02),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedOption = 0;
                          });
                        },
                        child: Container(
                          width: screenWidth * 0.9,
                          height: screenHeight * 0.075,
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.04,
                            vertical: screenHeight * 0.012,
                          ),
                          decoration: ShapeDecoration(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(
                                width: 2,
                                color: selectedOption == 0
                                    ? const Color(0xFFFF5F33)
                                    : const Color(0xFFE5E5E5),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: screenWidth * 0.08,
                                height: screenWidth * 0.08,
                                child: Image.asset(
                                  selectedOption == 0
                                      ? 'asset/images/UserProfile-2.png'
                                      : 'asset/images/UserProfile.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(width: screenWidth * 0.03),
                              Expanded(
                                child: Text(
                                  '고객: 저렴하게 구매하고 싶어요',
                                  style: TextStyle(
                                    color: selectedOption == 0
                                        ? const Color(0xFFFF5F33)
                                        : const Color(0xFF8D8D8D),
                                    fontSize: screenWidth * 0.042,
                                    fontFamily: 'Pretendard',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    // 두 번째 선택 옵션
                    Padding(
                      padding: EdgeInsets.only(top: screenHeight * 0.02),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedOption = 1;
                          });
                        },
                        child: Container(
                          width: screenWidth * 0.9,
                          height: screenHeight * 0.075,
                          padding: EdgeInsets.symmetric(
                            horizontal: screenWidth * 0.04,
                            vertical: screenHeight * 0.012,
                          ),
                          decoration: ShapeDecoration(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: BorderSide(
                                width: 2,
                                color: selectedOption == 1
                                    ? const Color(0xFFFF5F33)
                                    : const Color(0xFFE5E5E5),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: screenWidth * 0.08,
                                height: screenWidth * 0.08,
                                child: Image.asset(
                                  selectedOption == 1
                                      ? 'asset/images/Shop-2.png'
                                      : 'asset/images/Shop.png',
                                  fit: BoxFit.contain,
                                ),
                              ),
                              SizedBox(width: screenWidth * 0.03),
                              Expanded(
                                child: Text(
                                  '가게 사장님: 남은 음식을 판매하고싶어요',
                                  style: TextStyle(
                                    color: selectedOption == 1
                                        ? const Color(0xFFFF5F33)
                                        : const Color(0xFF8D8D8D),
                                    fontSize: screenWidth * 0.042,
                                    fontFamily: 'Pretendard',
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 하단 확인 버튼
            Padding(
              padding: EdgeInsets.only(
                left: screenWidth * 0.05,
                right: screenWidth * 0.05,
                bottom: screenHeight * 0.05,
              ),
              child: GestureDetector(
                onTap: () {
                  // 선택된 옵션이 있을 때만 동작
                  if (selectedOption != null) {
                    if (selectedOption == 0) {
                      // 고객 선택한 경우
                      _updateUserRole('customer');
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StoreEditView(),
                        ),
                      );
                    } else if (selectedOption == 1) {
                      // 가게 사장님 선택한 경우
                      _updateUserRole('manager');
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const StoreResisterPage(),
                        ),
                      );
                    }
                  }
                },
                child: Container(
                  width: screenWidth * 0.9,
                  height: screenHeight * 0.062,
                  decoration: ShapeDecoration(
                    // 선택된 옵션이 있을 때만 버튼 활성화
                    color: selectedOption != null
                        ? const Color(0xFFFF5F33)
                        : const Color(0xFFEFEFEF),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '확인',
                      style: TextStyle(
                        // 선택된 옵션이 있을 때만 텍스트 색상 변경
                        color: selectedOption != null
                            ? Colors.white
                            : const Color(0xFF8D8D8D),
                        fontSize: screenWidth * 0.047,
                        fontFamily: 'Pretendard',
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
