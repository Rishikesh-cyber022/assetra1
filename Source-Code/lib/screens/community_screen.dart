import 'package:material_ui/material_ui.dart';

import '../data/paint_catalog.dart';
import '../models/paint_color.dart';
import '../services/asset_repository.dart';
import '../services/learning_repository.dart';
import '../services/members_repository.dart';
import '../services/needs_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';
import '../widgets/color_swatch.dart';
import '../widgets/room_preview.dart';
import 'community_map_screen.dart';
import 'community_members_screen.dart';
import 'community_needs_screen.dart';
import 'learning_center_screen.dart';

class _CommunityShowcase {
  const _CommunityShowcase({
    required this.id,
    required this.author,
    required this.location,
    required this.title,
    required this.note,
    required this.colorId,
    required this.roomId,
    required this.lighting,
    required this.likes,
  });

  final String id;
  final String author;
  final String location;
  final String title;
  final String note;
  final String colorId;
  final String roomId;
  final Lighting lighting;
  final int likes;
}

const List<_CommunityShowcase> _showcases = [
  _CommunityShowcase(
    id: 'botanical-study',
    author: 'Ananya Studio',
    location: 'Bengaluru',
    title: 'Deep Teal Botanical Study',
    note: 'Paired Deep Teal eggshell walls with warm oak furniture and brass trim.',
    colorId: 'deep-teal',
    roomId: 'office',
    lighting: Lighting.day,
    likes: 128,
  ),
  _CommunityShowcase(
    id: 'sage-sanctuary',
    author: 'Vikram Interiors',
    location: 'Coimbatore',
    title: 'Sage Whisper Calm Bedroom',
    note: 'Soft morning light over matte Sage Whisper creates a restful sanctuary.',
    colorId: 'sage-whisper',
    roomId: 'bedroom',
    lighting: Lighting.day,
    likes: 94,
  ),
  _CommunityShowcase(
    id: 'terracotta-hearth',
    author: 'Meera & Co.',
    location: 'Chennai',
    title: 'Evening Terracotta Living',
    note: 'Warm Terracotta Glow glows richly against cream upholstery at dusk.',
    colorId: 'terracotta-glow',
    roomId: 'living',
    lighting: Lighting.evening,
    likes: 152,
  ),
  _CommunityShowcase(
    id: 'ivory-hall',
    author: 'Kiran Atelier',
    location: 'Kochi',
    title: 'Alabaster Gallery Entry',
    note: 'High-LRV Alabaster bounces daylight down narrow hallways effortlessly.',
    colorId: 'alabaster',
    roomId: 'hallway',
    lighting: Lighting.day,
    likes: 76,
  ),
];

/// Community inspiration feed showcasing real room pairings from Assetra users.
class CommunityScreen extends StatefulWidget {
  const CommunityScreen({
    super.key,
    required this.state,
    required this.onOpenPreview,
    this.repository,
    this.needsRepository,
    this.membersRepository,
    this.learningRepository,
  });

  final HomeState state;
  final VoidCallback onOpenPreview;
  final AssetRepository? repository;
  final NeedsRepository? needsRepository;
  final MembersRepository? membersRepository;
  final LearningRepository? learningRepository;

  @override
  State<CommunityScreen> createState() => _CommunityScreenState();
}

class _CommunityScreenState extends State<CommunityScreen> {
  final Set<String> _likedIds = {};

  PaintColor _resolveColor(String id) {
    return kPaintCatalog.firstWhere(
      (c) => c.id == id,
      orElse: () => kPaintCatalog.first,
    );
  }

  RoomKind _resolveRoom(String id) {
    return kRooms.firstWhere(
      (r) => r.id == id,
      orElse: () => kRooms.first,
    );
  }

  void _toggleLike(String id) {
    setState(() {
      if (_likedIds.contains(id)) {
        _likedIds.remove(id);
      } else {
        _likedIds.add(id);
      }
    });
  }

