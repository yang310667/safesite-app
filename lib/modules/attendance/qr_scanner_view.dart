import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../app/theme/app_colors.dart';
import '../../core/utils/qr_code_parser.dart';
import 'worker_qr_check_view.dart';

/// Day 4 QR Code Scanner View using `mobile_scanner`.
///
/// Features:
/// - Camera QR scanning with viewfinder overlay
/// - Torch toggle
/// - Camera permission denial handling with manual fallback
/// - Automatically pauses camera upon scan hit to prevent duplicate API calls
/// - Proper foreground/background lifecycle handling & resource disposal
/// - Strict SafeSite QR format validation (never opens external URLs)
/// - Manual worker code input option
class QrScannerView extends StatefulWidget {
  /// Optional test hook allowing widget tests to simulate permission denied or custom scanner body.
  final Widget Function(
    BuildContext context,
    void Function(String rawValue) onSimulatedScan,
  )?
  scannerBuilder;

  const QrScannerView({super.key, this.scannerBuilder});

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView>
    with WidgetsBindingObserver {
  MobileScannerController? _scannerController;
  bool _isPausedForHandling = false;
  bool _torchOn = false;
  String? _lastBlockedMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.scannerBuilder == null) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        formats: const [BarcodeFormat.qrCode],
        autoStart: true,
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _scannerController;
    if (ctrl == null) return;
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      unawaited(ctrl.stop());
    } else if (state == AppLifecycleState.resumed && !_isPausedForHandling) {
      unawaited(ctrl.start());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController?.dispose();
    super.dispose();
  }

  Future<void> _pauseCamera() async {
    setState(() => _isPausedForHandling = true);
    try {
      await _scannerController?.stop();
    } catch (_) {
      // Safe no-op when camera is already stopped or unavailable
    }
  }

  Future<void> _resumeScanning() async {
    setState(() {
      _isPausedForHandling = false;
      _lastBlockedMessage = null;
    });
    try {
      await _scannerController?.start();
    } catch (_) {
      // Safe no-op on simulator / permission denied
    }
  }

  Future<void> _toggleTorch() async {
    final ctrl = _scannerController;
    if (ctrl == null) return;
    try {
      await ctrl.toggleTorch();
      if (!mounted) return;
      setState(() => _torchOn = !_torchOn);
    } catch (_) {
      if (!mounted) return;
      Get.snackbar(
        '無法切換手電筒',
        '此裝置目前不支援或無法啟用閃光燈。',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: AppColors.navy,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _handleDetectedValue(String rawValue) async {
    if (_isPausedForHandling) return;
    await _pauseCamera();
    HapticFeedback.mediumImpact();

    final parsed = SafeSiteQrParser.parseScannedQr(rawValue);
    if (!parsed.isValid) {
      if (!mounted) return;
      setState(() {
        _lastBlockedMessage = parsed.errorMessage ?? '無效的 QR Code 格式。';
      });
      return;
    }

    if (!mounted) return;
    Get.snackbar(
      '掃描成功',
      '正在查詢後端即時資格狀態...',
      snackPosition: SnackPosition.TOP,
      backgroundColor: AppColors.primary,
      colorText: Colors.white,
      duration: const Duration(milliseconds: 1200),
    );

    final shouldRescan = await Get.to<bool>(
      () => WorkerQrCheckView(qrPayload: parsed.raw),
    );

    if (!mounted) return;
    if (shouldRescan == true) {
      await _resumeScanning();
    } else {
      await _resumeScanning();
    }
  }

  Future<void> _openManualInputSheet() async {
    await _pauseCamera();
    if (!mounted) return;

    final submitted = await showModalBottomSheet<({String value, bool isQr})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => const _ManualWorkerCodeSheet(),
    );

    if (!mounted) return;
    // Ensure keyboard focus is cleanly released before navigating or resuming camera
    FocusManager.instance.primaryFocus?.unfocus();

    if (submitted != null) {
      await Get.to<bool>(
        () => submitted.isQr
            ? WorkerQrCheckView(qrPayload: submitted.value)
            : WorkerQrCheckView(manualCode: submitted.value),
      );
    }
    if (mounted) {
      await _resumeScanning();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text('掃描人員 QR Code'),
        actions: [
          IconButton(
            tooltip: _torchOn ? '關閉手電筒' : '開啟手電筒',
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? const Color(0xFFFDE047) : Colors.white,
            ),
            onPressed: _toggleTorch,
          ),
          IconButton(
            tooltip: '手動輸入人員編號',
            icon: const Icon(Icons.keyboard_alt_outlined),
            onPressed: _openManualInputSheet,
          ),
        ],
      ),
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Camera preview or test harness
            if (widget.scannerBuilder != null)
              widget.scannerBuilder!(context, _handleDetectedValue)
            else
              MobileScanner(
                controller: _scannerController,
                onDetect: (capture) {
                  if (_isPausedForHandling) return;
                  for (final barcode in capture.barcodes) {
                    final raw = barcode.rawValue;
                    if (raw != null && raw.trim().isNotEmpty) {
                      _handleDetectedValue(raw);
                      break;
                    }
                  }
                },
                errorBuilder: (context, error) {
                  final denied =
                      error.errorCode ==
                      MobileScannerErrorCode.permissionDenied;
                  return _buildCameraErrorFallback(
                    denied: denied,
                    detail: error.errorDetails?.message,
                  );
                },
              ),

            // Viewfinder frame overlay
            IgnorePointer(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 248,
                      height: 248,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _lastBlockedMessage != null
                              ? AppColors.danger
                              : AppColors.primaryLight,
                          width: 3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        _isPausedForHandling
                            ? '相機已暫停，避免重複掃描'
                            : '請將 SafeSite 人員識別 QR Code 置於框內',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Blocked / invalid QR overlay banner
            if (_lastBlockedMessage != null)
              Positioned(
                left: 16,
                right: 16,
                top: 16,
                child: Material(
                  color: AppColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.danger),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.gpp_bad_outlined,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '無法識別此 QR Code',
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _lastBlockedMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textPrimary,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            OutlinedButton(
                              onPressed: _openManualInputSheet,
                              child: const Text('改用手動輸入'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: _resumeScanning,
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: const Text('重新掃描'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Bottom Action Bar
            Positioned(
              left: 16,
              right: 16,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.navy.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      '僅掃描 SAFESITE:v1:DEMO 識別條碼，不會開啟陌生網址，亦不自動核准進場。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFCBD5E1),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openManualInputSheet,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                            ),
                            icon: const Icon(
                              Icons.keyboard_alt_outlined,
                              size: 18,
                            ),
                            label: const Text('手動輸入編號'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _resumeScanning,
                            icon: const Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 18,
                            ),
                            label: const Text('重新掃描'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCameraErrorFallback({required bool denied, String? detail}) {
    return Container(
      color: AppColors.navy,
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              denied
                  ? Icons.no_photography_outlined
                  : Icons.videocam_off_outlined,
              color: const Color(0xFFFDE68A),
              size: 52,
            ),
            const SizedBox(height: 14),
            Text(
              denied ? '未取得相機使用權限' : '目前無法啟用裝置相機',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              denied
                  ? '請於系統設定中允許 SafeSite 存取相機以掃描 QR Code；您亦可立即改用手動輸入人員編號進行查核。'
                  : (detail?.isNotEmpty == true
                        ? detail!
                        : '此裝置或模擬器可能無可用相機，建議改用手動輸入人員編號查詢。'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFFCBD5E1),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _openManualInputSheet,
              icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
              label: const Text('改用手動輸入人員編號'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated StatefulWidget for manual worker code entry so its
/// [TextEditingController] and [FocusNode] are disposed ONLY in [State.dispose]
/// after the bottom-sheet exit and keyboard dismiss animations finish.
class _ManualWorkerCodeSheet extends StatefulWidget {
  const _ManualWorkerCodeSheet();

  @override
  State<_ManualWorkerCodeSheet> createState() => _ManualWorkerCodeSheetState();
}

class _ManualWorkerCodeSheetState extends State<_ManualWorkerCodeSheet> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  String? _inlineError;

  @override
  void dispose() {
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _dismissKeyboard() {
    _focusNode.unfocus();
  }

  void _submit() {
    final check = SafeSiteQrParser.validateManualInput(_ctrl.text);
    if (!check.isValid) {
      setState(() => _inlineError = check.error);
      return;
    }
    _focusNode.unfocus();
    Navigator.of(context).pop((value: check.value, isQr: check.isQrPayload));
  }

  void _close() {
    _focusNode.unfocus();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _dismissKeyboard,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, bottomInset + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.keyboard_alt_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      '手動輸入人員編號查詢',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  if (bottomInset > 0)
                    IconButton(
                      key: const Key('manual_sheet_hide_keyboard_btn'),
                      tooltip: '收回鍵盤',
                      icon: const Icon(
                        Icons.keyboard_hide_rounded,
                        size: 20,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: _dismissKeyboard,
                    ),
                  IconButton(
                    tooltip: '關閉',
                    icon: const Icon(Icons.close_rounded, size: 20),
                    onPressed: _close,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                '請輸入人員編號（如 DEMO-W-075）或 SafeSite QR 代碼（如 SAFESITE:v1:DEMO:...），系統將由後端即時查詢資格狀態。',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('manual_worker_code_field'),
                controller: _ctrl,
                focusNode: _focusNode,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onTapOutside: (_) => _dismissKeyboard(),
                decoration: InputDecoration(
                  labelText: '人員編號或 SafeSite 識別碼',
                  hintText: 'DEMO-W-075',
                  errorText: _inlineError,
                  isDense: true,
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? IconButton(
                          tooltip: '清除輸入',
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            setState(() {
                              _ctrl.clear();
                              _inlineError = null;
                            });
                          },
                        )
                      : null,
                ),
                onChanged: (_) {
                  if (_inlineError != null) {
                    setState(() => _inlineError = null);
                  } else {
                    setState(() {});
                  }
                },
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: _close, child: const Text('取消')),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    key: const Key('manual_worker_code_submit_btn'),
                    onPressed: _submit,
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: const Text('查詢資格'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
