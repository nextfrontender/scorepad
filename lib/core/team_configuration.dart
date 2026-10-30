import '../club_data.dart';

class TeamConfiguration {
  const TeamConfiguration({
    required this.id,
    required this.name,
    required this.shortName,
    required this.players,
    this.logoUrl = '',
  });

  final String id;
  final String name;
  final String shortName;
  final List<TeamPlayerConfiguration> players;
  final String logoUrl;

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'shortName': shortName,
        'logoUrl': logoUrl,
        'players': players.map((player) => player.toJson()).toList(),
      };

  factory TeamConfiguration.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final shortName = json['shortName'];
    final rawLogoUrl = json['logoUrl'];
    final rawPlayers = json['players'];
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.trim().isEmpty ||
        shortName is! String ||
        (rawLogoUrl != null && rawLogoUrl is! String) ||
        rawPlayers is! List<dynamic>) {
      throw const FormatException('Invalid team configuration');
    }

    final players = rawPlayers.map((rawPlayer) {
      if (rawPlayer is! Map<String, dynamic>) {
        throw const FormatException('Invalid player configuration');
      }
      return TeamPlayerConfiguration.fromJson(rawPlayer);
    }).toList(growable: false);

    return TeamConfiguration(
      id: id,
      name: name.trim(),
      shortName: shortName.trim(),
      logoUrl: rawLogoUrl is String ? rawLogoUrl : '',
      players: players,
    );
  }

  Map<String, Object?> toStorageJson() => {
        'version': 1,
        'team': toJson(),
      };

  factory TeamConfiguration.fromStorageJson(Map<String, dynamic> json) {
    final team = json['team'];
    if (json['version'] != 1 || team is! Map<String, dynamic>) {
      throw const FormatException('Unsupported team configuration');
    }
    return TeamConfiguration.fromJson(team);
  }

  ClubTeam toClubTeam() {
    return ClubTeam(
      id: id,
      name: name,
      shortName: shortName,
      logoUrl: logoUrl,
      members: players
          .map(
            (player) => ClubPlayer(
              name: player.name,
              initials: ClubPlayer.initialsFromName(player.name),
              number: player.number,
              role: player.role,
              runs: 0,
              wickets: 0,
              average: 0,
              strikeRate: 0,
              bio: '',
              teamId: id,
            ),
          )
          .toList(),
    );
  }

  factory TeamConfiguration.fromClubTeam(ClubTeam team) {
    return TeamConfiguration(
      id: team.id,
      name: team.name,
      shortName: team.shortName,
      logoUrl: team.logoUrl,
      players: team.members
          .map(
            (player) => TeamPlayerConfiguration(
              name: player.name,
              number: player.number,
              role: player.role,
            ),
          )
          .toList(growable: false),
    );
  }
}

class TeamPlayerConfiguration {
  const TeamPlayerConfiguration({
    required this.name,
    required this.number,
    required this.role,
  });

  final String name;
  final int number;
  final String role;

  Map<String, Object> toJson() => {
        'name': name,
        'number': number,
        'role': role,
      };

  factory TeamPlayerConfiguration.fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final number = json['number'];
    final role = json['role'];
    if (name is! String ||
        name.trim().isEmpty ||
        number is! int ||
        role is! String ||
        role.trim().isEmpty) {
      throw const FormatException('Invalid player configuration');
    }
    return TeamPlayerConfiguration(
      name: name.trim(),
      number: number,
      role: role.trim(),
    );
  }
}
