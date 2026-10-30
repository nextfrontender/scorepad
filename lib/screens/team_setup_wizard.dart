import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../club_data.dart';
import '../club_theme.dart';
import '../core/team_configuration.dart';
import '../widgets/club_widgets.dart';

const _availableRoles = ['Batter', 'Bowler', 'All-rounder', 'Wicket-keeper'];

class TeamSetupWizard extends StatefulWidget {
  const TeamSetupWizard({
    super.key,
    required this.onComplete,
    required this.onSkip,
  });

  final Future<void> Function(TeamConfiguration configuration) onComplete;
  final Future<void> Function() onSkip;

  @override
  State<TeamSetupWizard> createState() => _TeamSetupWizardState();
}

class _TeamSetupWizardState extends State<TeamSetupWizard> {
  final _teamNameController = TextEditingController();
  final _shortNameController = TextEditingController();
  final _imagePicker = ImagePicker();
  final List<_SetupPlayer> _players = [_SetupPlayer()];
  String _logoUrl = '';
  int _step = 0;
  bool _saving = false;
  bool _pickingLogo = false;
  String? _error;

  @override
  void dispose() {
    _teamNameController.dispose();
    _shortNameController.dispose();
    for (final player in _players) {
      player.dispose();
    }
    super.dispose();
  }

  void _continue() {
    final teamName = _teamNameController.text.trim();
    final shortName = _shortNameController.text.trim();
    if (teamName.isEmpty || shortName.isEmpty) {
      setState(() => _error = 'Enter your team name and short name.');
      return;
    }
    setState(() {
      _error = null;
      _step = 1;
    });
  }

