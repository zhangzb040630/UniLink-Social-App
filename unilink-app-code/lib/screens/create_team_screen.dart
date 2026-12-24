import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../core/config/app_config.dart';
import '../core/network/api_exception.dart';
import '../core/utils/format_utils.dart';
import '../features/team/providers/team_providers.dart';
import '../features/user/providers/user_providers.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CreateTeamScreen extends ConsumerStatefulWidget {
  const CreateTeamScreen({super.key});
  @override
  ConsumerState<CreateTeamScreen> createState() => _CreateTeamScreenState();
}

class _CreateTeamScreenState extends ConsumerState<CreateTeamScreen> {
  final _title = TextEditingController();
  final _desc = TextEditingController();
  final _date = TextEditingController();
  final _time = TextEditingController();
  final _place = TextEditingController();
  final _limit = TextEditingController();
  final _question = TextEditingController();
  final _password = TextEditingController();

  String _visibility = 'PUBLIC'; // PUBLIC | PRIVATE
  String _joinType = 'OPEN'; // OPEN | APPROVAL | PASSWORD
  String? _coverUrl;
  bool _obscurePassword = true;
  bool _uploadingCover = false;
  bool _submitting = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _date.dispose();
    _time.dispose();
    _place.dispose();
    _limit.dispose();
    _question.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _pickCover() async {
    if (_uploadingCover) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      setState(() => _uploadingCover = true);
      final bytes = await picked.readAsBytes();
      final url = await ref.read(userRepositoryProvider).uploadImage(
            scene: 'team-cover',
            bytes: bytes,
            filename: picked.name.isNotEmpty ? picked.name : 'cover.jpg',
          );
      if (!mounted) return;
      setState(() {
        _coverUrl = url.isNotEmpty ? url : _coverUrl;
        _uploadingCover = false;
      });
      showUniToast(context, '封面已上传。');
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _uploadingCover = false);
        showUniToast(context, e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _uploadingCover = false);
        showUniToast(context, '封面上传失败，请重试。');
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null || !mounted) return;
    setState(() => _date.text = formatDateYmd(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _time.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    });
  }

  String? _buildEventTimeIso() {
    final d = _date.text.trim();
    final t = _time.text.trim();
    if (d.isEmpty && t.isEmpty) return null;
    if (d.isEmpty) {
      showUniToast(context, '请先填写活动日期（YYYY-MM-DD）。');
      return '';
    }
    final dm = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(d);
    if (dm == null) {
      showUniToast(context, '活动日期格式请使用 YYYY-MM-DD。');
      return '';
    }
    var hh = 9;
    var mm = 0;
    if (t.isNotEmpty) {
      final tm = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(t);
      if (tm == null) {
        showUniToast(context, '活动时间格式请使用 HH:mm。');
        return '';
      }
      hh = int.parse(tm.group(1)!);
      mm = int.parse(tm.group(2)!);
      if (hh < 0 || hh > 23 || mm < 0 || mm > 59) {
        showUniToast(context, '请输入合法的活动时间。');
        return '';
      }
    }
    final dt = DateTime(
      int.parse(dm.group(1)!),
      int.parse(dm.group(2)!),
      int.parse(dm.group(3)!),
      hh,
      mm,
    );
    return formatToUtcIso(dt);
  }

  Future<void> _submit() async {
    if (_submitting || _uploadingCover) return;
    final title = _title.text.trim();
    if (title.isEmpty || title.length > 30) {
      showUniToast(context, '队伍名称需为 1–30 个字。');
      return;
    }
    final eventTimeIso = _buildEventTimeIso();
    if (eventTimeIso == '') return;

    int? maxMembers;
    final limitRaw = _limit.text.trim();
    if (limitRaw.isNotEmpty) {
      final n = int.tryParse(limitRaw);
      if (n == null || n < 2 || n > 500) {
        showUniToast(context, '人数上限需要在 2–500 之间。');
        return;
      }
      maxMembers = n;
    }

    if (_joinType == 'APPROVAL' && _question.text.trim().isEmpty) {
      showUniToast(context, '答题审核需要填写一个入队问题。');
      return;
    }
    if (_joinType == 'PASSWORD') {
      final pwd = _password.text;
      if (pwd.length < 6 || pwd.length > 20) {
        showUniToast(context, '队伍密码需要 6–20 位。');
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      await ref.read(teamRepositoryProvider).createTeam(
            title: title,
            description: _desc.text,
            coverUrl: _coverUrl,
            eventTime: eventTimeIso,
            location: _place.text,
            visibility: _visibility,
            joinType: _joinType,
            joinQuestion: _joinType == 'APPROVAL' ? _question.text : null,
            password: _joinType == 'PASSWORD' ? _password.text : null,
            maxMembers: maxMembers,
          );
      if (!mounted) return;
      showUniToast(context, '小局已发起，等大家来举手。');
      final nav = Navigator.of(context);
      if (nav.canPop()) {
        nav.pop(true);
      } else {
        nav.pushReplacementNamed('/teams');
      }
    } on ApiException catch (e) {
      if (mounted) showUniToast(context, e.message);
    } catch (_) {
      if (mounted) showUniToast(context, '创建失败，请稍后重试。');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return UniScaffold(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '发起一个小局', onBack: () => Navigator.of(context).maybePop()),
            Padding(
              padding: const EdgeInsets.only(bottom: 13),
              child: Text('不用很正式，把「做什么、什么时候、在哪」写清楚就好。', style: uiSans(size: 14, color: c.ink2, height: 1.7)),
            ),
            _cover(context),
            const SizedBox(height: 15),
            _field(context, '队伍名称', UniTextField(controller: _title, hint: '给这个小局起个名字', maxLength: 30)),
            const SizedBox(height: 14),
            _field(
              context,
              '一句描述',
              SizedBox(
                height: 104,
                child: UniTextField(controller: _desc, hint: '说清楚想做什么、适合什么样的人（选填）。', expands: true, maxLength: 500),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const FieldLabel('活动日期', hint: '· 选填'),
                          const Spacer(),
                          InkWell(
                            onTap: _pickDate,
                            child: Text('选择', style: uiSans(size: 12, weight: FontWeight.w600, color: c.primarySoftInk)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      UniTextField(controller: _date, hint: 'YYYY-MM-DD'),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const FieldLabel('时间', hint: '· 选填'),
                          const Spacer(),
                          InkWell(
                            onTap: _pickTime,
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
            const SizedBox(height: 14),
            _field(context, '在哪里集合', UniTextField(controller: _place, hint: '写一个大家好找的地方（选填）', maxLength: 100)),
            const SizedBox(height: 14),
            Text('谁可以看见', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterPill('公开', active: _visibility == 'PUBLIC', onTap: () => setState(() => _visibility = 'PUBLIC')),
                FilterPill('私密', active: _visibility == 'PRIVATE', onTap: () => setState(() => _visibility = 'PRIVATE')),
              ],
            ),
            const SizedBox(height: 14),
            Text('怎么加入', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill('自由加入', active: _joinType == 'OPEN', onTap: () => setState(() => _joinType = 'OPEN')),
                FilterPill('答题审核', active: _joinType == 'APPROVAL', onTap: () => setState(() => _joinType = 'APPROVAL')),
                FilterPill('密码加入', active: _joinType == 'PASSWORD', onTap: () => setState(() => _joinType = 'PASSWORD')),
              ],
            ),
            if (_joinType == 'APPROVAL') ...[
              const SizedBox(height: 12),
              _field(
                context,
                '入队问题',
                UniTextField(controller: _question, hint: '比如：你平时常参加这类活动吗？', maxLength: 100),
              ),
            ] else if (_joinType == 'PASSWORD') ...[
              const SizedBox(height: 12),
              _field(
                context,
                '队伍密码',
                UniTextField(
                  controller: _password,
                  hint: '设置 6–20 位密码',
                  obscureText: _obscurePassword,
                  maxLength: 20,
                  suffix: IconButton(
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    icon: AppIcon(_obscurePassword ? 'eye-outline' : 'eye-off-outline', size: 20, color: c.muted),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: 170,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _field(
                    context,
                    '人数上限',
                    UniTextField(controller: _limit, hint: '不填则不限', keyboardType: TextInputType.number, maxLength: 3),
                  ),
                  const SizedBox(height: 7),
                  Text('2–500 人，留空表示不限人数。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                ],
              ),
            ),
            const SizedBox(height: 21),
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
                      _submitting ? '发起中…' : '发起这个小局',
                      block: true,
                      disabled: _submitting || _uploadingCover,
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

  Widget _field(BuildContext context, String label, Widget field, {String? hint}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FieldLabel(label, hint: hint),
        const SizedBox(height: 7),
        field,
      ],
    );
  }

  Widget _cover(BuildContext context) {
    final c = context.c;
    final resolved = AppConfig.resolveMediaUrl(_coverUrl);
    return SizedBox(
      height: 132,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (resolved.isNotEmpty)
              Image.network(
                resolved,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _defaultCoverBg(c),
              )
            else
              _defaultCoverBg(c),
            if (resolved.isEmpty) ...[
              Positioned(
                top: 15,
                left: 16,
                child: Text('NEW TEAM · UNILINK', style: uiSans(size: 12, weight: FontWeight.w700, color: const Color(0xFFFFF9ED), height: 1.5, letterSpacing: 1.2)),
              ),
              Positioned(
                left: 16,
                bottom: 14,
                child: Text('一起\n去走走？', style: uiSerif(size: 28, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1.15, letterSpacing: -0.56)),
              ),
            ],
            Positioned(
              top: 9,
              right: 9,
              child: InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: _uploadingCover ? null : _pickCover,
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0x5A17223B),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_uploadingCover)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFFFF9ED)),
                        )
                      else
                        const AppIcon('camera-outline', size: 17, color: Color(0xFFFFF9ED)),
                      const SizedBox(width: 5),
                      Text(
                        _uploadingCover ? '上传中…' : '换一张',
                        style: uiSans(size: 12, weight: FontWeight.w600, color: const Color(0xFFFFF9ED), height: 1.4),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _defaultCoverBg(UniColors c) {
    return Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF2F5D50), Color(0xFF4D806B), Color(0xFFE2AA51)],
                stops: [0, 0.55, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: -40,
          right: -24,
          child: Container(
            width: 142,
            height: 142,
            decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.88), shape: BoxShape.circle),
          ),
        ),
        Positioned(
          left: -38,
          bottom: -92,
          child: Transform.rotate(
            angle: -8 * math.pi / 180,
            child: Container(
              width: 280,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.17), width: 20),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
