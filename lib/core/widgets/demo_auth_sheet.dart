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
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) => _DemoAuthTokenSheet(purpose: purpose),
  );
  return result == true;
}

class _DemoAuthTokenSheet extends StatefulWidget {
  final String purpose;

  const _DemoAuthTokenSheet({required this.purpose});

  @override
  State<_DemoAuthTokenSheet> createState() => _DemoAuthTokenSheetState();
}

class _DemoAuthTokenSheetState extends State<_DemoAuthTokenSheet> {
  late final DemoAuthSessionService _session;
  late final TextEditingController _tokenCtrl;
  late final TextEditingController _userCtrl;

  @override
  void initState() {
    super.initState();
    _session = Get.find<DemoAuthSessionService>();
    _tokenCtrl = TextEditingController(text: _session.token);
    _userCtrl = TextEditingController(text: _session.userId);
  }

  @override
  void dispose() {
    _tokenCtrl.dispose();
    _userCtrl.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _dismissKeyboard,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 20,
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
                      onPressed: () {
                        _dismissKeyboard();
                        Navigator.of(context).pop(false);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '用於「${widget.purpose}」。未輸入憑證時僅能進行唯讀查詢或本機儲存，無法寫入雲端 D1 / R2；憑證不會寫死於 APP 或上傳至程式碼庫。',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _userCtrl,
                  onTapOutside: (_) => _dismissKeyboard(),
                  decoration: const InputDecoration(
                    labelText: '測試操作者代號',
                    hintText: '例如：demo-inspector',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tokenCtrl,
                  obscureText: true,
                  onTapOutside: (_) => _dismissKeyboard(),
                  decoration: const InputDecoration(
                    labelText: 'Bearer 測試授權憑證',
                    hintText: '請輸入管理員提供之限時 Demo Token',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    if (_session.hasAuthorization)
                      OutlinedButton(
                        onPressed: () {
                          _dismissKeyboard();
                          _session.clearAuthorization();
                          Navigator.of(context).pop(false);
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.danger,
                        ),
                        child: const Text('清除憑證'),
                      ),
                    const Spacer(),
                    TextButton(
                      onPressed: () {
                        _dismissKeyboard();
                        Navigator.of(context).pop(false);
                      },
                      child: const Text('取消'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () {
                        _dismissKeyboard();
                        final trimmed = _tokenCtrl.text.trim();
                        if (trimmed.isEmpty) {
                          _session.clearAuthorization();
                          Navigator.of(context).pop(false);
                          return;
                        }
                        _session.setAuthorization(
                          token: trimmed,
                          userId: _userCtrl.text.trim(),
                        );
                        Navigator.of(context).pop(true);
                      },
                      child: const Text('套用授權'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
