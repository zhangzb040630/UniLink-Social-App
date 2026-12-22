import '../../../core/utils/format_utils.dart';
import '../../user/models/user_models.dart';

class FriendRequestModel {
  final int id;
  final UserCardModel user;
  final int fromUserId;
  final int toUserId;
  final String? message;
  final String status; // PENDING | ACCEPTED | REJECTED | CANCELLED
  final DateTime? createdAt;
  final DateTime? handledAt;

  const FriendRequestModel({
    required this.id,
    required this.user,
    required this.fromUserId,
    required this.toUserId,
    this.message,
    required this.status,
    this.createdAt,
    this.handledAt,
  });

  bool get isPending => status == 'PENDING';
  bool get isAccepted => status == 'ACCEPTED';
  bool get isRejected => status == 'REJECTED';
  bool get isCancelled => status == 'CANCELLED';

  factory FriendRequestModel.fromJson(Map<String, dynamic> json) {
    return FriendRequestModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      user: UserCardModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      fromUserId: (json['fromUserId'] as num?)?.toInt() ?? 0,
      toUserId: (json['toUserId'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString(),
      status: json['status']?.toString() ?? 'PENDING',
      createdAt: parseUtcDateTime(json['createdAt']),
      handledAt: parseUtcDateTime(json['handledAt']),
    );
  }
}

class BlockItemModel {
  final UserCardModel user;
  final DateTime? blockedAt;

  const BlockItemModel({required this.user, this.blockedAt});

  factory BlockItemModel.fromJson(Map<String, dynamic> json) {
    return BlockItemModel(
      user: UserCardModel.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      blockedAt: parseUtcDateTime(json['blockedAt']),
    );
  }
}
