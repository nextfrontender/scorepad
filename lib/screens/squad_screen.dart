import 'package:flutter/material.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../widgets/club_widgets.dart';

const _filters = ['All', 'Batters', 'Bowlers', 'All-rounders', 'Keepers'];

class SquadScreen extends StatefulWidget {
  const SquadScreen({
    super.key,
    required this.onTeamSelected,
    required this.onOpenStats,
    required this.onTeamUpdated,
  });

  final ValueChanged<String> onTeamSelected;
  final VoidCallback onOpenStats;
  final Future<void> Function(ClubTeam team) onTeamUpdated;

  @override
  State<SquadScreen> createState() => _SquadScreenState();
}

class _SquadScreenState extends State<SquadScreen> {
  final _searchController = TextEditingController();
  String _filter = 'All';
  String _selectedTeamId = selectedTeamId;

  ClubTeam get _currentTeam {
    if (clubTeams.isEmpty) {
      final fallback = ClubTeam(
        id: 'fallback-team',
        name: 'Club Team',
        shortName: 'CT',
        members: const [],
      );
      clubTeams.add(fallback);
      selectedTeamId = fallback.id;
      _selectedTeamId = fallback.id;
    }

    final match = clubTeams.firstWhere(
      (team) => team.id == _selectedTeamId,
      orElse: () => clubTeams.first,
    );

    if (selectedTeamId != match.id) {
      selectedTeamId = match.id;
      _selectedTeamId = match.id;
    }
    return match;
  }

