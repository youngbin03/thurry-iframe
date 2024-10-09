import 'package:flutter/material.dart';

class Useridentity extends StatelessWidget {
  const Useridentity({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 430,
          height: 932,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(color: Colors.white),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 136,
                child: Container(
                  width: 430,
                  decoration: const ShapeDecoration(
                    shape: RoundedRectangleBorder(
                      side: BorderSide(
                        width: 2,
                        strokeAlign: BorderSide.strokeAlignCenter,
                        color: Color(0xFFCECECE),
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(
                left: 160,
                top: 80,
                child: Text(
                  '프로필 생성',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 24,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.w700,
                    height: 0.06,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: SizedBox(
                  width: 430,
                  height: 60,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Container(
                          height: 60,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 42, vertical: 12),
                          clipBehavior: Clip.antiAlias,
                          decoration: const BoxDecoration(),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              const SizedBox(
                                width: 35,
                                height: 14,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 35,
                                      height: 14,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Text(
                                            '9:41',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontSize: 17,
                                              fontFamily: 'SF Pro',
                                              fontWeight: FontWeight.w600,
                                              height: 0.05,
                                              letterSpacing: -0.50,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 14,
                                height: 14,
                                padding: const EdgeInsets.all(1),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        width: 122,
                        height: 36,
                        padding: const EdgeInsets.only(
                          top: 12,
                          left: 98,
                          right: 12,
                          bottom: 12,
                        ),
                        clipBehavior: Clip.antiAlias,
                        decoration: ShapeDecoration(
                          color: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(32),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            SizedBox(
                              width: 12,
                              height: 12,
                              child: Stack(
                                children: [
                                  Positioned(
                                    left: 0,
                                    top: 0,
                                    child: Container(
                                      width: 12,
                                      height: 12,
                                      decoration: const ShapeDecoration(
                                        color: Color(0xFF0E101F),
                                        shape: OvalBorder(),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 1.09,
                                    top: 1.09,
                                    child: Container(
                                      width: 9.82,
                                      height: 9.82,
                                      decoration: const ShapeDecoration(
                                        color: Color(0xFF01031A),
                                        shape: OvalBorder(),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 3.27,
                                    top: 2.18,
                                    child: Container(
                                      width: 5.45,
                                      height: 2.18,
                                      decoration: ShapeDecoration(
                                        color: Colors.white
                                            .withOpacity(0.10000000149011612),
                                        shape: const OvalBorder(),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    left: 3.27,
                                    top: 6.55,
                                    child: Container(
                                      width: 5.45,
                                      height: 3.27,
                                      decoration: ShapeDecoration(
                                        color: Colors.white
                                            .withOpacity(0.10000000149011612),
                                        shape: const OvalBorder(),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 60,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 28, vertical: 12),
                          clipBehavior: Clip.antiAlias,
                          decoration: const BoxDecoration(),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 18,
                                height: 14,
                                padding:
                                    const EdgeInsets.only(top: 1, bottom: 0.50),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18.50,
                                      height: 12.50,
                                      child: Stack(),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                width: 18,
                                height: 14,
                                padding: const EdgeInsets.only(
                                    top: 1.70, bottom: 1.16),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [],
                                ),
                              ),
                              const SizedBox(width: 10),
                              const SizedBox(
                                width: 27,
                                height: 14,
                                child: Stack(
                                  children: [
                                    Positioned(
                                      left: 6,
                                      top: 0,
                                      child: Text(
                                        '32',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.black,
                                          fontSize: 11,
                                          fontFamily: 'SF Pro',
                                          fontWeight: FontWeight.w700,
                                          height: 0.12,
                                          letterSpacing: -0.50,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 770,
                child: Container(
                  width: 390,
                  height: 58,
                  decoration: ShapeDecoration(
                    color: const Color(0xFFEFEFEF),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
              const Positioned(
                left: 198,
                top: 784,
                child: Text(
                  '확인',
                  style: TextStyle(
                    color: Color(0xFF8D8D8D),
                    fontSize: 20,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.w600,
                    height: 0.07,
                  ),
                ),
              ),
              const Positioned(
                left: 20,
                top: 215,
                child: Text(
                  '어떤 목적으로 떠리를 가입하시나요?',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 22,
                    fontFamily: 'Pretendard',
                    fontWeight: FontWeight.w700,
                    height: 0.07,
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 272,
                child: SizedBox(
                  width: 390,
                  height: 70,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Container(
                          width: 390,
                          height: 70,
                          decoration: ShapeDecoration(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: const BorderSide(
                                  width: 2, color: Color(0xFFE5E5E5)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 16,
                        top: 15,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage(
                                  "https://via.placeholder.com/40x40"),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 68,
                        top: 22,
                        child: Text(
                          '저렴하게 구매하고 싶어요 (일반 이용자)',
                          style: TextStyle(
                            color: Color(0xFF8D8D8D),
                            fontSize: 18,
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w500,
                            height: 0.08,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 358,
                child: SizedBox(
                  width: 390,
                  height: 70,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        child: Container(
                          width: 390,
                          height: 70,
                          decoration: ShapeDecoration(
                            color: Colors.white,
                            shape: RoundedRectangleBorder(
                              side: const BorderSide(
                                  width: 2, color: Color(0xFFE5E5E5)),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 20,
                        top: 19,
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: const BoxDecoration(
                            image: DecorationImage(
                              image: NetworkImage(
                                  "https://via.placeholder.com/32x32"),
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      const Positioned(
                        left: 68,
                        top: 21,
                        child: Text(
                          '남은 음식을 판매하고 싶어요 (가게 사장님)',
                          style: TextStyle(
                            color: Color(0xFF8D8D8D),
                            fontSize: 18,
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w500,
                            height: 0.08,
                            letterSpacing: -0.45,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
