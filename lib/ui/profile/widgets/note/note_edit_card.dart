import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';

import 'note_service_selector.dart';

/// 特別要望・フィードバックの新規作成／編集カード（同幅直下展開セレクタ＆未保存変更の破棄確認対応）
class NoteEditCard extends StatefulWidget {
  final String sectionLabel;
  final bool hasServiceSelector;
  final Map<String, Map<String, dynamic>> inventoryMap;
  final String initialService;
  final String initialContent;
  final String hintText;
  final Color accentColor;
  final bool enableAutoFocus;
  final VoidCallback onCancel;
  final void Function(String? service, String content) onSave;

  const NoteEditCard({
    super.key,
    required this.sectionLabel,
    required this.hasServiceSelector,
    required this.inventoryMap,
    required this.initialService,
    required this.initialContent,
    required this.hintText,
    required this.accentColor,
    this.enableAutoFocus = true,
    required this.onCancel,
    required this.onSave,
  });

  @override
  State<NoteEditCard> createState() => _NoteEditCardState();
}

class _NoteEditCardState extends State<NoteEditCard> {
  static const double _cardRadius = 14.0;
  static const Duration _focusDelay = Duration(milliseconds: 320);

  late String _selectedService;
  late final TextEditingController _textController;
  final FocusNode _textFocusNode = FocusNode();
  Timer? _focusTimer;

  bool get _hasUnsavedChanges {
    final String currentText = _textController.text.trim();
    final String baseText = widget.initialContent.trim();
    if (currentText != baseText) return true;
    if (widget.initialContent.isNotEmpty &&
        widget.hasServiceSelector &&
        _selectedService != widget.initialService) {
      return true;
    }
    return false;
  }

  @override
  void initState() {
    super.initState();
    _selectedService = widget.initialService;
    _textController = TextEditingController(text: widget.initialContent);
    if (widget.enableAutoFocus) {
      _schedulePostAnimationFocus();
    }
  }

  @override
  void didUpdateWidget(covariant NoteEditCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enableAutoFocus) {
      _focusTimer?.cancel();
      if (_textFocusNode.hasFocus) {
        _textFocusNode.unfocus();
      }
    } else if (!oldWidget.enableAutoFocus && widget.enableAutoFocus) {
      _schedulePostAnimationFocus();
    }
  }

  @override
  void dispose() {
    _focusTimer?.cancel();
    _textFocusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _schedulePostAnimationFocus() {
    _focusTimer?.cancel();
    _focusTimer = Timer(_focusDelay, () {
      if (mounted && widget.enableAutoFocus && !_textFocusNode.hasFocus) {
        _textFocusNode.requestFocus();
      }
    });
  }

  Future<void> _handleCancel() async {
    _focusTimer?.cancel();
    _textFocusNode.unfocus();

    if (!_hasUnsavedChanges) {
      widget.onCancel();
      return;
    }

    final bool confirmed = await AppAlertPrompts.confirmDiscardNoteEdit(
      context,
      sectionLabel: widget.sectionLabel,
    );
    if (confirmed && mounted) {
      widget.onCancel();
    }
  }

  void _handleSave() {
    _focusTimer?.cancel();
    _textFocusNode.unfocus();
    widget.onSave(
      widget.hasServiceSelector ? _selectedService : null,
      _textController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String headerTitle = widget.initialContent.isEmpty
        ? '${widget.sectionLabel}の新規追加'
        : '${widget.sectionLabel}の編集';

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.cardBg,
          borderRadius: BorderRadius.circular(_cardRadius),
          border: Border.all(color: widget.accentColor, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.edit_note, color: widget.accentColor, size: 20),
                const SizedBox(width: 6),
                Text(
                  headerTitle,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: widget.accentColor,
                    fontSize: AppStyles.fontBody,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (widget.hasServiceSelector) ...[
              NoteServiceSelector(
                selectedService: _selectedService,
                inventoryMap: widget.inventoryMap,
                accentColor: widget.accentColor,
                onBeforeOpen: () {
                  _focusTimer?.cancel();
                  _textFocusNode.unfocus();
                },
                onChanged: (val) => setState(() => _selectedService = val),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _textController,
              focusNode: _textFocusNode,
              maxLines: widget.hasServiceSelector ? 2 : 3,
              decoration: InputDecoration(
                hintText: widget.hintText,
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _handleCancel,
                  child: const Text('キャンセル'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _handleSave,
                  style: FilledButton.styleFrom(
                    backgroundColor: widget.accentColor,
                  ),
                  child: const Text('保存する'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}