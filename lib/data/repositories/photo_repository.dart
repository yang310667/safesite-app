import 'dart:typed_data';
import '../../core/storage/local_storage_service.dart';
import '../../core/storage/photo_file_storage_service.dart';
import '../../core/storage/r2_upload_gateway.dart';
import '../models/photo_record_model.dart';

abstract class PhotoRepository {
  Future<List<PhotoRecord>> loadAll();
  Future<List<PhotoRecord>> saveRecord(PhotoRecord record);
  Future<List<PhotoRecord>> deleteRecord(String id);

  Future<List<PhotoComparisonModel>> loadComparisons();
  Future<List<PhotoComparisonModel>> saveComparison(PhotoComparisonModel item);
  Future<List<PhotoComparisonModel>> deleteComparison(String id);

  Future<String> persistPickedImage(
    String tempPath, {
    required String recordId,
  });
  Future<String> persistProcessedBytes(
    Uint8List bytes, {
    required String recordId,
    required String suffix,
    String ext = '.jpg',
  });

  PhotoCloudUploadGateway get cloudUploadGateway;
}

class LocalPhotoRepository implements PhotoRepository {
  static const String _storageKey = 'safesite_photo_records_v2';
  static const String _comparisonsKey = 'safesite_photo_comparisons_v1';

  final KeyValueStorage _storage;
  final PhotoFileStorageService _fileStorage;
  @override
  final PhotoCloudUploadGateway cloudUploadGateway;

  LocalPhotoRepository({
    required KeyValueStorage storage,
    required PhotoFileStorageService fileStorage,
    required this.cloudUploadGateway,
  }) : _storage = storage,
       _fileStorage = fileStorage;

  static const Map<String, String> zoneNameToId = {
    'A區 鋼構主體': 'ZONE-A',
    'B區 地下室開挖': 'ZONE-B',
    'C區 機電管道間': 'ZONE-C',
    'D區 屋頂高架作業': 'ZONE-D',
    'E區 材料吊運區': 'ZONE-E',
  };

  static const List<String> defaultWorkZones = [
    'A區 鋼構主體',
    'B區 地下室開挖',
    'C區 機電管道間',
    'D區 屋頂高架作業',
    'E區 材料吊運區',
  ];

  static const List<String> defaultContractors = [
    '泰安鋼構工程股份有限公司',
    '宏宇營造工程股份有限公司',
    '永築模板工程有限公司',
    '岳昇機電工程有限公司',
    '盛達空調配管股份有限公司',
    '鼎鑫弱電系統工程有限公司',
  ];

  static const List<String> defaultWorkTypes = [
    '施工架巡檢',
    '吊掛作業',
    '臨時用電',
    '動火作業',
    '個人防護具',
    '開口防護',
    '局限空間',
    '工地整理整頓',
  ];

