import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/config/app_config.dart';
import '../core/utils/format_utils.dart';
import '../features/post/models/post_models.dart';
import '../theme.dart';
import 'common.dart';

/// 带胶带、纸面渐变和错位叠层的卡片外壳（广场资料卡 / 推荐卡）。
class StickyCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool tape;
  final double tapeWidth;
  final int variant;
  const StickyCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.tape = true,
    this.tapeWidth = 58,
    this.variant = 0,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final angles = [-0.061, 0.055, -0.035];
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.surface, c.note],
              stops: const [0, 1],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.line),
            boxShadow: [
              ...c.shadowMd,
              BoxShadow(color: c.sunSoft, offset: const Offset(4, 5)),
              BoxShadow(color: c.sunLine, offset: const Offset(5, 6)),
            ],
          ),
          child: child,
        ),
        if (tape)
          Positioned(
            top: -8,
            left: 0,
            right: 0,
            child: Center(
              child: Transform.rotate(
                angle: angles[variant % angles.length],
                child: TapeStrip(width: tapeWidth),
              ),
            ),
          ),
      ],
    );
  }
}

class PostMediaGrid extends StatelessWidget {
  final List<String> imageUrls;
  final ValueChanged<int>? onImageTap;
  final double singleHeight;
  const PostMediaGrid({
    super.key,
    required this.imageUrls,
    this.onImageTap,
    this.singleHeight = 184,
  });

  Widget _tile(BuildContext context, int index, {double radius = 14}) {
    final c = context.c;
    final resolved = AppConfig.resolveMediaUrl(imageUrls[index]);
    return GestureDetector(
      onTap: onImageTap == null ? null : () => onImageTap!(index),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: ColoredBox(
          color: c.surface2,
          child: resolved.isEmpty
              ? Center(child: AppIcon('photo-outline', size: 22, color: c.muted))
              : Image.network(
                  resolved,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  loadingBuilder: (context, child, progress) {
                    if (progress == null) return child;
                    return ColoredBox(
                      color: c.surface2,
                      child: const Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (_, _, _) => ColoredBox(
                    color: c.surface2,
                    child: Center(child: AppIcon('photo-outline', size: 22, color: c.muted)),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) return const SizedBox.shrink();
    if (imageUrls.length == 1) {
      return SizedBox(
        height: singleHeight,
        width: double.infinity,
        child: _tile(context, 0, radius: 16),
      );
    }
    if (imageUrls.length == 2) {
      return SizedBox(
        height: singleHeight * 0.85,
        child: Row(
          children: [
            Expanded(child: _tile(context, 0, radius: 14)),
            const SizedBox(width: 6),
            Expanded(child: _tile(context, 1, radius: 14)),
          ],
        ),
      );
    }
    final count = math.min(imageUrls.length, 9);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 6,
        mainAxisSpacing: 6,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, i) => _tile(context, i, radius: 12),
    );
  }
}

class PostFeedCard extends StatelessWidget {
  final PostCardModel post;
  final bool showAuthor;
  final VoidCallback? onAuthorTap;
  final VoidCallback? onTap;
  final VoidCallback? onLikeTap;
  final VoidCallback? onFavoriteTap;
  final ValueChanged<int>? onImageTap;
  final double topMargin;

  const PostFeedCard({
    super.key,
    required this.post,
    this.showAuthor = true,
    this.onAuthorTap,
    this.onTap,
    this.onLikeTap,
    this.onFavoriteTap,
    this.onImageTap,
    this.topMargin = 14,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final metaParts = <String>[
      if (post.createdAt != null) formatRelativeTime(post.createdAt),
      post.visibilityLabel,
    ];
    final visKind = switch (post.visibility) {
      'PUBLIC' => UniTagKind.sun,
      'FRIENDS' || 'PARTIAL' => UniTagKind.primary,
      _ => UniTagKind.neutral,
    };

    return Padding(
      padding: EdgeInsets.only(top: topMargin),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 15, 16, 8),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.line),
          boxShadow: c.shadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showAuthor) ...[
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onAuthorTap,
                child: Row(
                  children: [
                    Avatar(
                      avatarInitial(post.author.nickname),
                      tone: avatarToneForId(post.author.id),
                      size: 44,
                      imageUrl: post.author.avatarUrl,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post.author.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            metaParts.join(' · '),
                            style: uiSans(size: 12, color: c.muted, height: 1.5),
                          ),
                        ],
                      ),
                    ),
                    if (post.expired)
                      const UniTag('已过期', kind: UniTagKind.coral)
                    else
                      UniTag(post.visibilityLabel, kind: visKind),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ] else ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      metaParts.join(' · '),
                      style: uiSans(size: 12, color: c.muted, height: 1.5),
                    ),
                  ),
                  if (post.expired)
                    const UniTag('已过期', kind: UniTagKind.coral)
                  else
                    UniTag(post.visibilityLabel, kind: visKind),
                ],
              ),
              const SizedBox(height: 9),
            ],
            if (post.content.trim().isNotEmpty)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                child: Text(
                  post.content,
                  style: uiSans(size: 15.5, color: post.expired ? c.muted : c.ink, height: 1.72),
                ),
              ),
            if (post.images.isNotEmpty) ...[
              if (post.content.trim().isNotEmpty) const SizedBox(height: 12),
              PostMediaGrid(
                imageUrls: post.images,
                onImageTap: onImageTap,
                singleHeight: showAuthor ? 184 : 156,
              ),
            ],
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: Row(
                children: [
                  IconAction(
                    post.liked ? 'heart-filled' : 'heart-outline',
                    '${post.likeCount}',
                    active: post.liked,
                    activeColor: c.coral,
                    onTap: onLikeTap,
                  ),
                  IconAction(
                    'message-outline',
                    '${post.commentCount}',
                    onTap: onTap,
                  ),
                  const Spacer(),
                  IconAction(
                    post.favorited ? 'bookmark-filled' : 'bookmark-outline',
                    '${post.favoriteCount}',
                    active: post.favorited,
                    activeColor: c.primarySoftInk,
                    onTap: onFavoriteTap,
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
