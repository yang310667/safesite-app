/// Region and RBAC Authentication models matching SafeSite Web & Worker API
/// (`/api/regions`, `/api/auth/login`, `/api/auth/me`, `/api/auth/switch-region`).
class RegionInfo {
  final String id; // NORTH | CENTRAL | SOUTH
  final String code;
  final String name;
  final String siteId;
  final String siteName;
  final String siteLocation;
  final String description;

  const RegionInfo({
    required this.id,
    required this.code,
    required this.name,
    required this.siteId,
    required this.siteName,
    required this.siteLocation,
    required this.description,
  });

  factory RegionInfo.fromJson(Map<String, dynamic> json) {
    final id = (json['id'] ?? json['code'] ?? 'NORTH').toString().toUpperCase();
    return RegionInfo(
      id: id,
      code: (json['code'] ?? id).toString().toUpperCase(),
      name: json['name']?.toString() ?? defaultRegionName(id),
      siteId: json['siteId']?.toString() ?? '',
      siteName: json['siteName']?.toString() ?? '',
      siteLocation: json['siteLocation']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'siteId': siteId,
    'siteName': siteName,
    'siteLocation': siteLocation,
    'description': description,
  };

  static String defaultRegionName(String id) {
    switch (id.toUpperCase()) {
      case 'CENTRAL':
        return '中區';
      case 'SOUTH':
        return '南區';
      case 'NORTH':
      default:
        return '北區';
    }
  }

  static const List<RegionInfo> fallbackRegions = [
    RegionInfo(
      id: 'NORTH',
      code: 'NORTH',
      name: '北區',
      siteId: 'SITE-FAB-X1',
      siteName: '新竹先進製程晶圓廠新建工程 (Fab-X1)',
      siteLocation: '新竹科學園區',
      description: '北區新建晶圓廠主體工程與高風險作業工區',
    ),
    RegionInfo(
      id: 'CENTRAL',
      code: 'CENTRAL',
      name: '中區',
      siteId: 'SITE-CENTRAL-FAB2',
      siteName: '台中精密封測與廠務擴建工程 (Fab-C2)',
      siteLocation: '中部科學園區',
      description: '中區封測廠擴建與廠務冰水機電工區',
    ),
    RegionInfo(
      id: 'SOUTH',
      code: 'SOUTH',
      name: '南區',
      siteId: 'SITE-SOUTH-FAB3',
      siteName: '台南先進微影廠房統包工程 (Fab-S3)',
      siteLocation: '南部科學園區',
      description: '南區微影廠房統包與超純水系統工區',
    ),
  ];
}

class AuthUserProfile {
  final String id;
  final String username;
  final String displayName;
  final String companyName;
  final String? contractorId;
  final String roleCode;
  final String roleName;
  final String? safetyTierCode;
  final String? safetyTierName;
  final String primaryRegionId;
  final String primaryRegionName;
  final String primarySiteId;
  final String primarySiteName;
  final List<String> assignedRegionIds;
  final List<String> assignedProjectIds;
  final String status;
  final bool isDemo;
  final bool mustChangePassword;
  final String? lastLoginAt;

  const AuthUserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.companyName,
    required this.contractorId,
    required this.roleCode,
    required this.roleName,
    this.safetyTierCode,
    this.safetyTierName,
    required this.primaryRegionId,
    required this.primaryRegionName,
    required this.primarySiteId,
    required this.primarySiteName,
    required this.assignedRegionIds,
    this.assignedProjectIds = const [],
    required this.status,
    required this.isDemo,
    required this.mustChangePassword,
    this.lastLoginAt,
  });

  bool get isGeneralUser => roleCode == 'GENERAL_USER';
  bool get isContractor => roleCode == 'CONTRACTOR';
  bool get isDemoGuest => isDemo || roleCode == 'DEMO_GUEST';
  bool get isViewer => roleCode == 'VIEWER';

  bool get canAccessPhotos => !isGeneralUser;
  bool get canAccessContractors => !isGeneralUser;
  bool get canAccessAttendance => true;

  bool get canPerformSiteWrites =>
      roleCode == 'SUPER_ADMIN' ||
      roleCode == 'REGION_ADMIN' ||
      roleCode == 'SAFETY_OFFICER';

  bool get canMutatePhotos => canPerformSiteWrites || isContractor;
  bool get canMutateAttendance => canPerformSiteWrites;

  factory AuthUserProfile.fromJson(Map<String, dynamic> json) {
    final rawRegions = json['assignedRegionIds'] as List? ?? const [];
    final rawProjects = json['assignedProjectIds'] as List? ?? const [];
    return AuthUserProfile(
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      displayName: json['displayName']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      contractorId: json['contractorId']?.toString(),
      roleCode: json['roleCode']?.toString() ?? 'VIEWER',
      roleName: json['roleName']?.toString() ?? '唯讀使用者',
      safetyTierCode: json['safetyTierCode']?.toString(),
      safetyTierName: json['safetyTierName']?.toString(),
      primaryRegionId: (json['primaryRegionId'] ?? 'NORTH')
          .toString()
          .toUpperCase(),
      primaryRegionName: json['primaryRegionName']?.toString() ?? '北區',
      primarySiteId: json['primarySiteId']?.toString() ?? '',
      primarySiteName: json['primarySiteName']?.toString() ?? '',
      assignedRegionIds: rawRegions
          .map((e) => e.toString().toUpperCase())
          .toList(),
      assignedProjectIds: rawProjects.map((e) => e.toString()).toList(),
      status: json['status']?.toString() ?? 'ACTIVE',
      isDemo: json['isDemo'] == true,
      mustChangePassword: json['mustChangePassword'] == true,
      lastLoginAt: json['lastLoginAt']?.toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'displayName': displayName,
    'companyName': companyName,
    'contractorId': contractorId,
    'roleCode': roleCode,
    'roleName': roleName,
    'safetyTierCode': safetyTierCode,
    'safetyTierName': safetyTierName,
    'primaryRegionId': primaryRegionId,
    'primaryRegionName': primaryRegionName,
    'primarySiteId': primarySiteId,
    'primarySiteName': primarySiteName,
    'assignedRegionIds': assignedRegionIds,
    'assignedProjectIds': assignedProjectIds,
    'status': status,
    'isDemo': isDemo,
    'mustChangePassword': mustChangePassword,
    'lastLoginAt': lastLoginAt,
  };
}

