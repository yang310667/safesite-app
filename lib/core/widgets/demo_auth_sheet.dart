import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../storage/demo_auth_session.dart';

/// Shared bottom sheet for entering/clearing the runtime Demo authorization token.
/// Never pre-fills or hardcodes any token.
Future<bool> showDemoAuthTokenSheet(
  BuildContext context, {
  String purpose = '雲端照片同步與示範進出場登記',
}) async {
  final session = Get.find<DemoAuthSessionService>();
  final tokenCtrl = TextEditingController(text: session.token);
  final userCtrl = TextEditingController(text: session.userId);

  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (ctx) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.vpn_key_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Demo 測試授權憑證（僅暫存於記憶體）',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: () => Navigator.of(ctx).pop(false),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '用於「$purpose」。未輸入憑證時僅能進行唯讀查詢或本機儲存，無法寫入雲端 D1 / R2；憑證不會寫死於 APP 或上傳至程式碼庫。',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: userCtrl,
                decoration: const InputDecoration(
                  labelText: '測試操作者代號',
                  hintText: '例如：demo-inspector',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: tokenCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Bearer 測試授權憑證',
                  hintText: '請輸入管理員提供之限時 Demo Token',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (session.hasAuthorization)
                    OutlinedButton(
                      onPressed: () {
                        session.clearAuthorization();
                        Navigator.of(ctx).pop(false);
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                      ),
                      child: const Text('清除憑證'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    child: const Text('取消'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final trimmed = tokenCtrl.text.trim();
                      if (trimmed.isEmpty) {
                        session.clearAuthorization();
                        Navigator.of(ctx).pop(false);
                        return;
                      }
                      session.setAuthorization(
                        token: trimmed,
                        userId: userCtrl.text.trim(),
                      );
                      Navigator.of(ctx).pop(true);
                    },
                    child: const Text('套用授權'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );

  tokenCtrl.dispose();
  userCtrl.dispose();
  return result == true;
}