  List<ClubPlayer> get _visiblePlayers {
    final query = _searchController.text.trim().toLowerCase();
    return _currentTeam.members.where((player) {
      final matchesFilter = _filter == 'All' || player.category == _filter;
      final matchesSearch = query.isEmpty ||
          player.name.toLowerCase().contains(query) ||
          player.role.toLowerCase().contains(query);
      return matchesFilter && matchesSearch;
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final players = _visiblePlayers;
    final team = _currentTeam;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTeamDialog,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New team'),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClubPageHeading(
                  title: 'Teams',
                  subtitle: 'Manage the club roster and match-ready squads.',
                  trailing: IconButton(
                    tooltip: 'Season stats',
                    onPressed: widget.onOpenStats,
                    style: IconButton.styleFrom(
                      foregroundColor: ClubColors.goldDark,
                      backgroundColor: ClubColors.gold.withValues(alpha: 0.15),
                    ),
                    icon: const Icon(Icons.insights_rounded),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: clubTeams.map((clubTeam) {
                      final selected = clubTeam.id == team.id;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedTeamId = clubTeam.id;
                            selectedTeamId = clubTeam.id;
                          });
                          widget.onTeamSelected(clubTeam.id);
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color:
                                selected ? ClubColors.ink : ClubColors.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color:
                                  selected ? ClubColors.ink : ClubColors.line,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClubTeamLogo(
                                name: clubTeam.name,
                                logoUrl: clubTeam.logoUrl,
                                size: 24,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                clubTeam.displayName,
                                style: TextStyle(
                                  color:
                                      selected ? Colors.white : ClubColors.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    ClubTeamLogo(
                      name: team.name,
                      logoUrl: team.logoUrl,
                      size: 42,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        team.name,
                        style: const TextStyle(
                          color: ClubColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit team details and logo',
                      onPressed: () => _showTeamDialog(team),
                      icon: const Icon(Icons.edit_rounded),
                    ),
                    TextButton.icon(
                      onPressed: _showAddMemberDialog,
                      icon: const Icon(Icons.person_add_rounded, size: 17),
                      label: const Text('Add player'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search players or roles',
                    hintStyle: const TextStyle(color: ClubColors.muted),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: ClubColors.muted,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                    filled: true,
                    fillColor: ClubColors.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: ClubColors.line),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(color: ClubColors.line),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: ClubColors.goldDark,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 15),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      final selected = filter == _filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(filter),
                          selected: selected,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _filter = filter),
                          backgroundColor: ClubColors.surface,
                          selectedColor: ClubColors.ink,
                          side: BorderSide(
                            color: selected ? ClubColors.ink : ClubColors.line,
                          ),
                          labelStyle: TextStyle(
                            color: selected ? Colors.white : ClubColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 15),
                ClubSectionHeading(title: '${team.name} · ${players.length}'),
                const SizedBox(height: 10),
                if (players.isEmpty)
                  const _EmptySquadSearch()
                else
                  ...players.map(
                    (player) => Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: _PlayerTile(
                        player: player,
                        onTap: () => _showPlayerDetails(context, player),
                        onEdit: () => _editMember(player),
                        onDelete: () => _deleteMember(player),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _deleteMember(ClubPlayer player) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete player?'),
        content: Text(
          'Are you sure you want to remove ${player.name} from the squad permanently?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: FilledButton.styleFrom(backgroundColor: ClubColors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final team = _currentTeam;
    team.members.removeWhere((m) => m.name == player.name && m.number == player.number);
    await widget.onTeamUpdated(team);
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${player.name} removed from squad.')),
      );
    }
  }

  void _showAddTeamDialog() => _showTeamDialog();

  Future<void> _showTeamDialog([ClubTeam? team]) async {
    final nameController = TextEditingController(text: team?.name ?? '');
    final shortController = TextEditingController(text: team?.shortName ?? '');
    final logoController = TextEditingController(text: team?.logoUrl ?? '');
    final isEditing = team != null;

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ClubColors.paper,
          title: Text(isEditing ? 'Edit team' : 'Add team'),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClubTeamLogo(
                    name: nameController.text,
                    logoUrl: logoController.text,
                    size: 76,
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Team name',
                      hintText: 'Huddersfield Hawks',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: shortController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'Short name',
                      hintText: 'HH',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: logoController,
                    keyboardType: TextInputType.url,
                    decoration: InputDecoration(
                      labelText: 'Team logo URL (optional)',
                      hintText: 'https://example.com/logo.png',
                      prefixIcon: const Icon(Icons.image_outlined),
                      suffixIcon: logoController.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Remove logo',
                              onPressed: () {
                                logoController.clear();
                                setDialogState(() {});
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (_) => setDialogState(() {}),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                if (name.isEmpty) return;
                if (isEditing) {
                  team
                    ..name = name
                    ..shortName = shortController.text.trim().toUpperCase()
                    ..logoUrl = logoController.text.trim();
                } else {
                  final newTeam = ClubTeam(
                    id: 'team-${DateTime.now().microsecondsSinceEpoch}',
                    name: name,
                    shortName: shortController.text.trim().isEmpty
                        ? name
                            .substring(0, name.length >= 2 ? 2 : 1)
                            .toUpperCase()
                        : shortController.text.trim().toUpperCase(),
                    logoUrl: logoController.text.trim(),
                    members: const [],
                  );
                  clubTeams.add(newTeam);
                  selectedTeamId = newTeam.id;
                  _selectedTeamId = newTeam.id;
                }
                Navigator.pop(dialogContext, true);
              },
              child: Text(isEditing ? 'Save changes' : 'Save team'),
            ),
          ],
        ),
      ),
    );

    nameController.dispose();
    shortController.dispose();
    logoController.dispose();
    if (shouldSave == true && mounted) {
      setState(() {});
      await _saveTeamChanges(team ?? _currentTeam);
    }
  }

  Future<void> _saveTeamChanges([ClubTeam? team]) async {
    try {
      await widget.onTeamUpdated(team ?? _currentTeam);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text('Could not save your team: $error')),
          );
      }
    }
  }

