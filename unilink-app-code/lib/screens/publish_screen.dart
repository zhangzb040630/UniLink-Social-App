import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/config/app_config.dart';
import '../core/navigation/route_args.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/post/providers/post_providers.dart';
import '../features/user/models/user_models.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class PublishScreen extends ConsumerStatefulWidget {
  const PublishScreen({super.key});
  @override
  ConsumerState<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends ConsumerState<PublishScreen> {
  final _text = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();

  final List<String> _imageUrls = [];
  List<UserCardModel> _selectedFriends = const [];
  String _visibility = 'PUBLIC'; // PUBLIC | FRIENDS | PARTIAL | PRIVATE
  bool _expire = false;
  bool _uploading = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    final def = DateTime.now().add(const Duration(hours: 24));
    _date.text = formatDateYmd(def);
    _time.text = '${def.hour.toString().padLeft(2, '0')}:${def.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _text.dispose();
    _date.dispose();
    _time.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    if (_uploading || _imageUrls.length >= 9) return;
    final remaining = 9 - _imageUrls.length;
    try {
      final picked = await ImagePicker().pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
      );
      if (picked.isEmpty) return;
      final batch = picked.take(remaining).toList();
      if (picked.length > remaining && mounted) {
        showUniToast(context, '最多上传 9 张图片，已选择前 $remaining 张。');
      }
      setState(() => _uploading = true);
      final userRepo = ref.read(userRepositoryProvider);
      var failCount = 0;
      for (final file in batch) {
        try {
          final bytes = await file.readAsBytes();
          final url = await userRepo.uploadImage(
            scene: 'post',
            bytes: bytes,
            filename: file.name.isNotEmpty ? file.name : 'post.jpg',
          );
          if (url.isNotEmpty && mounted) {
            setState(() => _imageUrls.add(url));
          }
        } catch (_) {
          failCount++;
        }
      }
      if (!mounted) return;
      setState(() => _uploading = false);
      if (failCount > 0) {
        showUniToast(context, '有 $failCount 张图片上传失败，请重试。');
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _uploading = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _uploading = false);
        showUniToast(context, '选择或上传图片失败，请重试。');
      }
    }
  }

  Future<void> _pickPartialFriends() async {
    final result = await Navigator.of(context).pushNamed(
      '/friend-picker',
      arguments: FriendPickerArgs(
        initialSelectedIds: _selectedFriends.map((e) => e.id).toSet(),
      ),
    );
    if (!mounted) return;
    if (result is List<UserCardModel> && result.isNotEmpty) {
      setState(() {
        _selectedFriends = result;
        _visibility = 'PARTIAL';
      });
    }
  }

  Future<void> _pickExpireDate() async {
    final now = DateTime.now();
    final current = _parseExpireDateTime() ?? now.add(const Duration(hours: 24));
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date.text = formatDateYmd(picked));
  }

  Future<void> _pickExpireTime() async {
    final current = _parseExpireDateTime() ?? DateTime.now().add(const Duration(hours: 24));
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _time.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  DateTime? _parseExpireDateTime() {
    final d = _date.text.trim();
    final t = _time.text.trim();
    final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(d);
    final tm = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(t);
    if (dm == null || tm == null) return null;
    final y = int.parse(dm.group(1)!);
    final m = int.parse(dm.group(2)!);
    final day = int.parse(dm.group(3)!);
    final hh = int.parse(tm.group(1)!);
    final mm = int.parse(tm.group(2)!);
    if (m < 1 || m > 12 || day < 1 || day > 31 || hh < 0 || hh > 23 || mm < 0 || mm > 59) return null;
    return DateTime(y, m, day, hh, mm);
  }

  Future<void> _submit() async {
    if (_submitting || _uploading) return;
    final content = _text.text.trim();
    if (content.isEmpty && _imageUrls.isEmpty) {
      showUniToast(context, '文字和图片至少填写一项。');
      return;
    }
    if (_visibility == 'PARTIAL' && _selectedFriends.isEmpty) {
      showUniToast(context, '部分好友可见至少需选择 1 位好友。');
      return;
    }
    String? expiresAtIso;
    if (_expire) {
      final dt = _parseExpireDateTime();
      if (dt == null) {
        showUniToast(context, '过期时间格式请使用 YYYY-MM-DD 和 HH:mm。');
        return;
      }
      if (!dt.isAfter(DateTime.now())) {
        showUniToast(context, '过期时间必须晚于当前时间。');
        return;
      }
      expiresAtIso = formatToUtcIso(dt);
    }

    setState(() => _submitting = true);
    try {
      await ref.read(postRepositoryProvider).createPost(
            content: content,
            imageUrls: _imageUrls,
            visibility: _visibility,
            visibleUserIds: _visibility == 'PARTIAL' ? _selectedFriends.map((e) => e.id).toList() : null,
            expiresAt: expiresAtIso,
          );
      if (!mounted) return;
      showUniToast(context, '已发布，去广场看看吧。');
      final nav = Navigator.of(context);
      if (nav.canPop()) {
        nav.pop(true);
      } else {
        nav.pushReplacementNamed('/plaza');
      }
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '发布失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final friendSummary = _selectedFriends.isEmpty
        ? ''
        : '已选 ${_selectedFriends.length} 位：${_selectedFriends.take(3).map((e) => e.nickname).join('、')}${_selectedFriends.length > 3 ? ' 等' : ''}';

    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(
              title: '说说此刻',
              leadingIcon: 'x-outline',
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text('不用写得漂亮，清楚、真实就好。', style: uiSans(size: 13, color: c.ink2, height: 1.7)),
            ),
            UniCard(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
              child: Column(
                children: [
                  const Align(alignment: Alignment.centerLeft, child: FieldLabel('想说的话')),
                  SizedBox(
                    height: 128,
                    child: TextField(
                      controller: _text,
                      minLines: null,
                      maxLines: null,
                      expands: true,
                      textAlignVertical: TextAlignVertical.top,
                      maxLength: 2000,
                      onChanged: (_) => setState(() {}),
                      style: uiSans(size: 16, color: c.ink, height: 1.78),
                      decoration: InputDecoration(
                        filled: false,
                        counterText: '',
                        border: InputBorder.none,
                        hintText: '此刻想说什么？比如：今晚想去西湖边跑 5 公里，有人一起吗？',
                        hintStyle: uiSans(size: 16, color: c.muted, height: 1.78),
                        contentPadding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(right: 4, top: 2),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text('${_text.text.length} / 2000', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const FieldLabel('照片', hint: '· 选填'),
                const Spacer(),
                Text('${_imageUrls.length} / 9', style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
            const SizedBox(height: 9),
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1,
              children: [
                for (var i = 0; i < _imageUrls.length; i++)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).pushNamed(
                            '/image-viewer',
                            arguments: ImageViewerArgs(imageUrls: _imageUrls, initialIndex: i),
                          ),
                          child: Image.network(
                            AppConfig.resolveMediaUrl(_imageUrls[i]),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => ColoredBox(
                              color: c.surface2,
                              child: Center(child: AppIcon('photo-outline', size: 22, color: c.muted)),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => setState(() => _imageUrls.removeAt(i)),
                            child: SizedBox(
                              width: 40,
                              height: 40,
                              child: Center(
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(color: Color(0x8F0E172B), shape: BoxShape.circle),
                                  child: const AppIcon('x-outline', size: 15, color: Color(0xFFFFF9ED)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_imageUrls.length < 9)
                  GestureDetector(
                    onTap: _uploading ? null : _pickImages,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: c.lineStrong),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_uploading)
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            AppIcon('photo-plus-outline', size: 24, color: c.primary),
                          const SizedBox(height: 4),
                          Text(
                            _uploading ? '上传中…' : '添加照片',
                            style: uiSans(size: 13, weight: FontWeight.w500, color: c.muted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const FieldLabel('谁可以看'),
                const Spacer(),
                Text('随时可以改', style: uiSans(size: 12, color: c.muted, height: 1.5)),
              ],
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill('公开', active: _visibility == 'PUBLIC', onTap: () => setState(() => _visibility = 'PUBLIC')),
                FilterPill('仅好友', active: _visibility == 'FRIENDS', onTap: () => setState(() => _visibility = 'FRIENDS')),
                FilterPill('部分好友', active: _visibility == 'PARTIAL', onTap: _pickPartialFriends),
                FilterPill('私密', active: _visibility == 'PRIVATE', onTap: () => setState(() => _visibility = 'PRIVATE')),
              ],
            ),
            if (_visibility == 'PARTIAL') ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: c.primarySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        friendSummary.isNotEmpty ? friendSummary : '未选择好友',
                        style: uiSans(size: 12, color: c.primarySoftInk, weight: FontWeight.w600),
                      ),
                    ),
                    InkWell(
                      onTap: _pickPartialFriends,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                        child: Text('修改', style: uiSans(size: 12, color: c.primarySoftInk, weight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.line)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('让这条动态过期', style: uiSans(size: 14, weight: FontWeight.w600, color: c.ink, height: 1.5)),
                        const SizedBox(height: 2),
                        Text('到期后只对你自己可见，关系不必一直挂着。', style: uiSans(size: 12, color: c.muted, height: 1.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  GestureDetector(
                    onTap: () => setState(() => _expire = !_expire),
                    child: SizedBox(
                      width: 56,
                      height: 44,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 6,
                            left: 0,
                            right: 0,
                            height: 32,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                color: _expire ? c.primary : c.surface3,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 180),
                            top: 10,
                            left: _expire ? 28 : 4,
                            width: 24,
                            height: 24,
                            child: Container(
                              decoration: BoxDecoration(
                                color: c.surface,
                                shape: BoxShape.circle,
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 3, offset: const Offset(0, 1))],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_expire) ...[
              const SizedBox(height: 9),
              Row(
                children: [
                  Expanded(
                    flex: 115,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('过期日期', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
                            const Spacer(),
                            InkWell(
                              onTap: _pickExpireDate,
                              child: Text('选择', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        UniTextField(controller: _date, hint: 'YYYY-MM-DD'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 85,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('时间', style: uiSans(size: 12, weight: FontWeight.w500, color: c.muted, height: 1.5)),
                            const Spacer(),
                            InkWell(
                              onTap: _pickExpireTime,
                              child: Text('选择', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 7),
                        UniTextField(controller: _time, hint: 'HH:mm'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  flex: 80,
                  child: SizedBox(
                    height: 50,
                    child: UniButton(
                      '取消',
                      kind: UniButtonKind.secondary,
                      block: true,
                      disabled: _submitting,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 120,
                  child: SizedBox(
                    height: 50,
                    child: UniButton(
                      _submitting ? '发布中…' : '发布动态',
                      block: true,
                      disabled: _submitting || _uploading,
                      trailingIcon: _submitting ? null : 'arrow-right-outline',
                      onTap: _submit,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
