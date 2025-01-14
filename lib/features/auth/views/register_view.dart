import 'package:Thurry/features/customer/views/customer_main_view.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:Thurry/features/auth/views/check_role_view.dart';
import 'package:firebase_auth/firebase_auth.dart';

class StoreResisterPage extends StatefulWidget {
  final String loginType;

  const StoreResisterPage({
    super.key,
    required this.loginType,
  });

  @override
  State<StoreResisterPage> createState() => _StoreResisterPageState();
}

class _StoreResisterPageState extends State<StoreResisterPage> {
  String shopname = '';
  String BossName = '';
  String BossNum = '';
  String BossEmail = '';
  String StoreLocation = '';
  String BossBank = '';
  String BossBankNum = '';
  String storeResNum = '';
  bool allAgreementsChecked = false; // Controls "약관 전체 동의하기"
  bool serviceAgreementChecked = false; // (필수) 서비스 이용약관 동의
  bool personalInfoChecked = false; // (필수) 개인정보 수집 및 이용 동의
  bool thirdPartyInfoChecked = false; // (필수) 개인정보 제 3자 제공 동의
  bool optionalMarketingChecked = false; // (선택) 이메일 및 SMS 동의

  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController accountController = TextEditingController();

  String? selectedBank; // Selected bank
  bool isEmailValid = false;
  bool isPhoneValid = false;
  bool isAccountNumberValid = false;

  // 은행 리스트
  final List<String> bankList = [
    "KDB산업은행",
    "IBK기업은행",
    "KB국민은행",
    "하나은행",
    "수협중앙회",
    "NH농협은행",
    "우리은행",
    "SC제일은행",
    "신한은행",
    "한국씨티은행",
    "iM뱅크",
    "부산은행",
    "광주은행",
    "새마을금고",
    "케이뱅크",
    "카카오뱅크",
    "토스뱅크",
  ];
  void toggleAllAgreements(bool? value) {
    setState(() {
      allAgreementsChecked = value ?? false;
      serviceAgreementChecked = allAgreementsChecked;
      personalInfoChecked = allAgreementsChecked;
      thirdPartyInfoChecked = allAgreementsChecked;
      optionalMarketingChecked =
          allAgreementsChecked; // Optional gets checked as well
    });
  }

  void validateInput() {
    // Validate email format
    String email = emailController.text.trim();
    String phone = phoneController.text.trim();

    setState(() {
      isEmailValid = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
      isPhoneValid = RegExp(r'^010-\d{4}-\d{4}$').hasMatch(phone);
      isAccountNumberValid =
          RegExp(r'^\d{10,14}$').hasMatch(accountController.text);
    });
  }

  Future<void> updateUserDetails(
      String uid, String name, String phone, String email) async {
    try {
      final database = FirebaseDatabase.instance;
      final userRef = database.ref("users/$uid");

      // UID 존재 여부 확인 및 업데이트
      final snapshot = await userRef.get();
      if (snapshot.exists) {
        await userRef.update({
          "name": name,
          "phone": phone,
          "email": email,
        });
      }
    } catch (e) {
      print("Error updating user data: \$e");
    }
  }

  Future<void> createStore(String uid) async {
    try {
      final database = FirebaseDatabase.instance;
      final storesRef = database.ref("stores");
      final newStoreRef = storesRef.push();
      final storeId = newStoreRef.key;

      if (storeId != null) {
        await newStoreRef.set({
          "storeName": shopname,
          "address": StoreLocation,
          "businessNumber": storeResNum,
          "storeImages": [],
          "bankAccount": {
            "bankName": selectedBank ?? "",
            "accountNumber": accountController.text
          },
          "closingDiscountTime": "00:00",
          "menu": {},
          "staffs": [uid]
        });
        print("Store created with ID: \$storeId");
      }
    } catch (e) {
      print("Error creating store: \$e");
    }
  }

  Future<void> goToNextPage() async {
    if (isPhoneValid &&
        isEmailValid &&
        selectedBank != null &&
        isAccountNumberValid &&
        serviceAgreementChecked &&
        personalInfoChecked &&
        thirdPartyInfoChecked) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await updateUserDetails(
              user.uid, BossName, phoneController.text, emailController.text);
          await createStore(user.uid);
        }