  void _showAddMemberDialog() {
    final nameController = TextEditingController();
    final roleController = TextEditingController(text: 'All-rounder');
    final photoController = TextEditingController();
    final bioController = TextEditingController();
    final fullBioController = TextEditingController();
    final nameFocus = FocusNode();
    final roleFocus = FocusNode();
    final photoFocus = FocusNode();
    final bioFocus = FocusNode();
    final fullBioFocus = FocusNode();

    void resetForm() {
      nameController.clear();
      roleController.text = 'All-rounder';
      photoController.clear();
      bioController.clear();
      fullBioController.clear();
      nameFocus.requestFocus();
    }

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: ClubColors.paper,
              title: const Text('Add team member'),
              content: SizedBox(
                width: 360,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(
                        focusNode: nameFocus,
                        controller: nameController,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => roleFocus.requestFocus(),
                        decoration:
                            const InputDecoration(labelText: 'Full name'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        focusNode: roleFocus,
                        controller: roleController,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => photoFocus.requestFocus(),
                        decoration: const InputDecoration(labelText: 'Role'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        focusNode: photoFocus,
                        controller: photoController,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => bioFocus.requestFocus(),
                        decoration: const InputDecoration(
                          labelText: 'Photo URL (optional)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        focusNode: bioFocus,
                        controller: bioController,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) => fullBioFocus.requestFocus(),
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Short bio',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        focusNode: fullBioFocus,
                        controller: fullBioController,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) async {
                          final name = nameController.text.trim();
                          if (name.isEmpty) {
                            nameFocus.requestFocus();
                            return;
                          }
                          final member = ClubPlayer(
                            name: name,
                            initials: ClubPlayer.initialsFromName(name),
                            number: _currentTeam.members.length + 1,
                            role: roleController.text.trim().isEmpty
                                ? 'All-rounder'
                                : roleController.text.trim(),
                            runs: 0,
                            wickets: 0,
                            average: 0,
                            strikeRate: 0,
                            bio: bioController.text.trim().isEmpty
                                ? 'A valued member of the team.'
                                : bioController.text.trim(),
                            fullBio: fullBioController.text.trim().isEmpty
                                ? bioController.text.trim()
                                : fullBioController.text.trim(),
                            photoUrl: photoController.text.trim(),
                            teamId: _currentTeam.id,
                          );
                          _currentTeam.members.add(member);
                          if (mounted) setState(() {});
                          await _saveTeamChanges();
                          setDialogState(resetForm);
                        },
                        maxLines: 4,
                        decoration: const InputDecoration(
                          labelText: 'Full bio',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    nameFocus.dispose();
                    roleFocus.dispose();
                    photoFocus.dispose();
                    bioFocus.dispose();
                    fullBioFocus.dispose();
                    Navigator.pop(dialogContext);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    final name = nameController.text.trim();
                    if (name.isEmpty) {
                      nameFocus.requestFocus();
                      return;
                    }
                    final member = ClubPlayer(
                      name: name,
                      initials: ClubPlayer.initialsFromName(name),
                      number: _currentTeam.members.length + 1,
                      role: roleController.text.trim().isEmpty
                          ? 'All-rounder'
                          : roleController.text.trim(),
                      runs: 0,
                      wickets: 0,
                      average: 0,
                      strikeRate: 0,
                      bio: bioController.text.trim().isEmpty
                          ? 'A valued member of the team.'
                          : bioController.text.trim(),
                      fullBio: fullBioController.text.trim().isEmpty
                          ? bioController.text.trim()
                          : fullBioController.text.trim(),
                      photoUrl: photoController.text.trim(),
                      teamId: _currentTeam.id,
                    );
                    _currentTeam.members.add(member);
                    if (mounted) setState(() {});
                    await _saveTeamChanges();
                    setDialogState(resetForm);
                  },
                  child: const Text('Save player'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _editMember(ClubPlayer player) {
    final nameController = TextEditingController(text: player.name);
    final roleController = TextEditingController(text: player.role);
    final photoController = TextEditingController(text: player.photoUrl);
    final bioController = TextEditingController(text: player.bio);
    final fullBioController = TextEditingController(text: player.fullBio);

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: ClubColors.paper,
          title: const Text('Edit team member'),
          content: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Full name'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: roleController,
                    decoration: const InputDecoration(labelText: 'Role'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: photoController,
                    decoration: const InputDecoration(
                      labelText: 'Photo URL',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: bioController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Short bio'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: fullBioController,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Full bio'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final index = _currentTeam.members.indexWhere(
                  (member) =>
                      member.name == player.name &&
                      member.number == player.number,
                );
                if (index == -1) {
                  Navigator.pop(context);
                  return;
                }

                _currentTeam.members[index] = ClubPlayer(
                  name: nameController.text.trim().isEmpty
                      ? player.name
                      : nameController.text.trim(),
                  initials: ClubPlayer.initialsFromName(
                    nameController.text.trim().isEmpty
                        ? player.name
                        : nameController.text.trim(),
                  ),
                  number: player.number,
                  role: roleController.text.trim().isEmpty
                      ? player.role
                      : roleController.text.trim(),
                  runs: player.runs,
                  wickets: player.wickets,
                  average: player.average,
                  strikeRate: player.strikeRate,
                  bio: bioController.text.trim().isEmpty
                      ? player.bio
                      : bioController.text.trim(),
                  fullBio: fullBioController.text.trim().isEmpty
                      ? (player.fullBio.isEmpty ? player.bio : player.fullBio)
                      : fullBioController.text.trim(),
                  photoUrl: photoController.text.trim(),
                  teamId: _currentTeam.id,
                );
                if (mounted) setState(() {});
                Navigator.pop(context);
                await _saveTeamChanges();
              },
              child: const Text('Save changes'),
            ),
          ],
        );
      },
    );
  }
}

class _PlayerTile extends StatelessWidget {
  const _PlayerTile({
    required this.player,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final ClubPlayer player;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: ClubColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: ClubColors.line),
          ),
          child: Row(
            children: [
              _PlayerAvatar(player: player, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      player.name,
                      style: const TextStyle(
                        color: ClubColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '#${player.number}  ·  ${player.role}',
                      style: const TextStyle(
                        color: ClubColors.muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit player',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_rounded, size: 18),
                color: ClubColors.muted,
              ),
              IconButton(
                tooltip: 'Delete player',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: ClubColors.red,
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: ClubColors.muted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayerAvatar extends StatelessWidget {
  const _PlayerAvatar({required this.player, this.size = 56});

  final ClubPlayer player;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = [
      const Color(0xFF344A61),
      const Color(0xFF6A5740),
      const Color(0xFF426858),
      const Color(0xFF62516B),
      const Color(0xFF8B5A4A),
    ];
    final color = colors[(player.number - 1) % colors.length];

    if (player.photoUrl.trim().isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.34),
        child: Image.network(
          player.photoUrl,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              _fallbackAvatar(color, size, player.initials),
        ),
      );
    }

    return _fallbackAvatar(color, size, player.initials);
  }

  Widget _fallbackAvatar(Color color, double size, String initials) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Text(
        initials,
        style: TextStyle(
          color: color,
          fontSize: size * 0.28,
          fontWeight: FontWeight.w900,
          letterSpacing: -0.2,
        ),
      ),
    );
  }
}

class _EmptySquadSearch extends StatelessWidget {
  const _EmptySquadSearch();

