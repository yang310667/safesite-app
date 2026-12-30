import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/auth_session_controller.dart';
import '../../core/storage/mascot_preference_controller.dart';

/// Day 8 Mobile Account & Security Profile Screen:
/// - Displays current user profile, system IAM role, three-tier safety mapping,
///   active region, authorized site/projects, contractor binding, and session expiry.
/// - Provides own-password change (`/api/auth/change-password`, disabled in Demo mode).
/// - Provides safe logout clearing OS secure storage & all regional caches.
class AccountProfileView extends StatefulWidget {
  const AccountProfileView({super.key});

  @override
  State<AccountProfileView> createState() => _AccountProfileViewState();
}

class _AccountProfileViewState extends State<AccountProfileView> {
  final _currentPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();
  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _savingPwd = false;
  String? _pwdError;
  String? _pwdSuccess;

  @override
  void dispose() {
    _currentPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitChangePassword(AuthSessionController auth) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _pwdError = null;
      _pwdSuccess = null;
    });

    final currentPwd = _currentPwdCtrl.text;
    final newPwd = _newPwdCtrl.text;
    final confirmPwd = _confirmPwdCtrl.text;

    if (currentPwd.isEmpty || newPwd.isEmpty) {
      setState(() => _pwdError = '請輸入目前密碼與新密碼。');
      return;
    }
    if (newPwd.length < 8) {
      setState(() => _pwdError = '新密碼長度至少須為 8 個字元。');
      return;
    }
    if (newPwd != confirmPwd) {
      setState(() => _pwdError = '兩次輸入的新密碼不一致，請再次確認。');
      return;
    }

    setState(() => _savingPwd = true);
    try {
      await auth.changeOwnPassword(
        currentPassword: currentPwd,
        newPassword: newPwd,
      );
      if (!mounted) return;
      _currentPwdCtrl.clear();
      _newPwdCtrl.clear();
      _confirmPwdCtrl.clear();
      setState(() => _pwdSuccess = '密碼已更新，其餘裝置之既有工作階段已自動撤銷。');
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _pwdError = e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => _pwdError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() => _savingPwd = false);
      }
    }
  }

  Future<void> _confirmLogout(AuthSessionController auth) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('確認登出帳號？'),
        content: const Text('登出後將立即清除系統安全儲存憑證與本區快取資料，並返回登入畫面。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('登出'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await auth.logout();
      await Get.offAllNamed<dynamic>(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthSessionController>();
    final mascotPref = Get.isRegistered<MascotPreferenceController>()
        ? Get.find<MascotPreferenceController>()
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('個人帳號與安全')),
      body: SafeArea(
        child: Obx(() {
          final user = auth.currentUser;
          final region = auth.activeRegion;
          final session = auth.session.value;

          if (user == null) {
            return const Center(child: Text('尚未登入帳號'));
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Identity Summary Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: AppColors.primarySurface,
                            child: Text(
                              user.displayName.isNotEmpty
                                  ? user.displayName.substring(0, 1)
                                  : 'U',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '@${user.username}',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: auth.isDemoMode
                                  ? AppColors.warningBg
                                  : AppColors.successBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: auth.isDemoMode
                                    ? AppColors.warningBorder
                                    : AppColors.successBorder,
                              ),
                            ),
                            child: Text(
                              auth.isDemoMode ? 'Demo 沙盒' : '正式帳號',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: auth.isDemoMode
                                    ? AppColors.warning
                                    : AppColors.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _InfoRow(
                        label: '系統存取角色',
                        value: '${user.roleName} (${user.roleCode})',
                      ),
                      if (user.safetyTierName != null &&
                          user.safetyTierName!.isNotEmpty)
                        _InfoRow(label: '工安業務層級', value: user.safetyTierName!),
                      _InfoRow(
                        label: '目前作業區域',
                        value:
                            '${region?.name ?? user.primaryRegionName} (${region?.id ?? user.primaryRegionId})',
                      ),
                      _InfoRow(
                        label: '目前工地',
                        value: region?.siteName.isNotEmpty == true
                            ? region!.siteName
                            : user.primarySiteName,
                      ),
                      if (user.companyName.isNotEmpty)
                        _InfoRow(label: '所屬單位', value: user.companyName),
                      if (user.contractorId != null &&
                          user.contractorId!.isNotEmpty)
                        _InfoRow(label: '承攬商隔離代碼', value: user.contractorId!),
                      if (session != null && session.expiresAt.isNotEmpty)
                        _InfoRow(
                          label: '工作階段效期',
                          value: session.expiresAt
                              .replaceFirst('T', ' ')
                              .split('.')
                              .first,
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Role Permissions Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '本帳號授權功能範圍',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          const _PermChip(label: 'AI 法規快查', allowed: true),
                          _PermChip(
                            label: '工地照片查閱',
                            allowed: auth.canAccessPhotos,
                          ),
                          _PermChip(
                            label: '上傳照片紀錄',
                            allowed: auth.canMutatePhotos,
                          ),
                          _PermChip(
                            label: '承攬商管理',
                            allowed: auth.canAccessContractors,
                          ),
                          _PermChip(
                            label: '現場進出場操作',
                            allowed: auth.canMutateAttendance,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Mascot Animation Preference Toggle (Day 9)
              if (mascotPref != null) ...[
                Card(
                  child: SwitchListTile(
                    key: const Key('profile_mascot_toggle'),
                    secondary: const Icon(
                      Icons.pets_rounded,
                      color: AppColors.primary,
                    ),
                    title: const Text(
                      '首頁吉祥物動畫',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      '於首頁下方顯示 SafeSite 小黑貓互動動畫（遵守系統減少動態設定）',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: mascotPref.isEnabled.value,
                    onChanged: (v) => mascotPref.setEnabled(v),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Change Own Password Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '修改個人密碼',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '密碼採 PBKDF2 雜湊驗證，修改成功後將自動撤銷其他裝置的工作階段。',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (auth.isDemoMode)
                        Container(
                          key: const Key('profile_demo_pwd_notice'),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.warningBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.warningBorder),
                          ),
                          child: const Text(
                            '公開示範帳號為多人共用沙盒環境，禁止修改密碼。請使用正式帳號登入以管理個人密碼。',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppColors.warning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        )
                      else ...[
                        TextField(
                          key: const Key('profile_current_pwd_field'),
                          controller: _currentPwdCtrl,
                          obscureText: _obscureCurrent,
                          decoration: InputDecoration(
                            labelText: '目前密碼',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: () => setState(
                                () => _obscureCurrent = !_obscureCurrent,
                              ),
                              icon: Icon(
                                _obscureCurrent
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('profile_new_pwd_field'),
                          controller: _newPwdCtrl,
                          obscureText: _obscureNew,
                          decoration: InputDecoration(
                            labelText: '新密碼（至少 8 碼）',
                            prefixIcon: const Icon(Icons.vpn_key_outlined),
                            suffixIcon: IconButton(
                              onPressed: () =>
                                  setState(() => _obscureNew = !_obscureNew),
                              icon: Icon(
                                _obscureNew
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          key: const Key('profile_confirm_pwd_field'),
                          controller: _confirmPwdCtrl,
                          obscureText: _obscureNew,
                          decoration: const InputDecoration(
                            labelText: '確認新密碼',
                            prefixIcon: Icon(Icons.check_circle_outline),
                          ),
                        ),
                        if (_pwdError != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _pwdError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (_pwdSuccess != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _pwdSuccess!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.success,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 46,
                          child: FilledButton.icon(
                            key: const Key('profile_submit_pwd_btn'),
                            onPressed: _savingPwd
                                ? null
                                : () => _submitChangePassword(auth),
                            icon: _savingPwd
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.save_outlined),
                            label: const Text('更新個人密碼'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Logout Action
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  key: const Key('profile_logout_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.dangerBorder),
                  ),
                  onPressed: () => _confirmLogout(auth),
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text(
                    '安全登出並清除本機快取',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 108,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermChip extends StatelessWidget {
  final String label;
  final bool allowed;

  const _PermChip({required this.label, required this.allowed});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: allowed ? AppColors.successBg : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: allowed ? AppColors.successBorder : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            allowed ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
            size: 14,
            color: allowed ? AppColors.success : AppColors.textMuted,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: allowed ? AppColors.success : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
