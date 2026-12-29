import 'dart:async' show unawaited;

import 'package:desen_ui/desen_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:live_cache/live_cache.dart' show ImageCachePolicies;
import 'package:live_vod/live_vod.dart' show VodUser;

import 'package:pure_live/modules/vod/widgets/vod_follow_button.dart' show VodFollowButton;
import 'package:pure_live/shared/images/app_image_cache.dart' show cachedImage;
import 'package:pure_live/shared/utils/avatar_initials.dart' show avatarInitials;

/// The uploader row's design height: a 40 face (`DsSizes`'s md) with twelve
/// above and below it — the wall's list layout pins each row to it, so a row
/// without a signature stands as tall as one with it. A const of the two
/// tokens' sum: a const object's field is not itself a constant expression.
const double kVodUploaderRowExtent = 64;

/// One followed uploader as a row of the 关注的UP主 shelf: the face, the name
/// over the signature, and the follow at the row's end — the uploader page's
/// own head read at the list's measure. The row opens the uploader's page;
/// the button is the one follow control every surface answers.
final class VodUploaderRow extends StatelessWidget {
  /// The row for [user].
  const VodUploaderRow({required this.user, super.key});

  /// The uploader as the followings list names them.
  final VodUser user;

  @override
  Widget build(BuildContext context) {
    final avatar = user.avatar;
    return DsListRow(
      leading: DsAvatar(
        initials: avatarInitials(user.name),
        image: avatar == null || avatar.isEmpty ? null : cachedImage(avatar, policy: ImageCachePolicies.avatar),
        size: DsSize.md,
        semanticLabel: user.name,
      ),
      title: Text(user.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      description: user.sign.isEmpty ? null : Text(user.sign, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: VodFollowButton(mid: user.mid, name: user.name),
      onPressed: () => unawaited(context.push('/vod/u/${user.mid}')),
      semanticLabel: user.name,
    );
  }
}
