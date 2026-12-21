import 'dart:math' as math;
import 'package:flutter/material.dart';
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

class ArtPanel extends StatelessWidget {
  final String kind;
  final double radius;
  const ArtPanel(this.kind, {super.key, this.radius = 16});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    LinearGradient gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [c.surface2, c.surface3],
    );
    switch (kind) {
      case 'sunset':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFD86F), Color(0xFFFFB15E), Color(0xFFFF7A62)],
          stops: [0, 0.42, 1],
        );
      case 'lake':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFB9DCE9), Color(0xFF6DA6C9), Color(0xFF365A8B)],
          stops: [0, 0.48, 1],
        );
      case 'track':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
          stops: [0, 0.54, 1],
        );
      case 'green':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD6E8CF), Color(0xFF8FB99D), Color(0xFF458171)],
          stops: [0, 0.55, 1],
        );
      case 'cream':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF9ED), Color(0xFFF4E3C3), Color(0xFFE7C88E)],
          stops: [0, 0.54, 1],
        );
      case 'night':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF26365E), Color(0xFF17223B), Color(0xFF0C1527)],
          stops: [0, 0.65, 1],
        );
      case 'market':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4DD), Color(0xFFFFD86F)],
        );
      case 'run':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF223F9B), Color(0xFF2348D8), Color(0xFF4F78F0)],
          stops: [0, 0.54, 1],
        );
      case 'photo':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF345C9A), Color(0xFFE7805B)],
        );
      case 'books':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF5E8CD), Color(0xFFE2BE80)],
        );
      case 'cover':
        gradient = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3D6B5E), Color(0xFF789782), Color(0xFFE0BB80)],
          stops: [0, 0.55, 1],
        );
    }

    final children = <Widget>[
      Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: gradient))),
    ];
    if (kind == 'market') {
      children.add(Positioned(
        top: -36,
        right: -22,
        child: Container(
          width: 145,
          height: 145,
          decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle),
        ),
      ));
      children.add(Positioned(
        left: 12,
        right: 12,
        bottom: 18,
        height: 46,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final color in const [0xFFB65139, 0xFFFFF4DD, 0xFF2F5D50, 0xFFFFF4DD, 0xFFE4AE4A, 0xFFFFF4DD])
              Expanded(child: Container(color: Color(color))),
          ],
        ),
      ));
    } else if (kind == 'green') {
      children.add(Positioned(
        left: -30,
        bottom: -50,
        child: Container(
          width: 180,
          height: 140,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ));
    } else if (kind == 'cream') {
      children.add(Positioned(
        top: 18,
        left: 18,
        child: Container(
          width: 76,
          height: 76,
          decoration: BoxDecoration(
            color: c.sun.withValues(alpha: 0.75),
            shape: BoxShape.circle,
          ),
        ),
      ));
    } else if (kind == 'lake') {
      for (var i = 0; i < 3; i++)
        children.add(Positioned(
          left: -20 + i * 28,
          right: -20 - i * 10,
          top: 28 + i * 28,
          height: 44,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13 + i * 0.05),
              borderRadius: BorderRadius.circular(50),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
          ),
        ));
    } else if (kind == 'run') {
      children.add(Positioned(
        left: -28,
        bottom: -64,
        child: Transform.rotate(
          angle: -11 * math.pi / 180,
          child: Container(
            width: 300,
            height: 190,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.34), width: 20),
            ),
          ),
        ),
      ));
      children.add(Positioned(
        right: 24,
        top: 19,
        child: Container(
          width: 85,
          height: 85,
          decoration: BoxDecoration(
            color: c.sun,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: c.sun.withValues(alpha: 0.17), spreadRadius: 14)],
          ),
        ),
      ));
    } else if (kind == 'photo') {
      children.add(Positioned(
        left: 18,
        top: 18,
        child: Transform.rotate(
          angle: -8 * math.pi / 180,
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xE6FFFCF5), width: 5),
            ),
          ),
        ),
      ));
      children.add(Positioned(
        right: 14,
        bottom: 15,
        child: Transform.rotate(
          angle: 7 * math.pi / 180,
          child: Container(
            width: 112,
            height: 118,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xEBFFFCF5), width: 4),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF214F88), Color(0xFFE7805B)],
              ),
            ),
          ),
        ),
      ));
    } else if (kind == 'books') {
      children.add(Positioned(
        right: -30,
        top: -40,
        child: Container(
          width: 150,
          height: 150,
          decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.55), shape: BoxShape.circle),
        ),
      ));
      for (var i = 0; i < 4; i++)
        children.add(Positioned(
          left: 28.0 + i * 34,
          bottom: 20,
          child: Container(
            width: 26,
            height: 112 - i % 2 * 16,
            decoration: BoxDecoration(
              color: [const Color(0xFF2348D8), const Color(0xFFE5A63E), const Color(0xFF2C755B), const Color(0xFFC95F43)][i],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8), bottom: Radius.circular(4)),
            ),
          ),
        ));
    } else if (kind == 'cover') {
      children.add(Positioned(
        left: 24,
        top: 24,
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.28), width: 2),
          ),
        ),
      ));
      children.add(Positioned(
        right: 20,
        bottom: -50,
        child: Transform.rotate(
          angle: -16 * math.pi / 180,
          child: Container(
            width: 190,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 22),
            ),
          ),
        ),
      ));
    } else if (kind == 'night') {
      for (var i = 0; i < 5; i++)
        children.add(Positioned(
          left: 28.0 + i * 29,
          top: 22.0 + (i % 3) * 17,
          child: Container(
            width: 3,
            height: 3,
            decoration: BoxDecoration(color: c.sun.withValues(alpha: 0.8), shape: BoxShape.circle),
          ),
        ));
      children.add(Positioned(
        right: 28,
        bottom: 28,
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(color: c.sun, shape: BoxShape.circle),
        ),
      ));
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(clipBehavior: Clip.hardEdge, children: children),
    );
  }
}

