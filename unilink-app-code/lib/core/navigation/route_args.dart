import '../../features/team/models/team_models.dart';

class ProfileArgs {
  final int userId;
  const ProfileArgs(this.userId);
}

class PostDetailArgs {
  final int postId;
  const PostDetailArgs(this.postId);
}

class TeamDetailArgs {
  final int teamId;
  const TeamDetailArgs(this.teamId);
}

class EditTeamArgs {
  final TeamDetailModel team;
  const EditTeamArgs(this.team);
}

class TeamApprovalsArgs {
  final int teamId;
  final String? teamTitle;
  const TeamApprovalsArgs(this.teamId, {this.teamTitle});
}

class JoinAnswerArgs {
  final int teamId;
  final String teamTitle;
  final String? joinQuestion;
  const JoinAnswerArgs({
    required this.teamId,
    required this.teamTitle,
    this.joinQuestion,
  });
}

class JoinPasswordArgs {
  final int teamId;
  final String teamTitle;
  const JoinPasswordArgs({
    required this.teamId,
    required this.teamTitle,
  });
}

class TagUsersArgs {
  final int tagId;
  final String tagName;
  const TagUsersArgs({required this.tagId, required this.tagName});
}

class ImageViewerArgs {
  final List<String> imageUrls;
  final int initialIndex;
  const ImageViewerArgs({required this.imageUrls, this.initialIndex = 0});
}

class ReportArgs {
  final String targetType; // USER | POST | COMMENT | TEAM
  final int targetId;
  final String targetName;
  final String targetSub;
  const ReportArgs({
    required this.targetType,
    required this.targetId,
    required this.targetName,
    this.targetSub = '',
  });
}

class ChatArgs {
  final int? conversationId;
  final int peerUserId;
  final String peerName;
  final String? peerAvatarUrl;
  final bool isFriend;
  final int? strangerRemaining;
  const ChatArgs({
    this.conversationId,
    required this.peerUserId,
    required this.peerName,
    this.peerAvatarUrl,
    this.isFriend = false,
    this.strangerRemaining,
  });
}

class GroupChatArgs {
  final int conversationId;
  final int teamId;
  final String teamTitle;
  final bool teamDissolved;
  const GroupChatArgs({
    required this.conversationId,
    required this.teamId,
    required this.teamTitle,
    this.teamDissolved = false,
  });
}

class FriendPickerArgs {
  final Set<int> initialSelectedIds;
  const FriendPickerArgs({this.initialSelectedIds = const {}});
}
