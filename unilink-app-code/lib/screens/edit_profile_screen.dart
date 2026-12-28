import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/auth/models/auth_models.dart';
import '../features/auth/providers/session_provider.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/image_cropper_modal.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});
  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _nick = TextEditingController();
  DateTime? _birthday;
  final _city = TextEditingController();
  final _school = TextEditingController();
  final _major = TextEditingController();
  final _bio = TextEditingController();
  final _status = TextEditingController();
  String _gender = 'UNKNOWN';
  List<TagModel> _tags = const [];
  String? _avatarUrl;
  Uint8List? _localAvatarPreviewBytes;
  bool _saving = false;
  bool _uploadingAvatar = false;

  @override
  void initState() {
    super.initState();
    _fillFromUser(ref.read(sessionProvider).user);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final fresh = await ref.read(sessionProvider.notifier).refreshMe();
      if (mounted && fresh != null) {
        setState(() => _fillFromUser(fresh));
      }
    });
  }

  void _fillFromUser(MeUser? user) {
    if (user == null) return;
    final p = user.profile;
    _nick.text = p.nickname;
    final rawBirthday = p.birthday?.trim();
    if (rawBirthday != null && rawBirthday.isNotEmpty) {
      final parsed = DateTime.tryParse(rawBirthday);
      _birthday = parsed == null ? null : DateTime(parsed.year, parsed.month, parsed.day);
    } else {
      _birthday = null;
    }
    _city.text = p.city ?? '';
    _school.text = p.school ?? '';
    _major.text = p.majorOrJob ?? '';
    _bio.text = p.bio ?? '';
    _status.text = p.currentStatus ?? '';
    _gender = p.gender;
    _tags = List.of(p.tags);
    _avatarUrl = p.avatarUrl;
  }

  @override
  void dispose() {
    _nick.dispose();
    _city.dispose();
    _school.dispose();
    _major.dispose();
    _bio.dispose();
    _status.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    if (_uploadingAvatar) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      final validationError = validatePickedImageBytes(bytes);
      if (validationError != null) {
        if (mounted) showUniToast(context, validationError);
        return;
      }
      if (!mounted) return;
      final cropped = await showImageCropperModal(
        context,
        imageBytes: bytes,
        filename: picked.name.isNotEmpty ? picked.name : 'avatar.png',
        aspectRatio: 1.0,
        cropShape: CropShape.round,
        title: '裁剪头像',
        maxOutputDimension: 512,
      );
      if (cropped == null || !mounted) return;
      if (cropped.bytes.length > kMaxUploadImageBytes) {
        showUniToast(context, '图片不能超过 10MB，请换一张再试。');
        return;
      }

      setState(() {
        _localAvatarPreviewBytes = cropped.bytes;
        _uploadingAvatar = true;
      });
      final updated = await ref.read(userRepositoryProvider).uploadAvatar(
            bytes: cropped.bytes,
            filename: cropped.filename,
          );
      ref.read(sessionProvider.notifier).setUser(updated);
      if (!mounted) return;
      setState(() {
        _avatarUrl = updated.profile.avatarUrl;
        _uploadingAvatar = false;
      });
      showUniToast(context, '头像已更新。');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _localAvatarPreviewBytes = null;
          _uploadingAvatar = false;
        });
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _localAvatarPreviewBytes = null;
          _uploadingAvatar = false;
        });
        showUniToast(context, '上传头像失败，请重试。');
      }
    }
  }

  Future<void> _pickBirthday() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await pickUniDate(
      context,
      initialDate: _birthday ?? DateTime(2000, 1, 1),
      firstDate: DateTime(1900, 1, 1),
      lastDate: today,
    );
    if (picked == null || !mounted) return;
    setState(() => _birthday = picked);
  }

  Future<void> _openTagEditor() async {
    List<TagModel> allTags;
    try {
      allTags = await ref.read(authRepositoryProvider).listTags();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
      return;
    }
    if (!mounted) return;

    await showUniSheet(
      context,
      _TagEditSheet(
        allTags: allTags,
        initialSelectedIds: _tags.map((t) => t.id).toSet(),
        onSave: (tagIds, customTags) async {
          final updated = await ref.read(userRepositoryProvider).updateTags(
                tagIds: tagIds,
                customTags: customTags,
              );
          ref.read(sessionProvider.notifier).setUser(updated);
          if (mounted) {
            setState(() => _tags = List.of(updated.profile.tags));
            showUniToast(context, '标签已更新。');
          }
        },
      ),
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_nick.text.trim().isEmpty) {
      showUniToast(context, '昵称不能为空。');
      return;
    }
    final birthday = _birthday == null ? null : formatDateYmd(_birthday);
    setState(() => _saving = true);
    try {
      final updated = await ref.read(userRepositoryProvider).updateProfile(
            nickname: _nick.text.trim(),
            gender: _gender,
            birthday: birthday,
            city: _city.text,
            school: _school.text,
            majorOrJob: _major.text,
            bio: _bio.text,
            currentStatus: _status.text,
          );
      ref.read(sessionProvider.notifier).setUser(updated);
      if (!mounted) return;
      showUniToast(context, '资料已保存。');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '保存失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final user = ref.watch(sessionProvider).user;
    final displayName = _nick.text.trim().isNotEmpty ? _nick.text.trim() : (user?.displayName ?? 'U');
    return UniScaffold(
      homeBar: false,
      bottom: Container(
        decoration: BoxDecoration(color: c.bg, border: Border(top: BorderSide(color: c.line))),
        padding: const EdgeInsets.only(top: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                height: 50,
                child: UniButton(
                  _saving ? '正在保存…' : '保存修改',
                  block: true,
                  disabled: _saving,
                  trailingIcon: _saving ? null : 'check-outline',
                  onTap: _save,
                ),
              ),
            ),
            const UniBottomSafeGap(),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '编辑资料', onBack: () => Navigator.of(context).maybePop()),
            Row(
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (_localAvatarPreviewBytes != null)
                        ClipOval(
                          child: Image.memory(
                            _localAvatarPreviewBytes!,
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        )
                      else
                        Avatar(
                          avatarInitial(displayName),
                          tone: user == null ? 'sun' : avatarToneForId(user.id),
                          size: 76,
                          imageUrl: _avatarUrl,
                        ),
                      Positioned(
                        right: -8,
                        bottom: -8,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: _pickAvatar,
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: c.bg, spreadRadius: 3)],
                            ),
                            child: _uploadingAvatar
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: c.primaryInk),
                                  )
                                : AppIcon('camera-outline', size: 19, color: c.primaryInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Text(displayName, style: uiSans(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.4)),
                ),
              ],
            ),
            const SectionTitle('基本资料'),
            _field(context, '昵称', UniTextField(controller: _nick, hint: '你的昵称', maxLength: 20)),
            const SizedBox(height: 13),
            const FieldLabel('性别'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterPill('女', active: _gender == 'FEMALE', onTap: () => setState(() => _gender = 'FEMALE')),
                FilterPill('男', active: _gender == 'MALE', onTap: () => setState(() => _gender = 'MALE')),
                FilterPill('不公开', active: _gender == 'UNKNOWN', onTap: () => setState(() => _gender = 'UNKNOWN')),
              ],
            ),
            const SizedBox(height: 13),
            _field(
              context,
              '生日',
              UniDateTimePickerField(
                value: _birthday,
                dateOnly: true,
                hint: '请选择生日（选填）',
                onTap: _pickBirthday,
                onClear: () => setState(() => _birthday = null),
              ),
            ),
            const SizedBox(height: 13),
            _field(context, '城市', UniTextField(controller: _city, hint: '你所在的城市')),
            const SizedBox(height: 13),
            _field(context, '学校', UniTextField(controller: _school, hint: '学校名称（选填）')),
            const SizedBox(height: 13),
            _field(context, '专业 / 职业', UniTextField(controller: _major, hint: '例如：视觉传达 · 大三')),
            SectionTitle(
              '我的标签',
              trailing: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _openTagEditor,
                child: SizedBox(
                  height: 28,
                  child: Center(
                    child: Text('调整标签', style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4)),
                  ),
                ),
              ),
            ),
            if (_tags.isEmpty)
              Text('暂未设置标签，点击右上角「调整标签」。', style: uiSans(size: 13, color: c.muted, height: 1.5))
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var i = 0; i < _tags.length; i++)
                    UniTag(
                      '#${_tags[i].name}',
                      kind: i == 0
                          ? UniTagKind.solidPrimary
                          : i == 2
                              ? UniTagKind.sun
                              : UniTagKind.neutral,
                      fontSize: 13,
                    ),
                ],
              ),
            const SizedBox(height: 16),
            const SectionTitle('说给自己听'),
            _field(
              context,
              '个性签名',
              SizedBox(
                height: 104,
                child: UniTextField(controller: _bio, hint: '写一点关于你的小事。', expands: true, maxLength: 100),
              ),
            ),
            const SizedBox(height: 13),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const FieldLabel('当前状态'),
                const SizedBox(height: 7),
                UniTextField(controller: _status, hint: '今晚想沿西湖跑 5 公里，有人一起吗？', maxLength: 50),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(BuildContext context, String label, Widget field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label),
        const SizedBox(height: 7),
        field,
      ],
    );
  }
}