class FeedPostCard extends StatefulWidget {
  final String avatarLabel;
  final String avatarTone;
  final String name;
  final String meta;
  final String? tag;
  final UniTagKind tagKind;
  final String text;
  final String? mediaKind;
  final String? sideKind1;
  final String? sideKind2;
  final int likes;
  final int comments;
  final int saves;
  final VoidCallback? onComment;
  final VoidCallback? onImageTap;
  final double topMargin;
  const FeedPostCard({
    super.key,
    required this.avatarLabel,
    required this.avatarTone,
    required this.name,
    required this.meta,
    this.tag,
    this.tagKind = UniTagKind.neutral,
    required this.text,
    this.mediaKind,
    this.sideKind1,
    this.sideKind2,
    this.likes = 0,
    this.comments = 0,
    this.saves = 0,
    this.onComment,
    this.onImageTap,
    this.topMargin = 14,
  });

  @override
  State<FeedPostCard> createState() => _FeedPostCardState();
}

class _FeedPostCardState extends State<FeedPostCard> {
  bool _liked = false;
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: EdgeInsets.only(top: widget.topMargin),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: c.line),
          boxShadow: c.shadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Avatar(widget.avatarLabel, tone: widget.avatarTone, size: 44),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.name,
                        style: uiSans(size: 14, weight: FontWeight.w700, color: c.ink, height: 1.45),
                      ),
                      const SizedBox(height: 1),
                      Text(widget.meta, style: uiSans(size: 12, color: c.muted, height: 1.5)),
                    ],
                  ),
                ),
                if (widget.tag != null) UniTag(widget.tag!, kind: widget.tagKind),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              widget.text,
              style: uiSans(size: 16, color: c.ink, height: 1.72),
            ),
            if (widget.mediaKind != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 184,
                child: Row(
                  children: [
                    Expanded(
                      flex: 118,
                      child: GestureDetector(
                        onTap: widget.onImageTap,
                        child: ArtPanel(widget.mediaKind!),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 82,
                      child: Column(
                        children: [
                          Expanded(child: GestureDetector(onTap: widget.onImageTap, child: ArtPanel(widget.sideKind1 ?? 'green'))),
                          const SizedBox(height: 6),
                          Expanded(child: GestureDetector(onTap: widget.onImageTap, child: ArtPanel(widget.sideKind2 ?? 'cream'))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(border: Border(top: BorderSide(color: c.line))),
              child: Row(
                children: [
                  IconAction(
                    _liked ? 'heart-filled' : 'heart-outline',
                    '${widget.likes + (_liked ? 1 : 0)}',
                    active: _liked,
                    activeColor: c.coral,
                    onTap: () => setState(() => _liked = !_liked),
                  ),
                  IconAction(
                    'message-outline',
                    '${widget.comments}',
                    onTap: widget.onComment ?? () => Navigator.of(context).pushNamed('/post-detail'),
                  ),
                  const Spacer(),
                  IconAction(
                    _saved ? 'bookmark-filled' : 'bookmark-outline',
                    '${widget.saves + (_saved ? 1 : 0)}',
                    active: _saved,
                    activeColor: c.primarySoftInk,
                    onTap: () => setState(() => _saved = !_saved),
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
