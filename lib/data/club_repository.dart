import 'package:supabase_flutter/supabase_flutter.dart';

import '../club_data.dart';
import '../core/app_config.dart';

abstract class ClubRepository {
  Future<List<ClubPlayer>> getPlayers();
  Future<List<ClubFixture>> getUpcomingFixtures();
  Future<List<ClubFixture>> getRecentFixtures();
  Future<List<ClubFixture>> getFixturesForTournament(String tournament);
}

class LocalClubRepository implements ClubRepository {
  const LocalClubRepository();

  @override
  Future<List<ClubPlayer>> getPlayers() async => clubPlayers;

  @override
  Future<List<ClubFixture>> getUpcomingFixtures() async => upcomingFixtures;

  @override
  Future<List<ClubFixture>> getRecentFixtures() async => recentFixtures;

  @override
  Future<List<ClubFixture>> getFixturesForTournament(String tournament) async =>
      fixturesForTournament(tournament);
}

class SupabaseClubRepository implements ClubRepository {
  SupabaseClubRepository({SupabaseClient? client}) : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<List<ClubPlayer>> getPlayers() async {
    try {
      final response = await _client.from('players').select();
      final data = response as List<dynamic>?;
      if (data == null || data.isEmpty) {
        return clubPlayers;
      }

      return data.map((row) {
        final map = Map<String, dynamic>.from(row as Map);
        return ClubPlayer(
          name: map['name'] as String? ?? 'Unknown player',
          initials: map['initials'] as String? ?? _initialsFromName(map['name'] as String? ?? 'Unknown player'),
          number: map['number'] as int? ?? 0,
          role: map['role'] as String? ?? 'All-rounder',
          runs: map['runs'] as int? ?? 0,
          wickets: map['wickets'] as int? ?? 0,
          average: (map['average'] as num?)?.toDouble() ?? 0,
          strikeRate: (map['strike_rate'] as num?)?.toDouble() ?? 0,
          bio: map['bio'] as String? ?? '',
        );
      }).toList();
    } catch (_) {
      return clubPlayers;
    }
  }

  @override
  Future<List<ClubFixture>> getUpcomingFixtures() async {
    try {
      final response = await _client.from('fixtures').select();
      final data = response as List<dynamic>?;
      if (data == null || data.isEmpty) {
        return upcomingFixtures;
      }

      return data
          .map((row) {
            final map = Map<String, dynamic>.from(row as Map);
            return ClubFixture(
              opponent: map['opponent'] as String? ?? 'Opponent',
              venue: map['venue'] as String? ?? 'Venue',
              date: map['date'] as String? ?? 'TBA',
              time: map['time'] as String? ?? 'TBA',
              competition: map['competition'] as String? ?? 'Friendly',
              isHome: map['is_home'] as bool? ?? true,
              result: map['result'] as String?,
              falconsScore: map['falcons_score'] as String?,
              opponentScore: map['opponent_score'] as String?,
            );
          })
          .where((fixture) => fixture.isUpcoming)
          .toList();
    } catch (_) {
      return upcomingFixtures;
    }
  }

  @override
  Future<List<ClubFixture>> getRecentFixtures() async {
    try {
      final response = await _client.from('fixtures').select();
      final data = response as List<dynamic>?;
      if (data == null || data.isEmpty) {
        return recentFixtures;
      }

      return data
          .map((row) {
            final map = Map<String, dynamic>.from(row as Map);
            return ClubFixture(
              opponent: map['opponent'] as String? ?? 'Opponent',
              venue: map['venue'] as String? ?? 'Venue',
              date: map['date'] as String? ?? 'TBA',
              time: map['time'] as String? ?? 'TBA',
              competition: map['competition'] as String? ?? 'Friendly',
              isHome: map['is_home'] as bool? ?? true,
              result: map['result'] as String?,
              falconsScore: map['falcons_score'] as String?,
              opponentScore: map['opponent_score'] as String?,
            );
          })
          .where((fixture) => !fixture.isUpcoming)
          .toList();
    } catch (_) {
      return recentFixtures;
    }
  }

  @override
  Future<List<ClubFixture>> getFixturesForTournament(String tournament) async {
    final fixtures = <ClubFixture>[];
    fixtures.addAll(await getUpcomingFixtures());
    fixtures.addAll(await getRecentFixtures());
    return fixtures
        .where((fixture) => fixture.competition.startsWith(tournament.trim()))
        .toList(growable: false);
  }

  String _initialsFromName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class ClubDataRepository implements ClubRepository {
  ClubDataRepository({ClubRepository? fallback})
      : _fallback = fallback ?? const LocalClubRepository();

  final ClubRepository _fallback;

  bool get _useSupabase => AppConfig.isSupabaseConfigured;

  @override
  Future<List<ClubPlayer>> getPlayers() async {
    if (!_useSupabase) return _fallback.getPlayers();
    return SupabaseClubRepository().getPlayers();
  }

  @override
  Future<List<ClubFixture>> getUpcomingFixtures() async {
    if (!_useSupabase) return _fallback.getUpcomingFixtures();
    return SupabaseClubRepository().getUpcomingFixtures();
  }

  @override
  Future<List<ClubFixture>> getRecentFixtures() async {
    if (!_useSupabase) return _fallback.getRecentFixtures();
    return SupabaseClubRepository().getRecentFixtures();
  }

  @override
  Future<List<ClubFixture>> getFixturesForTournament(String tournament) async {
    if (!_useSupabase) return _fallback.getFixturesForTournament(tournament);
    return SupabaseClubRepository().getFixturesForTournament(tournament);
  }
}
