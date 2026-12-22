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