  @override
  Future<List<PhotoRecord>> loadAll() async {
    final raw = await _storage.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      final seeded = _buildDemoSeedRecords();
      await _storage.setString(_storageKey, PhotoRecord.encodeList(seeded));
      return seeded;
    }
    try {
      final records = PhotoRecord.decodeList(raw);
      records.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      return records;
    } catch (_) {
      final seeded = _buildDemoSeedRecords();
      await _storage.setString(_storageKey, PhotoRecord.encodeList(seeded));
      return seeded;
    }
  }

  @override
  Future<List<PhotoRecord>> saveRecord(PhotoRecord record) async {
    final list = List<PhotoRecord>.from(await loadAll());
    final idx = list.indexWhere((e) => e.id == record.id);
    if (idx >= 0) {
      list[idx] = record;
    } else {
      list.insert(0, record);
    }
    list.sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
    await _storage.setString(_storageKey, PhotoRecord.encodeList(list));
    return list;
  }

  @override
  Future<List<PhotoRecord>> deleteRecord(String id) async {
    final list = List<PhotoRecord>.from(await loadAll());
    final targetIndex = list.indexWhere((e) => e.id == id);
    if (targetIndex >= 0) {
      final target = list.removeAt(targetIndex);
      for (final asset in target.assets) {
        if (!asset.isAssetImage) {
          await _fileStorage.deletePersistedImageIfOwned(asset.localPath);
          if (asset.annotatedLocalPath != null) {
            await _fileStorage.deletePersistedImageIfOwned(
              asset.annotatedLocalPath!,
            );
          }
        }
      }
      await _storage.setString(_storageKey, PhotoRecord.encodeList(list));
    }
    return list;
  }

  @override
  Future<List<PhotoComparisonModel>> loadComparisons() async {
    final raw = await _storage.getString(_comparisonsKey);
    if (raw == null || raw.trim().isEmpty) {
      final seeded = _buildDemoComparisons();
      await _storage.setString(
        _comparisonsKey,
        PhotoComparisonModel.encodeList(seeded),
      );
      return seeded;
    }
    try {
      final list = PhotoComparisonModel.decodeList(raw);
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    } catch (_) {
      final seeded = _buildDemoComparisons();
      await _storage.setString(
        _comparisonsKey,
        PhotoComparisonModel.encodeList(seeded),
      );
      return seeded;
    }
  }

  @override
  Future<List<PhotoComparisonModel>> saveComparison(
    PhotoComparisonModel item,
  ) async {
    final list = List<PhotoComparisonModel>.from(await loadComparisons());
    final idx = list.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      list[idx] = item;
    } else {
      list.insert(0, item);
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    await _storage.setString(
      _comparisonsKey,
      PhotoComparisonModel.encodeList(list),
    );
    return list;
  }

  @override
  Future<List<PhotoComparisonModel>> deleteComparison(String id) async {
    final list = List<PhotoComparisonModel>.from(await loadComparisons())
      ..removeWhere((e) => e.id == id);
    await _storage.setString(
      _comparisonsKey,
      PhotoComparisonModel.encodeList(list),
    );
    return list;
  }

  @override
  Future<String> persistPickedImage(
    String tempPath, {
    required String recordId,
  }) {
    return _fileStorage.persistImageFile(tempPath, recordId: recordId);
  }

  @override
  Future<String> persistProcessedBytes(
    Uint8List bytes, {
    required String recordId,
    required String suffix,
    String ext = '.jpg',
  }) {
    return _fileStorage.persistImageBytes(
      bytes,
      recordId: recordId,
      suffix: suffix,
      ext: ext,
    );
  }

  /// 12 Fictional Demo Photo Records matching D1 migration 0015 IDs and covering all 8 safety topics.
  static List<PhotoRecord> _buildDemoSeedRecords() {
    PhotoRecord demo({
      required String id,
      required String code,
      required String title,
      required DateTime capturedAt,
      required String zoneId,
      required String zoneName,
      required String contractorId,
      required String contractorName,
      required PhotoCategory category,
      required String workType,
      required String relatedCaseId,
      required String notes,
      required String assetFile,
    }) {
      return PhotoRecord(
        id: id,
        photoCode: code,
        title: title,
        capturedAt: capturedAt,
        capturedTimeSource: CapturedTimeSource.demoSeed,
        createdAt: capturedAt,
        zoneId: zoneId,
        workZone: zoneName,
        contractorId: contractorId,
        contractorName: contractorName,
        category: category,
        workType: workType,
        relatedCaseId: relatedCaseId,
        notes: notes,
        assets: [
          PhotoAssetItem(
            id: '$id-ast-0',
            localPath: 'assets/demo_photos/$assetFile',
            isAssetImage: true,
            mimeType: 'image/png',
            fileSize: 42000,
            width: 800,
            height: 500,
          ),
        ],
        isDemo: true,
        syncStatus: PhotoSyncStatus.localOnly,
      );
    }

    return [
      demo(
        id: 'demo-photo-001',
        code: 'DEMO-PH-20261228-001',
        title: 'A區 3F 施工架中欄杆缺漏（改善前）',
        capturedAt: DateTime(2026, 12, 26, 9, 15),
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        contractorId: 'CTR-DEMO-01',
        contractorName: '泰安鋼構工程股份有限公司',
        category: PhotoCategory.beforeImprovement,
        workType: '施工架巡檢',
        relatedCaseId: 'RA-001',
        notes: '【Demo 模擬紀錄】施工架巡檢發現 3F 工作臺外側中欄杆未固定且缺少腳趾板，已通知承攬商立即停止該區段作業並限期改善。',
        assetFile: 'demo_01.png',
      ),
      demo(
        id: 'demo-photo-002',
        code: 'DEMO-PH-20261228-002',
        title: 'A區 3F 施工架護欄與腳趾板補強完成（改善後）',
        capturedAt: DateTime(2026, 12, 26, 15, 30),
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        contractorId: 'CTR-DEMO-01',
        contractorName: '泰安鋼構工程股份有限公司',
        category: PhotoCategory.afterImprovement,
        workType: '施工架巡檢',
        relatedCaseId: 'RA-001',
        notes:
            '【Demo 模擬紀錄】已完成上欄杆 95cm、中欄杆及 10cm 以上腳趾板固定補強；本照片僅供現場紀錄，正式複查結案仍須依工安複查簽核辦理。',
        assetFile: 'demo_02.png',
      ),
      demo(
        id: 'demo-photo-003',
        code: 'DEMO-PH-20261227-003',
        title: 'C區 臨時配電盤落地配線與積水風險（改善前）',
        capturedAt: DateTime(2026, 12, 27, 10, 20),
        zoneId: 'ZONE-C',
        zoneName: 'C區 機電管道間',
        contractorId: 'CTR-DEMO-04',
        contractorName: '岳昇機電工程有限公司',
        category: PhotoCategory.beforeImprovement,
        workType: '臨時用電',
        relatedCaseId: 'RA-002',
        notes: '【Demo 模擬紀錄】臨時用電延長線跨設於潮濕地面，分電箱門未上鎖且缺少漏電斷路器點檢卡。',
        assetFile: 'demo_03.png',
      ),
      demo(
        id: 'demo-photo-004',
        code: 'DEMO-PH-20261227-004',
        title: 'C區 臨時配電盤絕緣架高與漏電斷路器完成（改善後）',
        capturedAt: DateTime(2026, 12, 27, 16, 45),
        zoneId: 'ZONE-C',
        zoneName: 'C區 機電管道間',
        contractorId: 'CTR-DEMO-04',
        contractorName: '岳昇機電工程有限公司',
        category: PhotoCategory.afterImprovement,
        workType: '臨時用電',
        relatedCaseId: 'RA-002',
        notes: '【Demo 模擬紀錄】已改採絕緣支架架高配線、增設高感度高速型漏電斷路器並張貼單線圖與點檢表；待專責工安人員現場複驗。',
        assetFile: 'demo_04.png',
      ),
      demo(
        id: 'demo-photo-005',
        code: 'DEMO-PH-20261227-005',
        title: 'B區 B2 樓板開口未固定護蓋（改善前）',
        capturedAt: DateTime(2026, 12, 27, 8, 40),
        zoneId: 'ZONE-B',
        zoneName: 'B區 地下室開挖',
        contractorId: 'CTR-DEMO-03',
        contractorName: '永築模板工程有限公司',
        category: PhotoCategory.beforeImprovement,
        workType: '開口防護',
        relatedCaseId: 'RA-003',
        notes: '【Demo 模擬紀錄】開口防護蓋板僅暫時擺放未加釘固定，且缺少「危險開口請勿移動」明顯標示。',
        assetFile: 'demo_05.png',
      ),
      demo(
        id: 'demo-photo-006',
        code: 'DEMO-PH-20261227-006',
        title: 'B區 B2 樓板開口鎖固護蓋與護欄圍設（改善後）',
        capturedAt: DateTime(2026, 12, 27, 14, 10),
        zoneId: 'ZONE-B',
        zoneName: 'B區 地下室開挖',
        contractorId: 'CTR-DEMO-03',
        contractorName: '永築模板工程有限公司',
        category: PhotoCategory.afterImprovement,
        workType: '開口防護',
        relatedCaseId: 'RA-003',
        notes: '【Demo 模擬紀錄】已以膨脹螺絲固定高強度覆蓋板並加設周邊 90cm 以上臨時護欄及反光警示標誌；待複查確認。',
        assetFile: 'demo_06.png',
      ),
      demo(
        id: 'demo-photo-007',
        code: 'DEMO-PH-20261228-007',
        title: 'E區 塔式起重機吊掛作業半徑警戒管制',
        capturedAt: DateTime(2026, 12, 28, 8, 50),
        zoneId: 'ZONE-E',
        zoneName: 'E區 材料吊運區',
        contractorId: 'CTR-DEMO-02',
        contractorName: '宏宇營造工程股份有限公司',
        category: PhotoCategory.highRiskWork,
        workType: '吊掛作業',
        relatedCaseId: 'RA-004',
        notes: '【Demo 模擬紀錄】吊掛作業前檢點吊鉤防滑舌片正常、下方設置連桿護圍與閃光警示燈，並由專任指揮手管制人員進出。',
        assetFile: 'demo_07.png',
      ),
      demo(
        id: 'demo-photo-008',
        code: 'DEMO-PH-20261228-008',
        title: 'C區 動火焊接作業滅火器與阻燃防火毯配置',
        capturedAt: DateTime(2026, 12, 28, 9, 30),
        zoneId: 'ZONE-C',
        zoneName: 'C區 機電管道間',
        contractorId: 'CTR-DEMO-05',
        contractorName: '盛達空調配管股份有限公司',
        category: PhotoCategory.highRiskWork,
        workType: '動火作業',
        relatedCaseId: 'RA-005',
        notes: '【Demo 模擬紀錄】冰水管路電焊作業前確認：現場備妥兩具檢驗有效乾粉滅火器、防火毯完整鋪設，動火許可證已張貼。',
        assetFile: 'demo_08.png',
      ),
      demo(
        id: 'demo-photo-009',
        code: 'DEMO-PH-20261228-009',
        title: 'D區 高處作業全身背負式安全帶與安全帽抽查',
        capturedAt: DateTime(2026, 12, 28, 10, 15),
        zoneId: 'ZONE-D',
        zoneName: 'D區 屋頂高架作業',
        contractorId: 'CTR-DEMO-01',
        contractorName: '泰安鋼構工程股份有限公司',
        category: PhotoCategory.dailyInspection,
        workType: '個人防護具',
        relatedCaseId: 'RA-001',
        notes:
            '【Demo 模擬紀錄】屋頂高架作業人員確實配戴下巴帶扣緊之安全帽與 CNS 14253-1 全身背負式安全帶，雙掛鉤皆掛設於水平安全母索。',
        assetFile: 'demo_09.png',
      ),
      demo(
        id: 'demo-photo-010',
        code: 'DEMO-PH-20261228-010',
        title: 'B區 局限空間通風送風機與四用氣體偵測紀錄',
        capturedAt: DateTime(2026, 12, 28, 11, 5),
        zoneId: 'ZONE-B',
        zoneName: 'B區 地下室開挖',
        contractorId: 'CTR-DEMO-06',
        contractorName: '鼎鑫弱電系統工程有限公司',
        category: PhotoCategory.highRiskWork,
        workType: '局限空間',
        relatedCaseId: 'RA-006',
        notes:
            '【Demo 模擬紀錄】地下管道間進場前連續監測氧氣濃度 20.9%、硫化氫 0 ppm、一氧化碳 0 ppm，機械強制換氣正常運轉。',
        assetFile: 'demo_10.png',
      ),
      demo(
        id: 'demo-photo-011',
        code: 'DEMO-PH-20261228-011',
        title: 'A區 主要逃生通道材料堆置阻礙缺失',
        capturedAt: DateTime(2026, 12, 28, 13, 20),
        zoneId: 'ZONE-A',
        zoneName: 'A區 鋼構主體',
        contractorId: 'CTR-DEMO-02',
        contractorName: '宏宇營造工程股份有限公司',
        category: PhotoCategory.safetyDefect,
        workType: '工地整理整頓',
        relatedCaseId: 'DEF-2026-011',
        notes: '【Demo 模擬紀錄】工地整理整頓巡檢發現鋼構短料與包裝棧板堆置於消防栓與人員逃生動線旁，已開立缺失要求當日清運定位。',
        assetFile: 'demo_11.png',
      ),
      demo(
        id: 'demo-photo-012',
        code: 'DEMO-PH-20261228-012',
        title: 'E區 物料堆置區 5S 分區劃線與通道淨空巡檢',
        capturedAt: DateTime(2026, 12, 28, 14, 40),
        zoneId: 'ZONE-E',
        zoneName: 'E區 材料吊運區',
        contractorId: 'CTR-DEMO-02',
        contractorName: '宏宇營造工程股份有限公司',
        category: PhotoCategory.dailyInspection,
        workType: '工地整理整頓',
        relatedCaseId: 'RA-004',
        notes: '【Demo 模擬紀錄】工地整理整頓良好示範：鋼材依規格置於枕木上並設置防滾落擋塊，人車分道標線清晰且滅火器材周圍保持淨空。',
        assetFile: 'demo_12.png',
      ),
    ];
  }

  static List<PhotoComparisonModel> _buildDemoComparisons() {
    return [
      PhotoComparisonModel(
        id: 'demo-cmp-001',
        beforeRecordId: 'demo-photo-001',
        afterRecordId: 'demo-photo-002',
        relatedCaseId: 'RA-001',
        description:
            '【Demo 改善對照】A區 3F 施工架中欄杆與腳趾板補設完成（僅供現場影像對照，不代表已正式通過工安複查結案）。',
        createdAt: DateTime(2026, 12, 26, 15, 40),
        isDemo: true,
        syncStatus: PhotoSyncStatus.localOnly,
      ),
      PhotoComparisonModel(
        id: 'demo-cmp-002',
        beforeRecordId: 'demo-photo-003',
        afterRecordId: 'demo-photo-004',
        relatedCaseId: 'RA-002',
        description: '【Demo 改善對照】C區臨時用電改採絕緣架高配線並加設高速型漏電斷路器與點檢卡（待專責工安複驗）。',
        createdAt: DateTime(2026, 12, 27, 17, 0),
        isDemo: true,
        syncStatus: PhotoSyncStatus.localOnly,
      ),
      PhotoComparisonModel(
        id: 'demo-cmp-003',
        beforeRecordId: 'demo-photo-005',
        afterRecordId: 'demo-photo-006',
        relatedCaseId: 'RA-003',
        description: '【Demo 改善對照】B區 B2 樓板開口改為膨脹螺絲鎖固護蓋並加設臨時護欄與反光警示（待複查確認）。',
        createdAt: DateTime(2026, 12, 27, 14, 25),
        isDemo: true,
        syncStatus: PhotoSyncStatus.localOnly,
      ),
    ];
  }
}
