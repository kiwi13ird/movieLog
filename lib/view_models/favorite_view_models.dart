import 'package:flutter/foundation.dart';

import '../core/utils/safe_notify.dart';
import '../core/utils/map_bounded.dart';
import '../data/models/api_failure.dart';
import '../data/models/favorite_response_dto.dart';
import '../data/models/tmdb_movie_dto.dart';
import '../data/services/favorite_api_service.dart';
import '../data/services/tmdb_movie_service.dart';
import 'auth_view_model.dart';

class FavoriteDetailViewModel extends ChangeNotifier with SafeNotify {
  FavoriteDetailViewModel(this.api, this.auth, this.movieId)
    : version = auth.sessionVersion;
  final FavoriteApiService api;
  final AuthViewModel auth;
  final int movieId, version;
  bool busy = false, ready = false, isFavorite = false;
  String? error;
  bool get current =>
      !isDisposed &&
      auth.isCurrent(version) &&
      auth.status == AuthStatus.signedIn;
  Future<void> refresh() async {
    if (!current || busy) return;
    busy = true;
    notifyIfAlive();
    try {
      final v = await api.check(movieId);
      if (current) {
        isFavorite = v;
        ready = true;
        error = null;
      }
    } catch (e) {
      await auth.handleFailure(e, version);
      if (current) error = ApiFailure.from(e).message;
    } finally {
      if (current) {
        busy = false;
        notifyIfAlive();
      }
    }
  }

  Future<String?> toggle() async {
    if (!current || busy) return null;
    if (!ready) {
      await refresh();
      return error;
    }
    busy = true;
    error = null;
    notifyIfAlive();
    try {
      if (isFavorite) {
        await api.remove(movieId);
      } else {
        await api.add(movieId);
      }
      if (!current) return null;
      isFavorite = !isFavorite;
      return isFavorite ? '즐겨찾기에 추가했습니다.' : '즐겨찾기에서 해제했습니다.';
    } catch (e) {
      await auth.handleFailure(e, version);
      if (!current) return null;
      final f = ApiFailure.from(e);
      if ({'FAVORITE409_1', 'FAVORITE404_1'}.contains(f.code)) {
        try {
          final value = await api.check(movieId);
          if (current) {
            isFavorite = value;
            ready = true;
          }
        } catch (e) {
          await auth.handleFailure(e, version);
        }
      }
      if (current) error = f.message;
      return current ? f.message : null;
    } finally {
      if (current) {
        busy = false;
        notifyIfAlive();
      }
    }
  }
}

class FavoritesViewModel extends ChangeNotifier with SafeNotify {
  FavoritesViewModel(this.api, this.tmdb, this.auth)
    : version = auth.sessionVersion;
  final FavoriteApiService api;
  final TmdbMovieService tmdb;
  final AuthViewModel auth;
  final int version;
  List<FavoriteResponseDto> favorites = [];
  final Map<int, TmdbMovieDto> movies = {};
  final Set<int> failed = {}, retrying = {};
  bool loading = false;
  String? error;
  int _generation = 0;
  bool get current =>
      !isDisposed &&
      auth.isCurrent(version) &&
      auth.status == AuthStatus.signedIn;
  Future<void> refresh() async {
    if (!current) return;
    final g = ++_generation;
    loading = true;
    error = null;
    notifyIfAlive();
    try {
      final list = await api.fetchFavorites();
      if (!current || g != _generation) return;
      final details = await mapBounded(list, (f) async {
        try {
          return (id: f.movieId, movie: await tmdb.fetchMovieDetail(f.movieId));
        } catch (_) {
          return (id: f.movieId, movie: null);
        }
      });
      if (!current || g != _generation) return;
      favorites = list;
      movies.clear();
      failed.clear();
      for (final d in details) {
        if (d.movie case final m?) {
          movies[d.id] = m;
        } else {
          failed.add(d.id);
        }
      }
    } catch (e) {
      await auth.handleFailure(e, version);
      if (current && g == _generation) error = ApiFailure.from(e).message;
    } finally {
      if (current && g == _generation) {
        loading = false;
        notifyIfAlive();
      }
    }
  }

  Future<void> retry(int id) async {
    if (!current || !retrying.add(id)) return;
    final g = _generation;
    notifyIfAlive();
    try {
      final movie = await tmdb.fetchMovieDetail(id);
      if (current && g == _generation) {
        movies[id] = movie;
        failed.remove(id);
      }
    } catch (_) {
    } finally {
      if (current) {
        retrying.remove(id);
        notifyIfAlive();
      }
    }
  }
}
