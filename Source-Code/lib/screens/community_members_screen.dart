import 'package:flutter/services.dart' show Clipboard, ClipboardData;
import 'package:material_ui/material_ui.dart';

import '../models/community_member.dart';
import '../services/members_repository.dart';
import '../state/home_state.dart';
import '../theme/app_theme.dart';
import '../widgets/assetra_logo.dart';
import '../widgets/atelier_components.dart';

/// Community Members directory displaying profiles, volunteer info, and contacts.
class CommunityMembersScreen extends StatefulWidget {
  const CommunityMembersScreen({
    super.key,
    required this.state,
    required this.repository,
  });

  final HomeState state;
  final MembersRepository repository;

  @override
  State<CommunityMembersScreen> createState() => _CommunityMembersScreenState();
}

class _CommunityMembersScreenState extends State<CommunityMembersScreen> {
  final _searchController = TextEditingController();
  String _query = '';
  VolunteerAvailability? _availabilityFilter;

  @override
  void initState() {
    super.initState();
    widget.repository.load();
    _searchController.addListener(() {
      setState(() => _query = _searchController.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CommunityMember> _filterMembers(List<CommunityMember> source) {
    return source.where((member) {
      final availabilityMatch = _availabilityFilter == null ||
          member.availability == _availabilityFilter;
      final skillMatch = member.skills.any(
        (s) => s.toLowerCase().contains(_query),
      );
      final queryMatch = _query.isEmpty ||
          member.name.toLowerCase().contains(_query) ||
          member.role.toLowerCase().contains(_query) ||
          member.location.toLowerCase().contains(_query) ||
          skillMatch;
      return availabilityMatch && queryMatch;
    }).toList();
  }

  void _showFeedback(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openJoinSheet() async {
    final created = await showModalBottomSheet<CommunityMember>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _JoinVolunteerSheet(state: widget.state),
    );
    if (created == null || !mounted) return;
    await widget.repository.registerVolunteer(created);
    if (!mounted) return;
    _showFeedback('Added ${created.name} to the volunteer directory');
  }

  Future<void> _openMemberProfile(CommunityMember member) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _MemberDetailSheet(
        member: member,
        onOpenContact: () {
          Navigator.of(sheetContext).pop();
          _openContactOptions(member);
        },
      ),
    );
  }

  Future<void> _openContactOptions(CommunityMember member) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.ivoryCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => _MemberContactSheet(
        member: member,
        onCopyValue: (label, value) async {
          await Clipboard.setData(ClipboardData(text: value));
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          _showFeedback('$label copied: $value');
        },
        onSendMessage: (messageText) {
          if (sheetContext.mounted) Navigator.of(sheetContext).pop();
          _showFeedback(
            'Message sent to ${member.name}: "${messageText.trim()}"',
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final canPop = Navigator.of(context).canPop();
    final isLive = widget.repository.isFirestoreConnected;

    return AnimatedBuilder(
      animation: widget.repository,
      builder: (context, _) {
        return Scaffold(
          key: const Key('community-members-screen'),
          appBar: AppBar(
            leadingWidth: 52,
            leading: canPop
                ? IconButton(
                    key: const Key('members-back'),
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  )
                : const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.md),
                    child: Center(child: AssetraLogo(size: 32)),
                  ),
            titleSpacing: canPop ? 4 : 10,
            title: const Text('Community Members'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: AtelierPill(
                  label: isLive ? 'Firebase Live' : 'Volunteer Roster',
                  icon: isLive
                      ? Icons.cloud_done_outlined
                      : Icons.groups_outlined,
                  backgroundColor:
                      isLive ? AppColors.sageTint : AppColors.goldTint,
                  foregroundColor: AppColors.forestDeep,
                  borderColor: AppColors.goldBorder,
                ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            key: const Key('members-join-fab'),
            onPressed: _openJoinSheet,
            backgroundColor: AppColors.forest,
            foregroundColor: AppColors.ivoryCard,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.goldBorder),
            ),
            icon: const Icon(
              Icons.person_add_alt_1_outlined,
              color: AppColors.goldBright,
            ),
            label: const Text('Volunteer'),
          ),
          body: StreamBuilder<List<CommunityMember>>(
            stream: widget.repository.watchMembers(),
            initialData: widget.repository.currentMembers,
            builder: (context, snapshot) {
              final allMembers =
                  snapshot.data ?? widget.repository.currentMembers;
              final verifiedCount =
                  allMembers.where((m) => m.isVerifiedVolunteer).length;
              final totalHours = allMembers.fold<int>(
                0,
                (sum, m) => sum + m.volunteerHours,
              );
              final members = _filterMembers(allMembers);

              return ListView(
                key: const Key('members-scroll'),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  6,
                  AppSpacing.md,
                  88,
                ),
                children: [
                  // Volunteer Network Summary Card
                  AtelierCard(
                    padding: const EdgeInsets.all(16),
                    borderColor: AppColors.goldBorder,
                    shadows: AppShadows.hero,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppColors.forestDeep, AppColors.forest],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.groups_2_outlined,
                              size: 16,
                              color: AppColors.goldBright,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'VOLUNTEER NETWORK',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: AppColors.goldBright,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ),
                            AtelierPill(
                              label: '${allMembers.length} members',
                              backgroundColor:
                                  Colors.white.withValues(alpha: 0.12),
                              foregroundColor: AppColors.ivoryCard,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              Expanded(
                                child: _MemberStat(
                                  value: '${allMembers.length}',
                                  label: 'Members',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _MemberStat(
                                  value: '$verifiedCount',
                                  label: 'Verified',
                                ),
                              ),
                              const VerticalDivider(
                                color: Color(0x44C69C43),
                                indent: 4,
                                endIndent: 4,
                              ),
                              Expanded(
                                child: _MemberStat(
                                  value: '${totalHours}h',
                                  label: 'Volunteered',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Search Bar
                  TextField(
                    key: const Key('members-search'),
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search members, skills or cities',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear member search',
                              onPressed: _searchController.clear,
                              icon: const Icon(Icons.close_rounded, size: 18),
                            ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Availability Filter Chips
                  Wrap(
                    key: const Key('members-filters'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _MemberFilterChip(
                        key: const Key('members-filter-all'),
                        label: 'All',
                        selected: _availabilityFilter == null,
                        onTap: () =>
                            setState(() => _availabilityFilter = null),
                      ),
                      for (final availability in VolunteerAvailability.values)
                        _MemberFilterChip(
                          key: Key(
                            'members-filter-${availability.label.toLowerCase().replaceAll(' ', '-')}',
                          ),
                          label: availability.label,
                          selected: _availabilityFilter == availability,
                          onTap: () => setState(
                            () => _availabilityFilter = availability,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  if (members.isEmpty)
                    AtelierCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.person_search_outlined,
                            size: 38,
                            color: AppColors.forest,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No matching community members',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _availabilityFilter = null);
                            },
                            child: const Text('Show all members'),
                          ),
                        ],
                      ),
                    )
                  else
                    for (var i = 0; i < members.length; i++) ...[
                      if (i > 0) const SizedBox(height: 14),
                      _MemberDirectoryCard(
                        member: members[i],
                        onTapProfile: () => _openMemberProfile(members[i]),
                        onTapContact: () => _openContactOptions(members[i]),
                      ),
                    ],
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _MemberStat extends StatelessWidget {
  const _MemberStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.ivoryCard,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.sageTint,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _MemberFilterChip extends StatelessWidget {
  const _MemberFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.forest : AppColors.ivoryCard,
      borderRadius: BorderRadius.circular(AppRadii.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            border: Border.all(
              color: selected ? AppColors.goldBorder : AppColors.hairline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? AppColors.ivoryCard : AppColors.forestDeep,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberDirectoryCard extends StatelessWidget {
  const _MemberDirectoryCard({
    required this.member,
    required this.onTapProfile,
    required this.onTapContact,
  });

  final CommunityMember member;
  final VoidCallback onTapProfile;
  final VoidCallback onTapContact;

  Color _availabilityBg(VolunteerAvailability availability) =>
      switch (availability) {
        VolunteerAvailability.active => AppColors.sageTint,
        VolunteerAvailability.weekends => AppColors.goldTint,
        VolunteerAvailability.onRequest => AppColors.ivoryRecessed,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtelierCard(
      key: Key('member-card-${member.id}'),
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTapProfile,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Member Identity Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MemberAvatar(
                    initials: member.initials,
                    verified: member.isVerifiedVolunteer,
                    size: 46,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: AppColors.forestDeep,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          member.role,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 13.5,
                              color: AppColors.inkMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                member.location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Availability & Verified Volunteer Badges
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AtelierPill(
                    key: Key('member-status-pill-${member.id}'),
                    label: member.availability.label,
                    icon: Icons.event_available_outlined,
                    backgroundColor: _availabilityBg(member.availability),
                    foregroundColor: AppColors.forestDeep,
                    borderColor: AppColors.goldBorder,
                  ),
                  if (member.isVerifiedVolunteer)
                    const AtelierPill(
                      label: 'Verified Volunteer',
                      icon: Icons.verified_outlined,
                      backgroundColor: AppColors.forest,
                      foregroundColor: AppColors.ivoryCard,
                    ),
                ],
              ),
              if (member.bio.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  member.bio,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 12),

              // Volunteer Details Strip
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.ivoryRecessed,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    _VolunteerMeta(
                      icon: Icons.schedule_rounded,
                      label: '${member.volunteerHours} hrs volunteered',
                    ),
                    _VolunteerMeta(
                      icon: Icons.home_repair_service_outlined,
                      label: '${member.projectsSupported} projects',
                    ),
                    _VolunteerMeta(
                      icon: Icons.contact_mail_outlined,
                      label: member.preferredContact,
                    ),
                  ],
                ),
              ),
              if (member.skills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final skill in member.skills)
                      AtelierPill(
                        label: skill,
                        backgroundColor: AppColors.sageTint,
                        foregroundColor: AppColors.forestDeep,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 12),

              // Profile & Contact Actions
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    TextButton.icon(
                      key: Key('member-profile-btn-${member.id}'),
                      onPressed: onTapProfile,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.badge_outlined, size: 17),
                      label: const Text('View Profile'),
                    ),
                    OutlinedButton.icon(
                      key: Key('member-contact-btn-${member.id}'),
                      onPressed: onTapContact,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      icon: const Icon(Icons.connect_without_contact, size: 16),
                      label: const Text('Contact'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({
    required this.initials,
    required this.verified,
    this.size = 44,
  });

  final String initials;
  final bool verified;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.forestDeep, AppColors.forestSoft],
        ),
        border: Border.all(
          color: verified ? AppColors.goldBright : AppColors.sageMuted,
          width: 1.5,
        ),
      ),
      child: Center(
        child: Text(
          initials,
          style: TextStyle(
            color: AppColors.ivoryCard,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );
  }
}

class _VolunteerMeta extends StatelessWidget {
  const _VolunteerMeta({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.forest),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}

class _MemberDetailSheet extends StatelessWidget {
  const _MemberDetailSheet({
    required this.member,
    required this.onOpenContact,
  });

  final CommunityMember member;
  final VoidCallback onOpenContact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        key: const Key('member-detail-sheet'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _MemberAvatar(
                    initials: member.initials,
                    verified: member.isVerifiedVolunteer,
                    size: 54,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          member.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppColors.forestDeep,
                          ),
                        ),
                        Text(
                          member.role,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${member.location} · Since ${member.joinedYear}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              AtelierCard(
                padding: const EdgeInsets.all(14),
                backgroundColor: AppColors.sageTint,
                borderColor: AppColors.goldBorder,
                shadows: const [],
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    _VolunteerMeta(
                      icon: Icons.schedule_rounded,
                      label: '${member.volunteerHours} volunteer hours',
                    ),
                    _VolunteerMeta(
                      icon: Icons.workspaces_outlined,
                      label: '${member.projectsSupported} projects completed',
                    ),
                    _VolunteerMeta(
                      icon: Icons.event_available_outlined,
                      label: member.availability.label,
                    ),
                  ],
                ),
              ),
              if (member.bio.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Volunteer Background',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 6),
                Text(member.bio, style: theme.textTheme.bodyMedium),
              ],
              if (member.skills.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Specialties & Skills',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final skill in member.skills)
                      AtelierPill(
                        label: skill,
                        backgroundColor: AppColors.goldTint,
                        foregroundColor: AppColors.forestDeep,
                        borderColor: AppColors.goldBorder,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 18),
              FilledButton.icon(
                key: Key('detail-contact-btn-${member.id}'),
                onPressed: onOpenContact,
                icon: const Icon(
                  Icons.connect_without_contact,
                  color: AppColors.goldBright,
                  size: 18,
                ),
                label: Text('Contact ${member.name}'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MemberContactSheet extends StatefulWidget {
  const _MemberContactSheet({
    required this.member,
    required this.onCopyValue,
    required this.onSendMessage,
  });

  final CommunityMember member;
  final Future<void> Function(String label, String value) onCopyValue;
  final ValueChanged<String> onSendMessage;

  @override
  State<_MemberContactSheet> createState() => _MemberContactSheetState();
}

class _MemberContactSheetState extends State<_MemberContactSheet> {
  final _messageController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final phone = widget.member.phone.isNotEmpty
        ? widget.member.phone
        : 'Not listed';
    final email = widget.member.email.isNotEmpty
        ? widget.member.email
        : 'community@assetra.app';

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          key: const Key('member-contact-sheet'),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Contact ${widget.member.name}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: AppColors.forestDeep,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Preferred: ${widget.member.preferredContact}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.forest,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Phone Call / Copy Option
                _ContactOptionTile(
                  key: const Key('contact-call-tile'),
                  icon: Icons.call_outlined,
                  title: 'Call / WhatsApp',
                  subtitle: phone,
                  actionLabel: 'Copy Phone',
                  onTap: widget.member.phone.isEmpty
                      ? null
                      : () => widget.onCopyValue('Phone', widget.member.phone),
                ),
                const SizedBox(height: 10),

                // Email Option
                _ContactOptionTile(
                  key: const Key('contact-email-tile'),
                  icon: Icons.email_outlined,
                  title: 'Email Address',
                  subtitle: email,
                  actionLabel: 'Copy Email',
                  onTap: () => widget.onCopyValue('Email', email),
                ),
                const SizedBox(height: 16),

                Text(
                  'Send Quick Volunteer Note',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14.5),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  key: const Key('contact-message-input'),
                  controller: _messageController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Message',
                    hintText: 'Ask about paint matching, tools or shift timings...',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 3
                      ? 'Enter a brief message'
                      : null,
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  key: const Key('contact-send-button'),
                  onPressed: () {
                    if (!(_formKey.currentState?.validate() ?? false)) return;
                    widget.onSendMessage(_messageController.text);
                  },
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.goldBright,
                    size: 18,
                  ),
                  label: const Text('Send Message'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ContactOptionTile extends StatelessWidget {
  const _ContactOptionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AtelierCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      backgroundColor: AppColors.ivory,
      shadows: const [],
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.sageTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.forest, size: 19),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.forestDeep,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(
            onPressed: onTap,
            child: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}

class _JoinVolunteerSheet extends StatefulWidget {
  const _JoinVolunteerSheet({required this.state});

  final HomeState state;

  @override
  State<_JoinVolunteerSheet> createState() => _JoinVolunteerSheetState();
}

class _JoinVolunteerSheetState extends State<_JoinVolunteerSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  final _roleController = TextEditingController();
  final _locationController = TextEditingController();
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  final _skillsController = TextEditingController();
  final _bioController = TextEditingController();
  VolunteerAvailability _availability = VolunteerAvailability.active;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.state.userName ?? '');
    _phoneController = TextEditingController(text: widget.state.userPhone ?? '');
    _emailController = TextEditingController(text: widget.state.userEmail ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _roleController.dispose();
    _locationController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _skillsController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final skills = _skillsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    final phoneText = _phoneController.text.trim();

    final created = CommunityMember(
      id: 'member-${DateTime.now().microsecondsSinceEpoch}',
      name: _nameController.text.trim(),
      role: _roleController.text.trim(),
      location: _locationController.text.trim(),
      bio: _bioController.text.trim(),
      volunteerHours: 0,
      projectsSupported: 0,
      availability: _availability,
      skills: skills.isEmpty ? const ['Community Support'] : skills,
      phone: phoneText,
      email: _emailController.text.trim(),
      preferredContact:
          phoneText.isNotEmpty ? 'Phone / WhatsApp' : 'Email',
      isVerifiedVolunteer: false,
      joinedYear: DateTime.now().year,
    );
    Navigator.of(context).pop(created);
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + bottomInset),
        child: SingleChildScrollView(
          key: const Key('join-member-sheet'),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Join as Community Volunteer',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-name-input'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Full Name',
                    hintText: 'Riya Deshmukh',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 2
                      ? 'Enter your name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-role-input'),
                  controller: _roleController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Volunteer Role',
                    hintText: 'Eco Finish Advisor',
                  ),
                  validator: (v) => (v?.trim().length ?? 0) < 2
                      ? 'Enter a volunteer role'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-location-input'),
                  controller: _locationController,
                  decoration: const InputDecoration(
                    labelText: 'Neighbourhood & City',
                    hintText: 'Jayanagar · Bengaluru',
                  ),
                  validator: (v) => (v?.trim().isEmpty ?? true)
                      ? 'Location is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<VolunteerAvailability>(
                  key: const Key('member-availability-input'),
                  initialValue: _availability,
                  isExpanded: true,
                  dropdownColor: AppColors.ivoryCard,
                  decoration: const InputDecoration(labelText: 'Availability'),
                  items: VolunteerAvailability.values
                      .map(
                        (a) => DropdownMenuItem(
                          value: a,
                          child: Text(a.label),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _availability = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-phone-input'),
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Number',
                    hintText: '+91 98450 11223',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-email-input'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    hintText: 'riya@assetra.app',
                  ),
                  validator: (v) {
                    final text = v?.trim() ?? '';
                    if (text.isEmpty || !text.contains('@')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-skills-input'),
                  controller: _skillsController,
                  decoration: const InputDecoration(
                    labelText: 'Skills (comma separated)',
                    hintText: 'Limewash, Wall Prep, Colour Consult',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('member-bio-input'),
                  controller: _bioController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Volunteer Bio',
                    hintText: 'How would you like to help local projects?',
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  key: const Key('member-submit-button'),
                  onPressed: _submit,
                  icon: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: AppColors.goldBright,
                    size: 18,
                  ),
                  label: const Text('Join Directory'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