  void _tryShowcase(PaintColor color, RoomKind room, Lighting lighting) {
    widget.state.selectColor(color);
    widget.state.selectRoom(room);
    widget.state.setLighting(lighting);
    widget.onOpenPreview();
  }

  void _openCommunityMap() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommunityMapScreen(
          state: widget.state,
          repository: widget.repository ?? AssetRepository(),
          onOpenPreview: widget.onOpenPreview,
        ),
      ),
    );
  }

  void _openCommunityNeeds() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommunityNeedsScreen(
          state: widget.state,
          repository: widget.needsRepository ?? NeedsRepository(),
        ),
      ),
    );
  }

  void _openCommunityMembers() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CommunityMembersScreen(
          state: widget.state,
          repository: widget.membersRepository ?? MembersRepository(),
        ),
      ),
    );
  }

  void _openLearningCenter() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LearningCenterScreen(
          state: widget.state,
          repository: widget.learningRepository ?? LearningRepository(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      key: const Key('community-screen'),
      appBar: AppBar(
        leadingWidth: 52,
        leading: const Padding(
          padding: EdgeInsets.only(left: AppSpacing.md),
          child: Center(child: AssetraLogo(size: 32)),
        ),
        titleSpacing: 10,
        title: const Text('Community'),
        actions: [
          IconButton.filledTonal(
            key: const Key('community-members-icon'),
            tooltip: 'Community members',
            onPressed: _openCommunityMembers,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.ivoryCard,
              foregroundColor: AppColors.forestDeep,
              padding: EdgeInsets.zero,
              minimumSize: const Size(38, 38),
              side: const BorderSide(color: AppColors.hairline),
            ),
            icon: const Icon(Icons.groups_outlined, size: 19),
          ),
          const SizedBox(width: 6),
          IconButton.filledTonal(
            key: const Key('community-needs-icon'),
            tooltip: 'Community needs',
            onPressed: _openCommunityNeeds,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.ivoryCard,
              foregroundColor: AppColors.forestDeep,
              padding: EdgeInsets.zero,
              minimumSize: const Size(38, 38),
              side: const BorderSide(color: AppColors.hairline),
            ),
            icon: const Icon(Icons.volunteer_activism_outlined, size: 19),
          ),
          const SizedBox(width: 6),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton.filledTonal(
              key: const Key('community-map-icon'),
              tooltip: 'Community map',
              onPressed: _openCommunityMap,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.sageTint,
                foregroundColor: AppColors.forestDeep,
                padding: EdgeInsets.zero,
                minimumSize: const Size(38, 38),
                side: const BorderSide(color: AppColors.goldBorder),
              ),
              icon: const Icon(Icons.map_outlined, size: 19),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.md, 6, AppSpacing.md, 24),
        children: [
          AtelierCard(
            padding: const EdgeInsets.all(16),
            borderColor: AppColors.goldBorder,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.forestDeep, AppColors.forest],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.goldBright.withValues(alpha: 0.5),
                        ),
                      ),
                      child: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppColors.goldBright,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Community Lookbook',
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: AppColors.ivoryCard,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tap any space below to try its shade in your own room preview.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.sageTint,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('community-open-map'),
                      onPressed: _openCommunityMap,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        foregroundColor: AppColors.ivoryCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        side: BorderSide(
                          color: AppColors.goldBright.withValues(alpha: 0.55),
                        ),
                      ),
                      icon: const Icon(
                        Icons.map_outlined,
                        size: 17,
                        color: AppColors.goldBright,
                      ),
                      label: const Text('Asset Map'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('community-open-needs'),
                      onPressed: _openCommunityNeeds,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        foregroundColor: AppColors.ivoryCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        side: BorderSide(
                          color: AppColors.goldBright.withValues(alpha: 0.55),
                        ),
                      ),
                      icon: const Icon(
                        Icons.volunteer_activism_outlined,
                        size: 17,
                        color: AppColors.goldBright,
                      ),
                      label: const Text('Needs'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('community-open-members'),
                      onPressed: _openCommunityMembers,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        foregroundColor: AppColors.ivoryCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        side: BorderSide(
                          color: AppColors.goldBright.withValues(alpha: 0.55),
                        ),
                      ),
                      icon: const Icon(
                        Icons.groups_outlined,
                        size: 17,
                        color: AppColors.goldBright,
                      ),
                      label: const Text('Members'),
                    ),
                    OutlinedButton.icon(
                      key: const Key('community-open-learning'),
                      onPressed: _openLearningCenter,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.10),
                        foregroundColor: AppColors.ivoryCard,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        side: BorderSide(
                          color: AppColors.goldBright.withValues(alpha: 0.55),
                        ),
                      ),
                      icon: const Icon(
                        Icons.school_outlined,
                        size: 17,
                        color: AppColors.goldBright,
                      ),
                      label: const Text('Learning'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          for (var i = 0; i < _showcases.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _ShowcaseCard(
              item: _showcases[i],
              color: _resolveColor(_showcases[i].colorId),
              room: _resolveRoom(_showcases[i].roomId),
              liked: _likedIds.contains(_showcases[i].id),
              savedFavourite: widget.state.isFavourite(_showcases[i].colorId),
              onLike: () => _toggleLike(_showcases[i].id),
              onBookmark: () =>
                  widget.state.toggleFavourite(_showcases[i].colorId),
              onTry: () {
                final color = _resolveColor(_showcases[i].colorId);
                final room = _resolveRoom(_showcases[i].roomId);
                _tryShowcase(color, room, _showcases[i].lighting);
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ShowcaseCard extends StatelessWidget {
  const _ShowcaseCard({
    required this.item,
    required this.color,
    required this.room,
    required this.liked,
    required this.savedFavourite,
    required this.onLike,
    required this.onBookmark,
    required this.onTry,
  });

  final _CommunityShowcase item;
  final PaintColor color;
  final RoomKind room;
  final bool liked;
  final bool savedFavourite;
  final VoidCallback onLike;
  final VoidCallback onBookmark;
  final VoidCallback onTry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final likeCount = item.likes + (liked ? 1 : 0);

    return AtelierCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.sageTint,
                child: Text(
                  item.author.characters.first,
                  style: const TextStyle(
                    color: AppColors.forestDeep,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.author,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 14.5,
                        color: AppColors.forestDeep,
                      ),
                    ),
                    Text(
                      '${item.location} · ${room.name}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              AtelierPill(
                label: item.lighting.label,
                icon: item.lighting.icon,
                backgroundColor: AppColors.ivoryRecessed,
                foregroundColor: AppColors.forestDeep,
              ),
            ],
          ),
          const SizedBox(height: 12),
          RoomPreview(
            room: room,
            color: color,
            lighting: item.lighting,
            showTrim: true,
            height: 168,
            compact: true,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              ColorDot(color: color.color, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: AppColors.forestDeep,
                      ),
                    ),
                    Text(
                      '${color.name} · ${color.hex} · ${color.finish}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(item.note, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: onLike,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                icon: Icon(
                  liked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                  size: 16,
                  color: liked ? AppColors.forest : AppColors.inkMuted,
                ),
                label: Text('$likeCount'),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: savedFavourite
                    ? 'Remove from favourites'
                    : 'Save to favourites',
                onPressed: onBookmark,
                style: IconButton.styleFrom(
                  backgroundColor:
                      savedFavourite ? AppColors.goldTint : AppColors.ivoryRecessed,
                  foregroundColor:
                      savedFavourite ? AppColors.roseHeart : AppColors.inkMuted,
                ),
                icon: Icon(
                  savedFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 18,
                ),
              ),
              const Spacer(),
              Flexible(
                child: FilledButton.icon(
                  key: Key('community-try-${item.id}'),
                  onPressed: onTry,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                  ),
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 17,
                    color: AppColors.goldBright,
                  ),
                  label: const Text(
                    'Try Shade',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