  @override
  Widget build(BuildContext context) {
    return const ClubSurfaceCard(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          children: [
            Icon(
              Icons.person_search_rounded,
              color: ClubColors.muted,
              size: 30,
            ),
            SizedBox(height: 8),
            Text(
              'No players found',
              style: TextStyle(
                color: ClubColors.ink,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Try a different name or role.',
              style: TextStyle(color: ClubColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

void _showPlayerDetails(BuildContext context, ClubPlayer player) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: ClubColors.paper,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (context) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: ClubColors.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  _PlayerAvatar(player: player, size: 68),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          player.name,
                          style: const TextStyle(
                            color: ClubColors.ink,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '#${player.number}  ·  ${player.role}',
                          style: const TextStyle(
                            color: ClubColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close player profile',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 19),
              Text(
                player.summaryBio,
                style: const TextStyle(
                  color: ClubColors.inkSoft,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _ProfileStat(label: 'RUNS', value: '${player.runs}'),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStat(
                      label: 'WICKETS',
                      value: '${player.wickets}',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ProfileStat(
                      label: 'AVERAGE',
                      value: player.average.toStringAsFixed(1),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ClubSurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              color: ClubColors.ink,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: ClubColors.muted,
              fontSize: 8,
              letterSpacing: 0.6,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
