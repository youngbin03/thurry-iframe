import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_toast.dart';

class StaffManagementView extends StatefulWidget {
  final String storeId;

  const StaffManagementView({
    super.key,
    required this.storeId,
  });

  @override
  State<StaffManagementView> createState() => _StaffManagementViewState();
}

class _StaffManagementViewState extends State<StaffManagementView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: Text('직원 관리', style: theme.typo.headline3),
        backgroundColor: theme.color.surface,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.color.primary,
          unselectedLabelColor: theme.color.hint,
          indicatorColor: theme.color.primary,
          dividerColor: Colors.transparent,
          tabs: const [
            Tab(text: '승인된 직원'),
            Tab(text: '승인 대기중'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 승인된 직원 목록
          _ApprovedStaffTab(storeId: widget.storeId),

          // 승인 대기 중인 직원 목록
          _PendingStaffTab(storeId: widget.storeId),
        ],
      ),
    );
  }
}

// 승인된 직원 탭
class _ApprovedStaffTab extends StatelessWidget {
  final String storeId;

  const _ApprovedStaffTab({required this.storeId});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return StreamBuilder(
      stream: _getApprovedStaffStream(storeId),
      builder: (context, AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              '데이터를 불러오는데 실패했습니다',
              style: theme.typo.body1.copyWith(color: theme.color.primary),
            ),
          );
        }

        final staffList = snapshot.data ?? [];

        if (staffList.isEmpty) {
          return Center(
            child: Text(
              '등록된 직원이 없습니다',
              style: theme.typo.body1.copyWith(color: theme.color.hint),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: staffList.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final staff = staffList[index];
            return _buildStaffCard(context, staff, theme);
          },
        );
      },
    );
  }

  Widget _buildStaffCard(
    BuildContext context,
    Map<String, dynamic> staff,
    AppTheme theme,
  ) {
    return Card(
      elevation: 0,
      color: theme.color.onToastContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: theme.color.primary.withOpacity(0.1),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/scon_profile.png',
                  width: 40,
                  height: 40,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Text(
                      ((staff['name']?.toString() ?? '').isNotEmpty)
                          ? staff['name']![0]
                          : '?',
                      style: theme.typo.headline4.copyWith(
                        color: theme.color.primary,
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    staff['name'] ?? '이름 없음',
                    style: theme.typo.subtitle1.copyWith(
                      color: theme.color.text,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    staff['phoneNumber'] ?? '전화번호 없음',
                    style: theme.typo.body2.copyWith(
                      color: theme.color.subtext,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.delete_outline,
                color: theme.color.tertiary,
                size: 22,
              ),
              onPressed: () => _showDeleteConfirmation(context, staff, theme),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(
    BuildContext context,
    Map<String, dynamic> staff,
    AppTheme theme,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '직원 삭제',
          style: theme.typo.headline3.copyWith(
            color: theme.color.text,
          ),
        ),
        content: Text(
          '${staff['name']} 직원을 삭제하시겠습니까?',
          style: theme.typo.body1.copyWith(
            color: theme.color.subtext,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              '취소',
              style: theme.typo.body1.copyWith(
                color: theme.color.subtext,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _removeStaff(context, staff, theme);
            },
            child: Text(
              '삭제',
              style: theme.typo.body1.copyWith(
                color: theme.color.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Stream<List<Map<String, dynamic>>> _getApprovedStaffStream(String storeId) {
    final database = FirebaseDatabase.instance;

    return database
        .ref('stores/$storeId/staffs')
        .onValue
        .asyncMap((event) async {
      try {
        if (event.snapshot.value == null) {
          print('승인된 직원 데이터 없음');
          return [];
        }

        final dynamic rawData = event.snapshot.value;
        final staffList = <Map<String, dynamic>>[];

        // 배열 형태로 저장된 데이터 처리
        if (rawData is List) {
          print('배열 형태의 직원 목록 발견: ${rawData.length}개');

          // 배열에서 null이 아닌 값만 필터링 (Firebase는 null을 빈 슬롯으로 표현할 수 있음)
          final staffIds = <String>[];
          for (int i = 0; i < rawData.length; i++) {
            if (rawData[i] != null) {
              staffIds.add(rawData[i].toString());
            }
          }

          // 각 사용자 ID에 대한 정보 조회
          for (final staffId in staffIds) {
            try {
              final userSnapshot = await database.ref('users/$staffId').get();

              if (userSnapshot.exists) {
                final userData = userSnapshot.value as Map<dynamic, dynamic>;

                staffList.add({
                  'uid': staffId,
                  'name':
                      userData['name'] ?? userData['displayName'] ?? '이름 없음',
                  'phoneNumber': userData['phoneNumber'] ?? '전화번호 없음',
                });
              } else {
                // 사용자 정보가 없는 경우
                staffList.add({
                  'uid': staffId,
                  'name': '사용자 정보 없음',
                  'phoneNumber': '전화번호 없음',
                });
              }
            } catch (userError) {
              print('사용자 $staffId 정보 조회 중 오류: $userError');
              // 오류가 있어도 최소한의 정보는 표시
              staffList.add({
                'uid': staffId,
                'name': '정보 로드 오류',
                'phoneNumber': '데이터 조회 실패',
              });
            }
          }
        }
        // Map 형태로 저장된 경우 (키로 ID 사용)
        else if (rawData is Map) {
          print('Map 형태의 직원 목록 발견: ${rawData.length}개');

          final Map<dynamic, dynamic> staffsData = rawData;

          for (final entry in staffsData.entries) {
            final staffId = entry.key.toString();

            try {
              final userSnapshot = await database.ref('users/$staffId').get();

              if (userSnapshot.exists) {
                final userData = userSnapshot.value as Map<dynamic, dynamic>;

                staffList.add({
                  'uid': staffId,
                  'name':
                      userData['name'] ?? userData['displayName'] ?? '이름 없음',
                  'phoneNumber': userData['phoneNumber'] ?? '전화번호 없음',
                });
              } else {
                staffList.add({
                  'uid': staffId,
                  'name': '사용자 정보 없음',
                  'phoneNumber': '전화번호 없음',
                });
              }
            } catch (userError) {
              print('사용자 $staffId 정보 조회 중 오류: $userError');
              staffList.add({
                'uid': staffId,
                'name': '정보 로드 오류',
                'phoneNumber': '데이터 조회 실패',
              });
            }
          }
        } else {
          print('예상치 못한 직원 데이터 형식: ${rawData.runtimeType}');
          return [];
        }

        print('승인된 직원 ${staffList.length}명 로드 완료');
        return staffList;
      } catch (e, stackTrace) {
        print('승인된 직원 데이터 처리 중 오류: $e');
        print('스택 트레이스: $stackTrace');
        throw Exception('직원 데이터를 처리하는 중 오류가 발생했습니다: $e');
      }
    });
  }

  Future<void> _removeStaff(
    BuildContext context,
    Map<String, dynamic> staff,
    AppTheme theme,
  ) async {
    try {
      final database = FirebaseDatabase.instance;
      final staffUid = staff['uid'];
      final removedAt = DateTime.now().millisecondsSinceEpoch;

      // 1. 현재 직원 목록 가져오기
      final staffsRef = database.ref('stores/$storeId/staffs');
      final staffsSnapshot = await staffsRef.get();

      List<String> currentStaffs = [];

      if (staffsSnapshot.exists) {
        final dynamic staffsData = staffsSnapshot.value;

        // 기존 데이터가 배열 형태인 경우
        if (staffsData is List) {
          for (int i = 0; i < staffsData.length; i++) {
            if (staffsData[i] != null) {
              currentStaffs.add(staffsData[i].toString());
            }
          }
        }
        // 기존 데이터가 맵 형태인 경우 (userId: true 형식)
        else if (staffsData is Map) {
          currentStaffs = staffsData.keys.map((key) => key.toString()).toList();
        }
      }

      // 2. 해당 직원을 목록에서 제거
      currentStaffs.remove(staffUid);

      // 3. 업데이트된 배열로 저장
      await staffsRef.set(currentStaffs);

      print('### 디버깅: 직원 목록에서 제거 완료 - 남은 직원: ${currentStaffs.length}명');
      print('### 디버깅: 제거된 직원: $staffUid');

      // 4. 사용자 정보 업데이트 (승인 상태를 'removed'로 변경하고 storeId 제거)
      await database.ref('users/$staffUid').update({
        'approvalStatus': 'removed',
        'removedAt': removedAt,
        'storeId': null,
      });

      showCustomToast(
        context: context,
        message: '직원이 성공적으로 삭제되었습니다',
        theme: theme,
        isSuccess: true,
      );
    } catch (e) {
      print('직원 삭제 중 오류: $e');
      showCustomToast(
        context: context,
        message: '직원 삭제 중 오류가 발생했습니다',
        theme: theme,
        isSuccess: false,
      );
    }
  }
}

// 승인 대기 중인 직원 탭
class _PendingStaffTab extends StatelessWidget {
  final String storeId;

  const _PendingStaffTab({required this.storeId});

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return StreamBuilder(
      stream: _getPendingStaffStream(storeId),
      builder: (context, AsyncSnapshot<List<Map<String, dynamic>>> snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              '데이터를 불러오는데 실패했습니다',
              style: theme.typo.body1.copyWith(color: theme.color.primary),
            ),
          );
        }

        final pendingStaffList = snapshot.data ?? [];

        if (pendingStaffList.isEmpty) {
          return Center(
            child: Text(
              '대기 중인 직원이 없습니다',
              style: theme.typo.body1.copyWith(color: theme.color.hint),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: pendingStaffList.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final staff = pendingStaffList[index];
            return _buildPendingStaffCard(context, staff, theme);
          },
        );
      },
    );
  }

  Widget _buildPendingStaffCard(
    BuildContext context,
    Map<String, dynamic> staff,
    AppTheme theme,
  ) {
    return Card(
      elevation: 0,
      color: theme.color.onToastContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: theme.color.secondary.withOpacity(0.1),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/scon_profile.png',
                      width: 40,
                      height: 40,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Text(
                          ((staff['name']?.toString() ?? '').isNotEmpty)
                              ? staff['name']![0]
                              : '?',
                          style: theme.typo.headline4.copyWith(
                            color: theme.color.secondary,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        staff['name'] ?? '이름 없음',
                        style: theme.typo.subtitle1.copyWith(
                          color: theme.color.text,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        staff['phoneNumber'] ?? '전화번호 없음',
                        style: theme.typo.body2.copyWith(
                          color: theme.color.subtext,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: () => _rejectStaff(context, staff['uid'], theme),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.color.tertiary,
                    side: BorderSide(color: theme.color.tertiary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text('거절'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () => _approveStaff(context, staff, theme),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.color.primary,
                    foregroundColor: theme.color.onPrimary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text('승인'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Stream<List<Map<String, dynamic>>> _getPendingStaffStream(String storeId) {
    final database = FirebaseDatabase.instance;

    return database
        .ref('stores/$storeId/pending_staffs')
        .onValue
        .asyncMap((event) async {
      if (event.snapshot.value == null) {
        return [];
      }

      // pending_staffs 데이터 가져오기
      final pendingStaffsData = event.snapshot.value as Map<dynamic, dynamic>;
      final pendingStaffList = <Map<String, dynamic>>[];

      for (final entry in pendingStaffsData.entries) {
        final staffId = entry.key;
        final staffData = entry.value as Map<dynamic, dynamic>;

        pendingStaffList.add({
          'uid': staffId,
          'name': staffData['name'] ?? '이름 없음',
          'phoneNumber': staffData['phoneNumber'] ?? '전화번호 없음',
          'email': staffData['email'],
          'photoURL': staffData['photoURL'],
          'registeredAt': staffData['registeredAt'],
        });
      }

      return pendingStaffList;
    });
  }

  Future<void> _approveStaff(
    BuildContext context,
    Map<String, dynamic> staff,
    AppTheme theme,
  ) async {
    try {
      final database = FirebaseDatabase.instance;
      final staffUid = staff['uid'];

      // 1. 승인 시간 추가
      final approvedAt = DateTime.now().millisecondsSinceEpoch;

      // 2. 현재 직원 목록 가져오기
      final staffsRef = database.ref('stores/$storeId/staffs');
      final staffsSnapshot = await staffsRef.get();

      List<String> currentStaffs = [];

      if (staffsSnapshot.exists) {
        final dynamic staffsData = staffsSnapshot.value;

        // 기존 데이터가 배열 형태인 경우
        if (staffsData is List) {
          for (int i = 0; i < staffsData.length; i++) {
            if (staffsData[i] != null) {
              currentStaffs.add(staffsData[i].toString());
            }
          }
        }
        // 기존 데이터가 맵 형태인 경우 (userId: true 형식)
        else if (staffsData is Map) {
          currentStaffs = staffsData.keys.map((key) => key.toString()).toList();
        }
      }

      // 3. 새 직원이 이미 목록에 있는지 확인
      if (!currentStaffs.contains(staffUid)) {
        currentStaffs.add(staffUid);
      }

      // 4. 배열 형식으로 저장 (index: userId)
      await staffsRef.set(currentStaffs);

      print('### 디버깅: 직원 목록 업데이트 완료 - ${currentStaffs.length}명');
      print('### 디버깅: 새로 추가된 직원: $staffUid');

      // 5. 사용자 정보에 승인 상태 업데이트
      await database.ref('users/$staffUid').update({
        'approvalStatus': 'approved',
        'approvedAt': approvedAt,
      });

      // 6. 대기 명단에서 제거
      await database.ref('stores/$storeId/pending_staffs/$staffUid').remove();

      showCustomToast(
        context: context,
        message: '직원 승인이 완료되었습니다',
        theme: theme,
        isSuccess: true,
      );
    } catch (e) {
      print('직원 승인 중 오류: $e');
      showCustomToast(
        context: context,
        message: '직원 승인 중 오류가 발생했습니다',
        theme: theme,
        isSuccess: false,
      );
    }
  }

  Future<void> _rejectStaff(
    BuildContext context,
    String staffUid,
    AppTheme theme,
  ) async {
    try {
      final database = FirebaseDatabase.instance;

      // 1. 사용자 정보 업데이트
      await database.ref('users/$staffUid').update({
        'approvalStatus': 'rejected',
        'rejectedAt': DateTime.now().millisecondsSinceEpoch,
      });

      // 2. 대기 목록에서 삭제
      await database.ref('stores/$storeId/pending_staffs/$staffUid').remove();

      showCustomToast(
        context: context,
        message: '직원 등록이 거절되었습니다',
        theme: theme,
        isSuccess: true,
      );
    } catch (e) {
      showCustomToast(
        context: context,
        message: '직원 거절에 실패했습니다',
        theme: theme,
        isSuccess: false,
      );
    }
  }
}
