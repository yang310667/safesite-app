import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/routes/main_shell_view.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/demo_banner.dart';
import '../../core/widgets/empty_state_view.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/contractor_model.dart';
import '../../data/models/worker_attendance_model.dart';
import '../attendance/worker_detail_view.dart';
import '../photos/photos_controller.dart';
import 'contractors_controller.dart';

class ContractorDetailView extends StatefulWidget {
  final String contractorId;
  final ContractorModel? initialContractor;

  const ContractorDetailView({
    super.key,
    required this.contractorId,
    this.initialContractor,
  });

  @override
  State<ContractorDetailView> createState() => _ContractorDetailViewState();
}

class _ContractorDetailViewState extends State<ContractorDetailView> {
  final ContractorsController _controller = Get.find<ContractorsController>();

  ContractorDetailModel? _detail;
  bool _loading = true;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final result = await _controller.loadContractorDetail(
        widget.contractorId,
      );
      if (!mounted) return;
      setState(() {
        _detail = result;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = '無法讀取承攬商詳細資料，請確認網路後重試。';
        _loading = false;
      });
    }
  }

  void _openContractorPhotos(String companyName) {
    if (Get.isRegistered<PhotosController>()) {
      Get.find<PhotosController>().applyContractorFilter(companyName);
    }
    if (Get.isRegistered<MainShellController>()) {
      Get.find<MainShellController>().selectTab(MainShellController.tabPhotos);
    }
    Get.back();
  }

  @override
  Widget build(BuildContext context) {
    final contractor = _detail?.contractor ?? widget.initialContractor;

    return Scaffold(
      appBar: AppBar(
        title: Text(contractor?.companyName ?? '承攬商詳細資料'),
        actions: [
          IconButton(
            tooltip: '重新整理',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadDetail,
          ),
        ],
      ),
      body: SafeArea(
        child: _loading && _detail == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : _error.isNotEmpty && _detail == null
            ? EmptyStateView(
                icon: Icons.cloud_off_rounded,
                title: '載入失敗',
                subtitle: _error,
                action: FilledButton.icon(
                  onPressed: _loadDetail,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('重試'),
                ),
              )
            : _detail == null
            ? const EmptyStateView(
                icon: Icons.business_outlined,
                title: '找不到承攬商資料',
                subtitle: '該承攬商不存在或已被移除。',
              )
            : RefreshIndicator(
                color: AppColors.primary,
                onRefresh: _loadDetail,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                  child: _buildBody(_detail!),
                ),
              ),
      ),
    );
  }

  Widget _buildBody(ContractorDetailModel detail) {
    final c = detail.contractor;
    final qual = detail.qualificationSummary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const DemoBanner(
          title: 'Demo 雲端承攬商資料（與 Web 共享 D1）',
          description: '以下公司、人員與缺失均為虛構示範資料，不公開個人電話與證照影像，不可作為真實稽核憑證。',
        ),
        const SizedBox(height: 12),

        // A. 公司基本資料
        SectionCard(
          title: '公司基本資料',
          icon: Icons.apartment_rounded,
          accentColor: AppColors.primary,
          trailing: StatusBadge(
            label: c.safetyStatus.label,
            tone: c.safetyStatus.tone,
            compact: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                c.companyName,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              _row('承攬商代號', c.code),
              _row('工程類別', c.engineeringCategory),
              _row('合約期間', c.contractPeriod),
              _row(
                '今日進場 / 在場',
                '今日 ${c.todayAttendanceCount} 人 · 目前在場 ${c.currentlyOnSiteCount} 人（總登錄 ${c.totalWorkersCount} 人）',
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // B. 所屬工區及承攬工程
        SectionCard(
          title: '所屬工區及承攬工程',
          icon: Icons.engineering_rounded,
          accentColor: AppColors.navy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row('主要工區', c.primaryZoneName),
              _row('承攬工程項目', c.scopeOfWork),
              if (detail.assignments.isNotEmpty) ...[
                const SizedBox(height: 8),
                const Text(
                  '工區派駐明細',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 6),
                ...detail.assignments.map(
                  (a) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                a.zoneName,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            StatusBadge(
                              label: a.status == 'ACTIVE' ? '施工中' : a.status,
                              tone: BadgeTone.primary,
                              compact: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          a.workScope,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // C. 聯絡窗口 (工地公務窗口與分機，不含私人電話)
        SectionCard(
          title: '聯絡窗口',
          icon: Icons.contact_phone_outlined,
          accentColor: AppColors.info,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _row('工地聯絡窗口', c.contactPerson),
              _row('工務所分機', c.contactOfficeExt),
              _row('職安業務主管', c.safetyOfficerName),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // E. 教育訓練及證照摘要
        SectionCard(
          title: '教育訓練及證照摘要',
          icon: Icons.card_membership_rounded,
          accentColor: AppColors.info,
          trailing: StatusBadge(
            label: qual.ruleVersion,
            tone: BadgeTone.neutral,
            compact: true,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _statBox(
                      '符合示範條件',
                      '${qual.meetsDemoCriteria} 人',
                      AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _statBox(
                      '待確認/缺件',
                      '${qual.pendingOrInsufficient} 人',
                      qual.pendingOrInsufficient > 0
                          ? AppColors.warning
                          : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _statBox(
                      '過期/停止',
                      '${qual.certExpired + qual.entryBanned} 人',
                      (qual.certExpired + qual.entryBanned) > 0
                          ? AppColors.danger
                          : AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                '註：資格摘要係依系統可設定之內部示範條件統計，不代表法定資格認定。',
                style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // D. 所屬人員及進場狀態 (Collapsible for long list; tap opens WorkerDetailView)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: true,
            leading: const Icon(Icons.groups_rounded, color: AppColors.primary),
            title: Text(
              '所屬人員及進場狀態（${detail.workers.length} 人）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            subtitle: Text(
              '目前在場 ${c.currentlyOnSiteCount} 人 · 點擊人員可檢視資格與辦理進出場',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: detail.workers.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(12),
                      child: Text(
                        '尚無人員名單資料。',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ]
                : detail.workers.map((w) => _workerTile(w)).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // F. 待改善缺失 (Collapsible)
        Card(
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            initiallyExpanded: detail.defects.isNotEmpty,
            leading: Icon(
              Icons.report_problem_outlined,
              color: c.pendingDefectCount > 0
                  ? AppColors.danger
                  : AppColors.success,
            ),
            title: Text(
              '待改善缺失（待改善 ${c.pendingDefectCount} / 已結案 ${c.closedDefectCount}）',
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            children: detail.defects.isEmpty
                ? const [
                    Padding(
                      padding: EdgeInsets.all(8),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '目前無未結案模擬工安缺失紀錄。',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.success,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ]
                : detail.defects.map((d) {
                    final isPending = d.status == '待改善';
                    return Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isPending
                            ? AppColors.dangerBg
                            : AppColors.successBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isPending
                              ? AppColors.dangerBorder
                              : AppColors.successBorder,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${d.code} · ${d.severity}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: isPending
                                        ? AppColors.danger
                                        : AppColors.success,
                                  ),
                                ),
                              ),
                              StatusBadge(
                                label: d.status,
                                tone: isPending
                                    ? BadgeTone.danger
                                    : BadgeTone.success,
                                compact: true,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            d.title,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          if (d.dueDate.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              '限期改善日：${d.dueDate}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // G. 相關工地照片紀錄 (Linked to Day 2 Photos module with contractor filter!)
        SectionCard(
          title: '相關工地照片紀錄（${detail.relatedPhotos.length} 筆）',
          icon: Icons.photo_library_outlined,
          accentColor: AppColors.primary,
          trailing: TextButton.icon(
            onPressed: () => _openContractorPhotos(c.companyName),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: const Text('篩選查看'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (detail.relatedPhotos.isEmpty)
                const Text(
                  '目前尚無關聯之公開展示照片，點擊下方按鈕可前往照片模組查看本機紀錄。',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                )
              else
                ...detail.relatedPhotos.map(
                  (p) => InkWell(
                    onTap: () => _openContractorPhotos(c.companyName),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.photo_camera_back_outlined,
                            size: 20,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p.photoCode} · ${p.category} · ${p.zoneName}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _openContractorPhotos(c.companyName),
                  icon: const Icon(Icons.photo_library_rounded, size: 18),
                  label: Text('於「照片紀錄」帶入「${c.companyName}」篩選'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _workerTile(WorkerAttendanceModel w) {
    return InkWell(
      onTap: () async {
        await Get.to(() => WorkerDetailView(workerId: w.id, initialWorker: w));
        // Refresh contractor detail on return in case check-in/out occurred
        _loadDetail();
      },
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: w.isCurrentlyOnSite
                  ? AppColors.primarySurface
                  : AppColors.surfaceSubtle,
              child: Text(
                w.name.isNotEmpty ? w.name[0] : '員',
                style: TextStyle(
                  color: w.isCurrentlyOnSite
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${w.name}（${w.workerCode}）',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${w.trade} · ${w.displayZoneName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                StatusBadge(
                  label: w.presenceBadgeLabel,
                  tone: w.presenceBadgeTone,
                  compact: true,
                ),
                const SizedBox(height: 4),
                StatusBadge(
                  label: w.qualification.status.label,
                  tone: w.qualification.status.tone,
                  compact: true,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
