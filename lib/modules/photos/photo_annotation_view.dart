import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../app/theme/app_colors.dart';
import 'widgets/safesite_photo_image.dart';

enum AnnotationTool {
  arrow('箭頭', Icons.north_east_rounded),
  circle('圓圈', Icons.radio_button_unchecked_rounded),
  text('文字', Icons.title_rounded);

  final String label;
  final IconData icon;
  const AnnotationTool(this.label, this.icon);
}

class _AnnotationShape {
  final AnnotationTool tool;
  final Offset start;
  final Offset end;
  final Color color;
  final String? text;

  const _AnnotationShape({
    required this.tool,
    required this.start,
    required this.end,
    required this.color,
    this.text,
  });
}

/// Interactive site photo annotation view supporting arrows, circles, and text.
/// Returns rendered annotated image bytes as a SEPARATE derivative — never modifies the original file.
class PhotoAnnotationView extends StatefulWidget {
  final String sourceImagePath;
  final bool isAssetImage;

  const PhotoAnnotationView({
    super.key,
    required this.sourceImagePath,
    required this.isAssetImage,
  });

  @override
  State<PhotoAnnotationView> createState() => _PhotoAnnotationViewState();
}

class _PhotoAnnotationViewState extends State<PhotoAnnotationView> {
  final GlobalKey _repaintKey = GlobalKey();
  final List<_AnnotationShape> _shapes = [];

  AnnotationTool _tool = AnnotationTool.arrow;
  Color _activeColor = const Color(0xFFDC2626);
  Offset? _dragStart;
  Offset? _dragCurrent;
  bool _isExporting = false;

  static const List<Color> _palette = [
    Color(0xFFDC2626), // Red (defect/hazard)
    Color(0xFFD97706), // Amber (warning)
    Color(0xFF0F766E), // SafeSite teal
    Color(0xFF2563EB), // Blue
  ];