class AuthSessionModel {
  final String token;
  final String expiresAt;
  final AuthUserProfile user;
  final List<RegionInfo> authorizedRegions;
  final RegionInfo activeRegion;
  final List<String> permissions;

  const AuthSessionModel({
    required this.token,
    required this.expiresAt,
    required this.user,
    required this.authorizedRegions,
    required this.activeRegion,
    required this.permissions,
  });

  bool get isExpired {
    final dt = DateTime.tryParse(expiresAt);
    if (dt == null) return false;
    return dt.isBefore(DateTime.now());
  }

  bool hasPermission(String permissionCode) =>
      permissions.contains(permissionCode);

  AuthSessionModel copyWith({
    String? expiresAt,
    AuthUserProfile? user,
    List<RegionInfo>? authorizedRegions,
    RegionInfo? activeRegion,
    List<String>? permissions,
  }) {
    return AuthSessionModel(
      token: token,
      expiresAt: expiresAt ?? this.expiresAt,
      user: user ?? this.user,
      authorizedRegions: authorizedRegions ?? this.authorizedRegions,
      activeRegion: activeRegion ?? this.activeRegion,
      permissions: permissions ?? this.permissions,
    );
  }

  factory AuthSessionModel.fromJson(
    Map<String, dynamic> json, {
    String? fallbackToken,
  }) {
    final rawRegions = json['authorizedRegions'] as List? ?? const [];
    final regions = rawRegions
        .whereType<Map>()
        .map((e) => RegionInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    final activeRaw = json['activeRegion'] is Map
        ? Map<String, dynamic>.from(json['activeRegion'] as Map)
        : <String, dynamic>{};
    final active = activeRaw.isNotEmpty
        ? RegionInfo.fromJson(activeRaw)
        : (regions.isNotEmpty
              ? regions.first
              : RegionInfo.fallbackRegions.first);
    final userRaw = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : <String, dynamic>{};
    final perms = (json['permissions'] as List? ?? const [])
        .map((e) => e.toString())
        .toList();

    return AuthSessionModel(
      token: (json['token']?.toString() ?? fallbackToken ?? '').trim(),
      expiresAt: json['expiresAt']?.toString() ?? '',
      user: AuthUserProfile.fromJson(userRaw),
      authorizedRegions: regions.isEmpty ? [active] : regions,
      activeRegion: active,
      permissions: perms,
    );
  }

  /// Metadata-only JSON (excludes raw session token so token is ONLY persisted
  /// in OS encrypted storage via `SecureTokenStorage`).
  Map<String, dynamic> toMetadataJson() => {
    'expiresAt': expiresAt,
    'user': user.toJson(),
    'authorizedRegions': authorizedRegions.map((r) => r.toJson()).toList(),
    'activeRegion': activeRegion.toJson(),
    'permissions': permissions,
  };

  Map<String, dynamic> toJson() => {'token': token, ...toMetadataJson()};
}

/// Public non-admin Demo sandbox presets aligned with SafeSite Web `LoginPage.vue`.
/// SECURITY:
/// - Contains ONLY the 3 public sandbox demo accounts (`is_demo=1`).
/// - Formal accounts and API secrets are STRICTLY NEVER stored in Flutter source.
class DemoRegionPreset {
  final String regionId;
  final String regionLabel;
  final String username;
  final String sandboxPassword;
  final String roleSummary;

  const DemoRegionPreset({
    required this.regionId,
    required this.regionLabel,
    required this.username,
    required this.sandboxPassword,
    required this.roleSummary,
  });

  static const List<DemoRegionPreset> presets = [
    DemoRegionPreset(
      regionId: 'NORTH',
      regionLabel: '北區',
      username: 'demo_north',
      sandboxPassword: 'SafeSiteDemo123!',
      roleSummary: '北區工安示範帳號（新竹 Fab-X1）',
    ),
    DemoRegionPreset(
      regionId: 'CENTRAL',
      regionLabel: '中區',
      username: 'demo_central',
      sandboxPassword: 'SafeSiteDemo123!',
      roleSummary: '中區工安示範帳號（台中 Fab-C2）',
    ),
    DemoRegionPreset(
      regionId: 'SOUTH',
      regionLabel: '南區',
      username: 'demo_south',
      sandboxPassword: 'SafeSiteDemo123!',
      roleSummary: '南區工安示範帳號（台南 Fab-S3）',
    ),
  ];

  static DemoRegionPreset byRegionId(String regionId) {
    final upper = regionId.toUpperCase();
    return presets.firstWhere(
      (p) => p.regionId == upper,
      orElse: () => presets.first,
    );
  }
}