        // Navigate to the next page
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => CheckRoleView(loginType: widget.loginType),
          ),
          (route) => false,
        );
      } catch (e) {
        print("Error navigating to next page: \$e");
      }
    } else if (!(serviceAgreementChecked &&
        personalInfoChecked &&
        thirdPartyInfoChecked)) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("동의 필요"),
          content: const Text("필수 약관에 모두 동의해야 합니다."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("확인"),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final double screenWidth = size.width;
    final double screenHeight = size.height;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(
                builder: (context) => const CheckRoleView(loginType: 'kakao'),
              ),
              (route) => false, // 모든 이전 라우트를 제거
            );
          },
        ),
        title: Text(
          "회원가입",
          style: TextStyle(
            color: Colors.black,
            fontSize: screenWidth * 0.06,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(screenWidth * 0.05),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: const InputDecoration(
                  hintText: ' 이름',
                  hintStyle: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                    fontSize: 16,
                  ),
                ),
                onChanged: (String str) {
                  setState(() => BossName = str);
                },
              ),
              const SizedBox(height: 5),
              TextField(
                controller: phoneController,
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: InputDecoration(
                  hintText: ' 전화번호 (010-xxxx-xxxx)',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                    fontSize: 16,
                  ),
                  errorText: isPhoneValid ? null : '전화번호 형식이 올바르지 않습니다.',
                ),
                onChanged: (String num) {
                  setState(() => BossNum = num);
                  validateInput();
                },
              ),
              const SizedBox(height: 5),
              TextField(
                controller: emailController,
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: InputDecoration(
                  hintText: ' 이메일',
                  hintStyle: const TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                    fontSize: 16,
                  ),
                  errorText: isEmailValid ? null : '이메일 형식이 올바바르지 않습니다.',
                ),
                onChanged: (String email) {
                  setState(() => BossEmail = email);
                  validateInput();
                },
              ),
              const SizedBox(height: 16),
              TextField(
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: const InputDecoration(
                  hintText: ' 매장명',
                  hintStyle: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                    fontSize: 16,
                  ),
                ),
                onChanged: (String str) {
                  setState(() => shopname = str);
                },
              ),
              const SizedBox(height: 5),
              TextField(
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: const InputDecoration(
                  hintText: ' 매장 주소',
                  hintStyle: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                    fontSize: 16,
                  ),
                ),
                onChanged: (String str) {
                  setState(() => StoreLocation = str);
                },
              ),
              const SizedBox(height: 5),
              TextField(
                style: const TextStyle(fontSize: 16, color: Colors.black),
                textAlign: TextAlign.left,
                decoration: const InputDecoration(
                  hintText: ' 사업자등록번호',
                  hintStyle: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.w300,
                  ),
                ),
                onChanged: (String str) {
                  setState(() => storeResNum = str);
                },
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: selectedBank,
                      decoration: const InputDecoration(
                        labelText: " 은행",
                        border: OutlineInputBorder(),
                      ),
                      items: bankList.map((String bank) {
                        return DropdownMenuItem<String>(
                          value: bank,
                          child: Text(
                            bank,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (String? value) {
                        setState(() => selectedBank = value);
                      },
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.02),
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: accountController,
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                              fontSize: 16, color: Colors.black),
                          decoration: InputDecoration(
                            labelText: "계좌번호",
                            border: const OutlineInputBorder(),
                            errorText: isAccountNumberValid
                                ? null
                                : null, // Prevents errorText from shifting the box
                          ),
                          onChanged: (value) => validateInput(),
                        ),
                        const SizedBox(height: 4),
                        // Error message with reserved space
                        SizedBox(
                          height: 16, // Reserve height for the error message
                          child: isAccountNumberValid
                              ? null
                              : const Text(
                                  "계좌번호는 10~14자리 숫자여야 합니다.",
                                  style: TextStyle(
                                    color: Colors.red,
                                    fontSize: 12,
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(
                width: 8,
              ),
              CheckboxListTile(
                value: allAgreementsChecked,
                onChanged: toggleAllAgreements,
                title: const Text(
                  "약관 전체 동의하기",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                activeColor: const Color(0xFFFF5F33),
              ),
              const Divider(),
              CheckboxListTile(
                value: serviceAgreementChecked,
                onChanged: (value) {
                  setState(() {
                    serviceAgreementChecked = value ?? false;
                    if (!value!) allAgreementsChecked = false;
                  });
                },
                title: const Text(
                  "(필수) 서비스 이용약관 관련 전체 동의",
                  style: TextStyle(fontSize: 12),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                activeColor: const Color(0xFFFF5F33),
              ),
              CheckboxListTile(
                value: personalInfoChecked,
                onChanged: (value) {
                  setState(() {
                    personalInfoChecked = value ?? false;
                    if (!value!) allAgreementsChecked = false;
                  });
                },
                title: const Text(
                  "(필수) 개인정보 수집 및 이용 동의",
                  style: TextStyle(fontSize: 12),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                activeColor: const Color(0xFFFF5F33),
              ),
              CheckboxListTile(
                value: thirdPartyInfoChecked,
                onChanged: (value) {
                  setState(() {
                    thirdPartyInfoChecked = value ?? false;
                    if (!value!) allAgreementsChecked = false;
                  });
                },
                title: const Text(
                  "(필수) 개인정보 제 3자 제공 동의",
                  style: TextStyle(fontSize: 12),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                activeColor: const Color(0xFFFF5F33),
              ),
              CheckboxListTile(
                value: optionalMarketingChecked,
                onChanged: (value) {
                  setState(() {
                    optionalMarketingChecked = value ?? false;
                  });
                },
                title: const Text(
                  "(선택) 이메일 및 SMS 광고성 정보 수신 동의",
                  style: TextStyle(fontSize: 12),
                ),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                dense: true,
                visualDensity: VisualDensity(horizontal: 0, vertical: -4),
                activeColor: const Color(0xFFFF5F33),
              ),
              SizedBox(height: screenHeight * 0.03),
              Container(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: (isPhoneValid &&
                          isEmailValid &&
                          selectedBank != null &&
                          isAccountNumberValid &&
                          serviceAgreementChecked &&
                          personalInfoChecked &&
                          thirdPartyInfoChecked)
                      ? goToNextPage
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (isPhoneValid &&
                            isEmailValid &&
                            selectedBank != null &&
                            isAccountNumberValid &&
                            serviceAgreementChecked &&
                            personalInfoChecked &&
                            thirdPartyInfoChecked)
                        ? const Color(0xFFFF5F33)
                        : const Color(0xFFEFEFEF),
                    padding: EdgeInsets.symmetric(
                      vertical: screenHeight * 0.02,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    '다음',
                    style: TextStyle(
                      fontSize: screenWidth * 0.04,
                      color: (isPhoneValid &&
                              isEmailValid &&
                              selectedBank != null &&
                              isAccountNumberValid &&
                              serviceAgreementChecked &&
                              personalInfoChecked &&
                              thirdPartyInfoChecked)
                          ? Colors.white
                          : const Color(0xFF8D8D8D),
                    ),
                  ),
                ),
              ),
              SizedBox(height: screenHeight * 0.02),
            ],
          ),
        ),
      ),
    );
  }
}
