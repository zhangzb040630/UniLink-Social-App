import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:unilink_admin/api/admin_api.dart';

const _runLiveE2e = bool.fromEnvironment('RUN_LIVE_E2E');
const _stateFile = String.fromEnvironment('E2E_STATE_FILE');
const _adminUsername = String.fromEnvironment('ADMIN_USERNAME', defaultValue: 'admin');
const _adminPassword = String.fromEnvironment('ADMIN_PASSWORD', defaultValue: 'Admin@123456');

void main() {
  HttpOverrides? prevHttpOverrides;

  setUpAll(() {
    prevHttpOverrides = HttpOverrides.current;
    HttpOverrides.global = null;
  });

  tearDownAll(() {
    HttpOverrides.global = prevHttpOverrides;
  });

  test(
    'Live Admin E2E part2: login, handle report delete post, ban user C',
    () async {
      expect(_stateFile, isNotEmpty, reason: '请传入 --dart-define=E2E_STATE_FILE=...');
      final state = jsonDecode(await File(_stateFile).readAsString()) as Map<String, dynamic>;

      final postPublicId = (state['postPublicId'] as num).toInt();
      final userCId = (state['userCId'] as num).toInt();
      final userCUsername = state['userCUsername'] as String;

      String? token;
      final api = AdminApi(tokenProvider: () => token);

      final (loginToken, adminUser) = await api.login(_adminUsername, _adminPassword);
      token = loginToken;
      expect(adminUser.isAdmin, isTrue);

      final overview = await api.getOverview();
      expect(overview.userCount, greaterThanOrEqualTo(3));
      expect(overview.pendingReportCount, greaterThanOrEqualTo(1));

      // 7 (中段). 处理举报并下架动态
      final reports = await api.listReports(status: 'PENDING', pageSize: 50);
      final targetReport = reports.list.firstWhere(
        (r) => r.targetType == 'POST' && r.targetId == postPublicId,
      );
      await api.handleReport(targetReport.id, 'DELETE_CONTENT');

      final posts = await api.listPosts(pageSize: 50);
      final deletedPost = posts.list.firstWhere((p) => p.id == postPublicId);
      expect(deletedPost.deleted, isTrue);

      // 8 (前半). 封禁用户 C
      final usersBefore = await api.listUsers(keyword: userCUsername, pageSize: 20);
      expect(usersBefore.list.any((u) => u.id == userCId), isTrue);

      await api.banUser(userCId);

      final usersAfter = await api.listUsers(keyword: userCUsername, pageSize: 20);
      final bannedC = usersAfter.list.firstWhere((u) => u.id == userCId);
      expect(bannedC.status, 'BANNED');
    },
    skip: !_runLiveE2e,
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