  Future<void> _addTextAt(Offset pos) async {
    final textCtrl = TextEditingController();
    final entered = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新增現場標註文字'),
        content: TextField(
          controller: textCtrl,
          autofocus: true,
          maxLength: 30,
          decoration: const InputDecoration(hintText: '例如：護欄缺漏、開口未固定'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(textCtrl.text.trim()),
            child: const Text('加入'),
          ),
        ],
      ),
    );
    textCtrl.dispose();
    if (entered != null && entered.isNotEmpty && mounted) {
      setState(() {
        _shapes.add(
          _AnnotationShape(
            tool: AnnotationTool.text,
            start: pos,
            end: pos,
            color: _activeColor,
            text: entered,
          ),
        );
      });
    }
  }

  Future<void> _saveAnnotatedDerivative() async {
    if (_shapes.isEmpty) {
      Navigator.of(context).pop<Uint8List?>(null);
      return;
    }
    setState(() => _isExporting = true);
    try {
      final boundary =
          _repaintKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData != null && mounted) {
        Navigator.of(context).pop<Uint8List>(byteData.buffer.asUint8List());
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text('照片標註（原圖將獨立保留）'),
        actions: [
          IconButton(
            tooltip: '復原上一筆',
            icon: const Icon(Icons.undo_rounded),
            onPressed: _shapes.isEmpty
                ? null
                : () => setState(() => _shapes.removeLast()),
          ),
          IconButton(
            tooltip: '清除全部標註',
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: _shapes.isEmpty
                ? null
                : () => setState(() => _shapes.clear()),
          ),
          TextButton(
            onPressed: _isExporting ? null : _saveAnnotatedDerivative,
            child: const Text(
              '完成',
              style: TextStyle(
                color: Color(0xFF5EEAD4),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                _tool == AnnotationTool.text
                    ? '點擊照片位置輸入文字標註（原始照片不會被覆蓋）'
                    : '在照片上拖曳繪製${_tool.label}標註（原始照片不會被覆蓋）',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: RepaintBoundary(
                    key: _repaintKey,
                    child: GestureDetector(
                      onTapUp: (details) {
                        if (_tool == AnnotationTool.text) {
                          _addTextAt(details.localPosition);
                        }
                      },
                      onPanStart: (details) {
                        if (_tool == AnnotationTool.text) return;
                        setState(() {
                          _dragStart = details.localPosition;
                          _dragCurrent = details.localPosition;
                        });
                      },
                      onPanUpdate: (details) {
                        if (_tool == AnnotationTool.text) return;
                        setState(() => _dragCurrent = details.localPosition);
                      },
                      onPanEnd: (_) {
                        if (_tool == AnnotationTool.text) return;
                        if (_dragStart != null && _dragCurrent != null) {
                          final distance =
                              (_dragCurrent! - _dragStart!).distance;
                          if (distance > 10) {
                            setState(() {
                              _shapes.add(
                                _AnnotationShape(
                                  tool: _tool,
                                  start: _dragStart!,
                                  end: _dragCurrent!,
                                  color: _activeColor,
                                ),
                              );
                            });
                          }
                        }
                        setState(() {
                          _dragStart = null;
                          _dragCurrent = null;
                        });
                      },
                      child: Stack(
                        fit: StackFit.loose,
                        children: [
                          SafeSitePhotoImage(
                            imagePath: widget.sourceImagePath,
                            isAssetImage: widget.isAssetImage,
                            fit: BoxFit.contain,
                          ),
                          Positioned.fill(
                            child: CustomPaint(
                              painter: _AnnotationPainter(
                                shapes: _shapes,
                                previewShape:
                                    (_dragStart != null && _dragCurrent != null)
                                    ? _AnnotationShape(
                                        tool: _tool,
                                        start: _dragStart!,
                                        end: _dragCurrent!,
                                        color: _activeColor,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Container(
              color: AppColors.navy,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: AnnotationTool.values.map((tool) {
                      final selected = tool == _tool;
                      return ChoiceChip(
                        avatar: Icon(
                          tool.icon,
                          size: 16,
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                        label: Text(tool.label),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        labelStyle: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        onSelected: (_) => setState(() => _tool = tool),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _palette.map((c) {
                      final active = c == _activeColor;
                      return GestureDetector(
                        onTap: () => setState(() => _activeColor = c),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 8),
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: active ? Colors.white : Colors.white24,
                              width: active ? 3 : 1.5,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnnotationPainter extends CustomPainter {
  final List<_AnnotationShape> shapes;
  final _AnnotationShape? previewShape;

  const _AnnotationPainter({required this.shapes, this.previewShape});

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in shapes) {
      _drawShape(canvas, s);
    }
    if (previewShape != null) {
      _drawShape(canvas, previewShape!);
    }
  }

  void _drawShape(Canvas canvas, _AnnotationShape s) {
    final paint = Paint()
      ..color = s.color
      ..strokeWidth = 3.6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    switch (s.tool) {
      case AnnotationTool.arrow:
        canvas.drawLine(s.start, s.end, paint);
        final angle = math.atan2(s.end.dy - s.start.dy, s.end.dx - s.start.dx);
        const headLen = 18.0;
        const headAngle = 0.52;
        final p1 = Offset(
          s.end.dx - headLen * math.cos(angle - headAngle),
          s.end.dy - headLen * math.sin(angle - headAngle),
        );
        final p2 = Offset(
          s.end.dx - headLen * math.cos(angle + headAngle),
          s.end.dy - headLen * math.sin(angle + headAngle),
        );
        canvas.drawLine(s.end, p1, paint);
        canvas.drawLine(s.end, p2, paint);
        break;
      case AnnotationTool.circle:
        final rect = Rect.fromPoints(s.start, s.end);
        canvas.drawOval(rect, paint);
        break;
      case AnnotationTool.text:
        final label = s.text ?? '';
        if (label.isEmpty) return;
        final tp = TextPainter(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final bgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            s.start.dx - 8,
            s.start.dy - tp.height / 2 - 4,
            tp.width + 16,
            tp.height + 8,
          ),
          const Radius.circular(6),
        );
        canvas.drawRRect(
          bgRect,
          Paint()..color = s.color.withValues(alpha: 0.92),
        );
        tp.paint(canvas, Offset(s.start.dx, s.start.dy - tp.height / 2));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AnnotationPainter oldDelegate) => true;
}
