import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../app/theme/app_colors.dart';
import '../../core/network/api_client.dart';
import '../../core/network/professional_knowledge_api_service.dart';
import '../../core/widgets/section_card.dart';
import '../../core/widgets/status_badge.dart';
import '../../data/models/regulation_qa_models.dart';

/// Dedicated browser for the separated "工安專業知識庫" (Construction & Semiconductor Fab EHS).
/// Strictly separated from the Statutory Regulation Knowledge Base.
class ProfessionalKnowledgeView extends StatefulWidget {
  final ProfessionalKnowledgeApiService? apiService;
  final ValueChanged<String>? onAskTermInQa;

  const ProfessionalKnowledgeView({
    super.key,
    this.apiService,
    this.onAskTermInQa,
  });

  @override
  State<ProfessionalKnowledgeView> createState() =>
      _ProfessionalKnowledgeViewState();
}

class _ProfessionalKnowledgeViewState extends State<ProfessionalKnowledgeView> {
  static const Color _pkbAccent = Color(0xFF4338CA);
  static const Color _pkbSurface = Color(0xFFEEF2FF);
  static const Color _pkbBorder = Color(0xFFC7D2FE);

  late final ProfessionalKnowledgeApiService _service;
  final TextEditingController _searchCtrl = TextEditingController();

  bool _loading = true;
  String? _error;
  String _selectedCategory = 'ALL';
  ProfessionalKnowledgeListResponse? _data;

  @override
  void initState() {
    super.initState();
    _service =
        widget.apiService ??
        ProfessionalKnowledgeApiService(
          Get.isRegistered<ApiClient>() ? Get.find<ApiClient>() : ApiClient(),
        );
    _loadEntries();
  }

  Future<void> _loadEntries() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await _service.fetchList(
        query: _searchCtrl.text.trim(),
        category: _selectedCategory,
      );
      if (!mounted) return;
      setState(() {
        _data = res;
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
        _error = '無法載入工安專業知識庫，請稍後重試。';
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final categories = ['ALL', ...(_data?.categories ?? const <String>[])];
    final items = _data?.items ?? const <ProfessionalKnowledgeEntry>[];

    return Scaffold(
      appBar: AppBar(title: const Text('工安專業知識庫')),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _pkbSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _pkbBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.auto_stories_rounded,
                        size: 18,
                        color: _pkbAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '獨立於國家法規庫・收錄 ${_data?.total ?? 40} 筆營建與半導體建廠術語',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: _pkbAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _data?.governanceNotice ??
                        '內容屬工安專業術語與管理方法參考，非國家強制法條；未經工安專家覆核者皆標示「來源已核對・待人工審核」。',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TextField(
                controller: _searchCtrl,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loadEntries(),
                decoration: InputDecoration(
                  hintText: '搜尋術語、縮寫或情境（如 JSA、LOTO、Hook-up、SIMOPS）',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: IconButton(
                    tooltip: '清除搜尋',
                    icon: const Icon(Icons.clear_rounded, size: 18),
                    onPressed: () {
                      _searchCtrl.clear();
                      _loadEntries();
                    },
                  ),
                ),
              ),
            ),
            if (categories.length > 1)
              SizedBox(
                height: 46,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (_, idx) {
                    final cat = categories[idx];
                    final selected = cat == _selectedCategory;
                    return ChoiceChip(
                      label: Text(cat == 'ALL' ? '全部類別' : cat),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedCategory = cat);
                        _loadEntries();
                      },
                      visualDensity: VisualDensity.compact,
                    );
                  },
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.icon(
                              onPressed: _loadEntries,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('重新載入'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : items.isEmpty
                  ? const Center(
                      child: Text(
                        '查無符合條件之工安專業知識條目。',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadEntries,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (ctx, i) => _buildEntryCard(ctx, items[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryCard(
    BuildContext context,
    ProfessionalKnowledgeEntry item,
  ) {
    return Card(
      child: InkWell(
        key: Key('pkb_item_${item.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => _openDetailSheet(context, item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      item.zhName,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusBadge(
                    label: item.reviewStatusLabel,
                    tone: item.isHumanVerified
                        ? BadgeTone.success
                        : BadgeTone.warning,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                item.enName,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _pkbAccent,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: item.dataTypeLabel,
                    tone: BadgeTone.info,
                    compact: true,
                  ),
                  StatusBadge(
                    label: item.category,
                    tone: BadgeTone.neutral,
                    compact: true,
                  ),
                  ...item.abbreviations.map(
                    (a) => StatusBadge(
                      label: a,
                      tone: BadgeTone.primary,
                      compact: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.definition,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openDetailSheet(BuildContext context, ProfessionalKnowledgeEntry item) {
    Get.to<dynamic>(
      () => Scaffold(
        appBar: AppBar(title: Text('${item.id} · ${item.zhName}')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionCard(
                  accentColor: _pkbAccent,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          StatusBadge(
                            label: '工安專業知識庫（非國家法條）',
                            tone: BadgeTone.info,
                            compact: true,
                          ),
                          StatusBadge(
                            label: item.dataTypeLabel,
                            tone: BadgeTone.primary,
                            compact: true,
                          ),
                          StatusBadge(
                            label: item.reviewStatusLabel,
                            tone: item.isHumanVerified
                                ? BadgeTone.success
                                : BadgeTone.warning,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item.zhName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.enName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: _pkbAccent,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '常用縮寫：${item.abbreviations.join('、')}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (item.synonyms.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          '同義詞：${item.synonyms.join('、')}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '簡明定義',
                  icon: Icons.description_outlined,
                  child: Text(
                    item.definition,
                    style: const TextStyle(fontSize: 14, height: 1.65),
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '工地／半導體建廠應用情境',
                  icon: Icons.engineering_outlined,
                  child: Text(
                    item.siteApplication,
                    style: const TextStyle(fontSize: 14, height: 1.65),
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '管理重點',
                  icon: Icons.checklist_rounded,
                  accentColor: AppColors.primary,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: item.managementKeyPoints
                        .map(
                          (pt) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 17,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    pt,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      height: 1.55,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                const SizedBox(height: 12),
                SectionCard(
                  title: '參考來源、版本與審核資訊',
                  icon: Icons.verified_outlined,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '參考來源：${item.referenceSource}',
                        style: const TextStyle(fontSize: 13, height: 1.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '版本：${item.referenceVersion}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '人工審核狀態：${item.reviewStatusLabel}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.warning,
                        ),
                      ),
                      if (item.relatedLawNote.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.warningBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.warningBorder),
                          ),
                          child: Text(
                            '與國家法規義務區分：${item.relatedLawNote}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              height: 1.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (widget.onAskTermInQa != null) ...[
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Get.back<dynamic>();
                        Get.back<dynamic>();
                        widget.onAskTermInQa!(
                          '什麼是 ${item.abbreviations.isNotEmpty ? item.abbreviations.first : item.zhName}（${item.zhName}）？工地管理重點為何？',
                        );
                      },
                      icon: const Icon(Icons.search_rounded),
                      label: const Text('帶入 AI 快查檢視'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
