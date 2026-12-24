DateTime? parseUtcDateTime(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  if (s.isEmpty) return null;
  final hasZone = s.endsWith('Z') || RegExp(r'[+-]\d{2}:\d{2}$').hasMatch(s);
  return DateTime.tryParse(hasZone ? s : '${s}Z')?.toLocal();
}

String _two(int n) => n < 10 ? '0$n' : '$n';

String formatShortDateTime(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  return '${_two(local.month)}-${_two(local.day)} ${_two(local.hour)}:${_two(local.minute)}';
}

String formatRelativeTime(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  final diff = DateTime.now().difference(local);
  if (diff.inSeconds < 60) return '刚刚';
  if (diff.inMinutes < 60) return '${diff.inMinutes} 分钟前';
  if (diff.inHours < 24) return '${diff.inHours} 小时前';
  if (diff.inDays < 7) return '${diff.inDays} 天前';
  return '${_two(local.month)}-${_two(local.day)}';
}

String maskPhone(String? phone) {
  if (phone == null || phone.isEmpty) return '未绑定';
  if (phone.length < 7) return phone;
  return '${phone.substring(0, 3)} **** ${phone.substring(phone.length - 4)}';
}

String avatarInitial(String? name) {
  final s = (name ?? '').trim();
  if (s.isEmpty) return 'U';
  return s.substring(0, 1);
}

String avatarToneForId(int id) {
  const tones = ['cobalt', 'sun', 'coral', 'sage', 'indigo', 'teal', 'rose'];
  return tones[id.abs() % tones.length];
}

String genderLabel(String? gender) {
  return switch (gender) {
    'MALE' => '男',
    'FEMALE' => '女',
    _ => '',
  };
}

int? calcAgeFromBirthday(String? birthday) {
  if (birthday == null || birthday.trim().isEmpty) return null;
  final dt = DateTime.tryParse(birthday.trim());
  if (dt == null) return null;
  final now = DateTime.now();
  var age = now.year - dt.year;
  if (now.month < dt.month || (now.month == dt.month && now.day < dt.day)) {
    age--;
  }
  return age < 0 ? null : age;
}

String formatDateYmd(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)}';
}

String formatDateTimeYmdHm(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  return '${local.year}-${_two(local.month)}-${_two(local.day)} ${_two(local.hour)}:${_two(local.minute)}';
}

String formatMonthDay(DateTime? dt) {
  if (dt == null) return '';
  final local = dt.toLocal();
  return '${local.month} 月 ${local.day} 日';
}

String formatToUtcIso(DateTime dt) {
  final u = dt.toUtc();
  return '${u.year}-${_two(u.month)}-${_two(u.day)}T${_two(u.hour)}:${_two(u.minute)}:${_two(u.second)}Z';
}