  Future<void> _pickTeamLogo() async {
    setState(() {
      _pickingLogo = true;
      _error = null;
    });
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (bytes.isEmpty) {
        throw StateError('The selected image is empty.');
      }
      if (mounted) {
        final mimeType = image.mimeType ?? 'image/jpeg';
        setState(
          () => _logoUrl = 'data:$mimeType;base64,${base64Encode(bytes)}',
        );
      }
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not select team logo: $error');
      }
    } finally {
      if (mounted) setState(() => _pickingLogo = false);
    }
  }

  Future<void> _finish() async {
    final players = _players
        .map((player) => player.toConfiguration())
        .whereType<TeamPlayerConfiguration>()
        .toList(growable: false);
    if (players.length < 2) {
      setState(() => _error = 'Add at least two players to continue.');
      return;
    }
    final teamName = _teamNameController.text.trim();
    final configuration = TeamConfiguration(
      id: 'team-${DateTime.now().millisecondsSinceEpoch}',
      name: teamName,
      shortName: _shortNameController.text.trim(),
      logoUrl: _logoUrl,
      players: players,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onComplete(configuration);
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not save your team: $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _skip() async {
    setState(() => _saving = true);
    try {
      await widget.onSkip();
    } catch (error) {
      if (mounted) {
        setState(() => _error = 'Could not skip setup: $error');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stepTitle = _step == 0 ? 'Team details' : 'Build your squad';
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 30, 22, 16),
                  child: Row(
                    children: [
                      const ClubMark(size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'WELCOME TO THE CLUB',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: ClubColors.goldDark,
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Set up your team',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    children: [
                      for (var index = 0; index < 2; index++) ...[
                        Expanded(
                          child: Container(
                            height: 4,
                            decoration: BoxDecoration(
                              color: index <= _step
                                  ? ClubColors.goldDark
                                  : ClubColors.line,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                        if (index == 0) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
                    children: [
                      Text(
                        'STEP ${_step + 1} OF 2',
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: ClubColors.muted,
                                  letterSpacing: 1,
                                  fontWeight: FontWeight.w800,
                                ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        stepTitle,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                      const SizedBox(height: 18),
                      if (_step == 0) _buildTeamDetails(context),
                      if (_step == 1) _buildSquad(context),
                      if (_error != null) ...[
                        const SizedBox(height: 14),
                        Text(
                          _error!,
                          key: const ValueKey('team-setup-error'),
                          style: const TextStyle(color: ClubColors.red),
                        ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 22),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          if (_step == 1)
                            OutlinedButton(
                              onPressed: _saving
                                  ? null
                                  : () => setState(() {
                                        _step = 0;
                                        _error = null;
                                      }),
                              child: const Text('Back'),
                            ),
                          if (_step == 1) const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton.icon(
                              key: const ValueKey('team-setup-continue'),
                              onPressed: _saving
                                  ? null
                                  : _step == 0
                                      ? _continue
                                      : _finish,
                              icon: _saving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      _step == 0
                                          ? Icons.arrow_forward_rounded
                                          : Icons.check_rounded,
                                    ),
                              label: Text(
                                _saving
                                    ? 'Saving team...'
                                    : _step == 0
                                        ? 'Continue to squad'
                                        : 'Finish setup',
                              ),
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        key: const ValueKey('skip-team-setup'),
                        onPressed: _saving ? null : _skip,
                        icon: const Icon(Icons.skip_next_rounded),
                        label: const Text('Skip to Scoring'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTeamDetails(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          children: [
            TextField(
              key: const ValueKey('setup-team-name'),
              controller: _teamNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Team name',
                hintText: 'e.g. Fearless Falcons',
                prefixIcon: Icon(Icons.shield_outlined),
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                setState(() {
                  if (_shortNameController.text.isEmpty) {
                    final initials = ClubPlayer.initialsFromName(value);
                    _shortNameController.value = TextEditingValue(
                      text: initials,
                      selection: TextSelection.collapsed(
                        offset: initials.length,
                      ),
                    );
                  }
                });
              },
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ClubTeamLogo(
                  key: const ValueKey('setup-team-logo-preview'),
                  name: _teamNameController.text,
                  logoUrl: _logoUrl,
                  size: 60,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: OutlinedButton.icon(
                    key: const ValueKey('setup-choose-team-logo'),
                    onPressed: _pickingLogo ? null : _pickTeamLogo,
                    icon: _pickingLogo
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.photo_library_outlined),
                    label: Text(
                      _pickingLogo
                          ? 'Choosing logo...'
                          : _logoUrl.isEmpty
                              ? 'Choose team logo'
                              : 'Change team logo',
                    ),
                  ),
                ),
                if (_logoUrl.isNotEmpty)
                  IconButton(
                    key: const ValueKey('setup-remove-team-logo'),
                    tooltip: 'Remove team logo',
                    onPressed: () => setState(() => _logoUrl = ''),
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('setup-team-short-name'),
              controller: _shortNameController,
              textCapitalization: TextCapitalization.characters,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: 'Short name',
                hintText: 'FF',
                prefixIcon: Icon(Icons.short_text_rounded),
                border: OutlineInputBorder(),
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You can add more teams and edit your squad later.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSquad(BuildContext context) {
    return Column(
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                for (var index = 0; index < _players.length; index++) ...[
                  if (index > 0) const SizedBox(height: 12),
                  _playerRow(index),
                ],
                const SizedBox(height: 14),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _players.length >= 18
                        ? null
                        : () => setState(
                              () => _players.add(_SetupPlayer()),
                            ),
                    icon: const Icon(Icons.person_add_alt_1_rounded),
                    label: Text('Add player (${_players.length}/18)'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Add at least two players now. You can complete the squad later in Teams.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _playerRow(int index) {
    final player = _players[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                key: ValueKey('setup-player-name-$index'),
                controller: player.nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Player ${index + 1}',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            if (_players.length > 1)
              IconButton(
                tooltip: 'Remove player ${index + 1}',
                onPressed: () => setState(() {
                  _players.removeAt(index).dispose();
                }),
                icon: const Icon(Icons.close_rounded),
              ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: ValueKey('setup-player-role-$index'),
          initialValue: player.role,
          decoration: const InputDecoration(
            labelText: 'Role',
            border: OutlineInputBorder(),
          ),
          items: _availableRoles
              .map(
                (role) => DropdownMenuItem(
                  value: role,
                  child: Text(role, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: (role) {
            if (role != null) setState(() => player.role = role);
          },
        ),
      ],
    );
  }
}

class _SetupPlayer {
  final nameController = TextEditingController();
  String role = 'All-rounder';

  TeamPlayerConfiguration? toConfiguration() {
    final name = nameController.text.trim();
    if (name.isEmpty) return null;
    return TeamPlayerConfiguration(
      name: name,
      number: 0,
      role: role,
    );
  }

  void dispose() => nameController.dispose();
}