class _TagEditSheet extends StatefulWidget {
  final List<TagModel> allTags;
  final Set<int> initialSelectedIds;
  final Future<void> Function(List<int> tagIds, List<String> customTags) onSave;

  const _TagEditSheet({
    required this.allTags,
    required this.initialSelectedIds,
    required this.onSave,
  });

  @override
  State<_TagEditSheet> createState() => _TagEditSheetState();
}

class _TagEditSheetState extends State<_TagEditSheet> {
  late final Set<int> _selectedIds;
  final List<String> _customTags = [];
  late final TextEditingController _customCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedIds = Set.of(widget.initialSelectedIds);
    _customCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final totalSelected = _selectedIds.length + _customTags.length;
    if (totalSelected < 3 || totalSelected > 15) {
      showUniToast(context, '请保留 3–15 个标签。');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await widget.onSave(_selectedIds.toList(), _customTags);
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUniToast(context, '保存失败，请重试。');
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSelected = _selectedIds.length + _customTags.length;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            UniSheetHeader(
              title: '调整兴趣标签',
              subtitle: '选择 3–15 个标签（当前 $totalSelected / 15）',
              onClose: () => Navigator.of(context).pop(),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in widget.allTags)
                  FilterPill(
                    tag.name,
                    selectable: true,
                    active: _selectedIds.contains(tag.id),
                    onTap: () => setState(() {
                      if (_selectedIds.contains(tag.id)) {
                        _selectedIds.remove(tag.id);
                      } else if (totalSelected < 15) {
                        _selectedIds.add(tag.id);
                      } else {
                        showUniToast(context, '最多选择 15 个标签。');
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: UniTextField(
                    controller: _customCtrl,
                    hint: '新增自定义标签（2–10 字）',
                    maxLength: 10,
                  ),
                ),
                const SizedBox(width: 8),
                UniButton(
                  '添加',
                  kind: UniButtonKind.secondary,
                  onTap: () {
                    final name = _customCtrl.text.trim();
                    if (name.length < 2 || name.length > 10) {
                      showUniToast(context, '自定义标签需为 2–10 个字。');
                      return;
                    }
                    if (totalSelected >= 15) {
                      showUniToast(context, '最多选择 15 个标签。');
                      return;
                    }
                    final exists = widget.allTags.where((t) => t.name == name).firstOrNull;
                    setState(() {
                      if (exists != null) {
                        _selectedIds.add(exists.id);
                      } else if (!_customTags.contains(name)) {
                        _customTags.add(name);
                      }
                      _customCtrl.clear();
                    });
                  },
                ),
              ],
            ),
            if (_customTags.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final name in _customTags)
                    FilterPill(
                      '$name ×',
                      selectable: true,
                      active: true,
                      onTap: () => setState(() => _customTags.remove(name)),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            UniButton(
              _saving ? '正在保存…' : '保存标签',
              block: true,
              disabled: _saving,
              onTap: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
