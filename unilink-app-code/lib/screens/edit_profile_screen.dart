import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets/common.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nick = TextEditingController(text: '林野');
  final _birthday = TextEditingController(text: '2005-06-18');
  final _city = TextEditingController(text: '杭州');
  final _school = TextEditingController(text: '中国美院');
  final _major = TextEditingController(text: '视觉传达 · 大三');
  final _bio = TextEditingController(text: '白天拍照，晚上跑步。想认识一些愿意慢慢熟悉的人。');
  final _status = TextEditingController(text: '今晚想沿西湖跑 5 公里，有人一起吗？');
  int _gender = 0;

  @override
  void dispose() {
    _nick.dispose();
    _birthday.dispose();
    _city.dispose();
    _school.dispose();
    _major.dispose();
    _bio.dispose();
    _status.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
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
                  '保存修改',
                  block: true,
                  trailingIcon: 'check-outline',
                  onTap: () {
                    if (_nick.text.trim().isEmpty) {
                      showUniToast(context, '昵称不能为空。');
                      return;
                    }
                    showUniToast(context, '资料已保存，回到会客厅看看。');
                    Navigator.of(context).pushReplacementNamed('/me');
                  },
                ),
              ),
            ),
            const HomeBar(),
          ],
        ),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TopNav(title: '编辑资料', onBack: () => Navigator.of(context).pushReplacementNamed('/me')),
            Row(
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Avatar('野', tone: 'sun', size: 76),
                      Positioned(
                        right: -8,
                        bottom: -8,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => showUniToast(context, '更换头像会在完整版本里展开。'),
                          child: Container(
                            width: 44,
                            height: 44,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.primary,
                              shape: BoxShape.circle,
                              boxShadow: [BoxShadow(color: c.bg, spreadRadius: 3)],
                            ),
                            child: AppIcon('camera-outline', size: 19, color: c.primaryInk),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('林野', style: uiSans(size: 18, weight: FontWeight.w700, color: c.ink, height: 1.4)),
                      const SizedBox(height: 3),
                      Text('换一张你喜欢的头像，不用露脸。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
                    ],
                  ),
                ),
              ],
            ),
            // .edit-avatar-row 的 margin-bottom:16 与 .section-head 的 margin-top:22 折叠为 22px
            const SectionTitle('基本资料'),
            _field(context, '昵称', UniTextField(controller: _nick, hint: '你的昵称', maxLength: 20)),
            const SizedBox(height: 13),
            Text('性别', style: uiSans(size: 13, weight: FontWeight.w600, color: c.ink2, height: 1.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                FilterPill('女', active: _gender == 0, onTap: () => setState(() => _gender = 0)),
                FilterPill('男', active: _gender == 1, onTap: () => setState(() => _gender = 1)),
                FilterPill('不公开', active: _gender == 2, onTap: () => setState(() => _gender = 2)),
              ],
            ),
            const SizedBox(height: 13),
            _field(context, '生日', UniTextField(controller: _birthday, hint: '2005-06-18')),
            const SizedBox(height: 13),
            _field(context, '城市', UniTextField(controller: _city, hint: '杭州')),
            const SizedBox(height: 13),
            _field(context, '学校', UniTextField(controller: _school, hint: '中国美院')),
            const SizedBox(height: 13),
            _field(context, '专业 / 职业', UniTextField(controller: _major, hint: '视觉传达 · 大三')),
            SectionTitle(
              '我的标签',
              trailing: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => showUniToast(context, '调整标签会在完整版本里展开。'),
                child: SizedBox(
                  // .section-link 的 44px 高被 margin: -8px 0 抵消为 28px 行高
                  height: 28,
                  child: Center(child: Text('调整标签', style: uiSans(size: 13, weight: FontWeight.w600, color: c.primarySoftInk, height: 1.4))),
                ),
              ),
            ),
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                UniTag('#夜跑', kind: UniTagKind.solidPrimary, fontSize: 13),
                UniTag('#摄影', fontSize: 13),
                UniTag('#零基础友好', kind: UniTagKind.sun, fontSize: 13),
                UniTag('#Citywalk', fontSize: 13),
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
                const SizedBox(height: 7),
                Text('最多 50 字，一句话就够。', style: uiSans(size: 12, color: c.muted, height: 1.55)),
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
