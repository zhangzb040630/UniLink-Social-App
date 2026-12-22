import 'package:flutter/material.dart';
import '../theme.dart';
import 'common.dart';

class SavedThumb extends StatelessWidget {
  final String label, kind;
  const SavedThumb(this.label, {super.key, this.kind = 'walk'});
  @override
  Widget build(BuildContext context) {
    List<Color> colors = const [Color(0xFF3E7F70), Color(0xFFB7C6A0)];
    if (kind == 'run') colors = const [Color(0xFF223F9B), Color(0xFF4F78F0)];
    if (kind == 'market') colors = const [Color(0xFF2F5D50), Color(0xFFD4A14F)];
    return Container(
      width: 64,
      height: 64,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
      ),
      child: Text(
        label,
        style: uiSerif(size: 24, weight: FontWeight.w800, color: const Color(0xFFFFF9ED), height: 1),
      ),
    );
  }
}

class SavedTeamCard extends StatelessWidget {
  final String thumb, kind, title, meta;
  final List<Widget> tags;
  final Widget? trailing;
  final VoidCallback? onTap;
  const SavedTeamCard({
    super.key,
    required this.thumb,
    this.kind = 'walk',
    required this.title,
    required this.meta,
    this.tags = const [],
    this.trailing,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final content = UniCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SavedThumb(thumb, kind: kind),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: uiSerif(size: 18, weight: FontWeight.w800, color: c.ink, height: 1.4, letterSpacing: -0.36)),
                const SizedBox(height: 3),
                Text(meta, style: uiSans(size: 12, color: c.muted, height: 1.55)),
                if (tags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: tags),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
    if (onTap == null) return content;
    return GestureDetector(onTap: onTap, child: content);
  }
}

class SavedPostCard extends StatelessWidget {
  final String avatar, tone, name, sub, text, source, removeLabel, removeIcon;
  final String? avatarUrl;
  final bool savedStyle;
  final VoidCallback? onRemove;
  final VoidCallback? onOpen;
  const SavedPostCard({
    super.key,
    required this.avatar,
    required this.tone,
    this.avatarUrl,
    required this.name,
    required this.sub,
    required this.text,
    this.source = '2 小时前 · 动态',
    this.removeLabel = '已赞',
    this.removeIcon = 'heart-filled',
    this.savedStyle = false,
    this.onRemove,
    this.onOpen,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = savedStyle ? c.primarySoftInk : c.coralInk;
    return UniCard(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Avatar(avatar, tone: tone, size: 34, imageUrl: avatarUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: uiSerif(size: 20, weight: FontWeight.w800, color: c.ink, height: 1.35, letterSpacing: -0.4)),
                    const SizedBox(height: 2),
                    Text(sub, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                  ],
                ),
              ),
              Material(
                color: savedStyle ? Colors.transparent : c.coralSoft,
                shape: StadiumBorder(side: BorderSide(color: savedStyle ? c.primarySoftInk : Colors.transparent)),
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: onRemove,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: EdgeInsets.symmetric(horizontal: savedStyle ? 4 : 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AppIcon(removeIcon, size: 16, color: fg),
                        const SizedBox(width: 5),
                        Text(removeLabel, style: uiSans(size: 12, weight: FontWeight.w600, color: fg, height: 1.4)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(text, style: uiSans(size: 16, color: c.ink, height: 1.7)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Text(source, style: uiSans(size: 12, color: c.muted, height: 1.5))),
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onOpen,
                child: SizedBox(
                  height: 28,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('看看这条动态', style: uiSans(size: 13, weight: FontWeight.w700, color: c.primarySoftInk, height: 1.4)),
                        AppIcon('chevron-right-outline', size: 16, color: c.primarySoftInk),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class SavedRemove extends StatelessWidget {
  final String label;
  final String icon;
  final bool savedStyle;
  final VoidCallback? onTap;
  const SavedRemove({
    super.key,
    required this.label,
    this.icon = 'heart-filled',
    this.savedStyle = false,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = savedStyle ? c.primarySoftInk : c.coralInk;
    return Material(
      color: savedStyle ? Colors.transparent : c.coralSoft,
      shape: StadiumBorder(side: BorderSide(color: savedStyle ? c.primarySoftInk : Colors.transparent)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: EdgeInsets.symmetric(horizontal: savedStyle ? 4 : 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, size: 16, color: fg),
              const SizedBox(width: 5),
              Text(label, style: uiSans(size: 12, weight: FontWeight.w600, color: fg, height: 1.4)),
            ],
          ),
        ),
      ),
    );
  }
}
