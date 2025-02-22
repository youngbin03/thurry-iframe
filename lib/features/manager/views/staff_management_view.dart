import 'package:Thurry/theme/foundation/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import '../../../services/theme_service.dart';
import '../../../widgets/custom_toast.dart';

class StaffManagementView extends StatelessWidget {
  final String storeId;

  const StaffManagementView({
    super.key,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeService>().theme;

    return Scaffold(
      appBar: AppBar(
        title: Text('직원 관리', style: theme.typo.headline3),
        backgroundColor: theme.color.surface,
        elevation: 0,
      ),
      body: StreamBuilder(
        stream: _getStaffStream(storeId),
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
      ),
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
              child: Text(
                staff['name']?[0] ?? '?',
                style: theme.typo.headline4.copyWith(
                  color: theme.color.primary,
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
              onPressed: () => _showStaffOptions(context, staff, theme),
            ),
          ],
        ),
      ),
    );
  }

  void _showStaffOptions(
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
              _removeStaff(context, staff['uid'], theme);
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

  Stream<List<Map<String, dynamic>>> _getStaffStream(String storeId) {
    final database = FirebaseDatabase.instance;
    //print('Fetching staff data for storeId: $storeId');

    return database
        .ref('stores/$storeId/staffs')
        .onValue
        .asyncMap((event) async {
      //print('Raw snapshot value: ${event.snapshot.value}');

      if (event.snapshot.value == null) {
        //print('No staff data found');
        return [];
      }

      // staffs가 배열 형태로 저장되어 있으므로 List로 변환
      final staffIds = List<String>.from(event.snapshot.value as List);
      //print('Staff IDs: $staffIds');

      final staffList = <Map<String, dynamic>>[];

      for (final staffId in staffIds) {
        //print('Fetching user data for staffId: $staffId');
        final userSnapshot = await database.ref('users/$staffId').get();

        if (userSnapshot.exists) {
          final userData = userSnapshot.value as Map<dynamic, dynamic>;
          //print('Found user data: $userData');

          staffList.add({
            'uid': staffId,
            'name': userData['name'] ?? '이름 없음',
            'phoneNumber': userData['phoneNumber'] ?? '전화번호 없음',
          });
        }
      }

      //print('Final staff list: $staffList');
      return staffList;
    });
  }

  Future<void> _removeStaff(
    BuildContext context,
    String staffUid,
    AppTheme theme,
  ) async {
    try {
      final database = FirebaseDatabase.instance;
      final storeRef = database.ref('stores/$storeId/staffs');

      final snapshot = await storeRef.get();
      if (snapshot.exists) {
        final staffList = List<String>.from(snapshot.value as List);
        staffList.remove(staffUid);
        await storeRef.set(staffList);

        showCustomToast(
          context: context,
          message: '직원이 삭제되었습니다',
          theme: theme,
          isSuccess: true,
        );
      }
    } catch (e) {
      showCustomToast(
        context: context,
        message: '직원 삭제에 실패했습니다',
        theme: theme,
        isSuccess: false,
      );
    }
  }
}
