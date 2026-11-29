import 'dart:async';

import 'package:movielog/data/models/movie_record.dart';

import 'package:movielog/view_models/auth_view_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/services/favorite_api_service.dart';
import 'package:movielog/data/models/tmdb_movie_dto.dart';
import 'package:movielog/data/models/favorite_response_dto.dart';
import 'package:movielog/data/models/api_failure.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:movielog/view_models/favorite_view_models.dart';
import 'package:movielog/core/utils/map_bounded.dart';

import 'support/session_fixture.dart';
import 'week08_auth_test.dart' show CaptureAdapter;

class Pages extends TmdbMovieService {
  Pages() : super(Dio());
  final requests = <int>[];
  bool fail = false;
  Completer<TmdbMoviePageDto>? pending;
  @override
  Future<TmdbMoviePageDto> discoverMovies({
    required int page,
    List<int>? genreIds,
  }) async {
    requests.add(page);
    if (pending case final p?) {
      pending = null;
      return p.future;
    }
    if (fail) throw StateError('offline');
    return TmdbMoviePageDto(
      [
        TmdbMovieDto(id: page, title: '영화'),
        if (page > 1) const TmdbMovieDto(id: 1, title: '중복'),
      ],
      3,
      page: page,
    );
  }

  @override
  Future<TmdbMovieDto> fetchMovieDetail(int id) async {
    if (id == 2) throw StateError('one failed');
    return TmdbMovieDto(id: id, title: '정상');
  }
}

class Favorites extends FavoriteApiService {
  Favorites() : super(Dio());
  bool value = false;
  Object? failure;
  int writes = 0;
  Completer<bool>? pending;
  @override
  Future<bool> check(int id) async => pending?.future ?? value;
  @override
  Future<FavoriteResponseDto> add(int id) async {
    writes++;
    if (failure != null) throw failure!;
    value = true;
    return FavoriteResponseDto(1, id, DateTime(2026));
  }

  @override
  Future<void> remove(int id) async {
    writes++;
    if (failure != null) throw failure!;
    value = false;
  }

  @override
  Future<List<FavoriteResponseDto>> fetchFavorites() async => [
    for (final id in [1, 2]) FavoriteResponseDto(id, id, DateTime(2026)),
  ];
}

void main() {
  test(
    'movie-records sends integer score and boolean; nullable favorite is valid',
    () async {
      final adapter = CaptureAdapter()..status = 201;
      final api = FavoriteApiService(Dio()..httpClientAdapter = adapter);
      final rating = {
        'ratingId': 1,
        'movieId': 550,
        'score': 3,
        'comment': '후기',
        'createdAt': '2026-01-01',
        'updatedAt': '2026-01-01',
      };
      for (final add in [false, true]) {
        adapter.data = {
          'isSuccess': true,
          'result': {
            'rating': rating,
            'favorite': add
                ? {'favoriteId': 2, 'movieId': 550, 'createdAt': '2026-01-01'}
                : null,
          },
        };
        final value = await api.createRecord(
          MovieRecordRequest(
            movieId: 550,
            score: 3,
            comment: '후기',
            addToFavorites: add,
          ),
        );
        expect(adapter.requests.last.path, '/v8/movie-records');
        expect(adapter.requests.last.data, {
          'movieId': 550,
          'score': 3,
          'comment': '후기',
          'addToFavorites': add,
        });
        expect(value.rating.score, 3);
        expect(value.favorite?.movieId, add ? 550 : null);
      }
    },
  );

  test(
    'next page retries same number, prevents duplicates, ends at final page',
    () async {
      final api = Pages();
      final vm = PagedMoviesViewModel(api);
      await vm.loadInitial();
      api.fail = true;
      await vm.loadNextPage();
      expect(vm.nextPage, 2);
      expect(vm.movies.length, 1);
      expect(vm.loadMoreError, isNotNull);
      api.fail = false;
      await vm.loadNextPage();
      expect(api.requests, [1, 2, 2]);
      expect(vm.movies.map((m) => m.id), [1, 2]);
      await vm.loadNextPage();
      expect(vm.hasMore, false);
      await vm.loadNextPage();
      expect(api.requests, [1, 2, 2, 3]);
      vm.dispose();
    },
  );
  test(
    'old genre response and finally cannot overwrite new generation',
    () async {
      final api = Pages();
      final vm = PagedMoviesViewModel(api);
      final old = Completer<TmdbMoviePageDto>();
      api.pending = old;
      final request = vm.loadInitial(genreIds: [28]);
      await vm.loadInitial(genreIds: [35]);
      old.complete(
        const TmdbMoviePageDto([TmdbMovieDto(id: 999, title: 'old')], 9),
      );
      await request;
      expect(vm.criteria.genres, [35]);
      expect(vm.movies.single.id, 1);
      expect(vm.loading, false);
      vm.dispose();
    },
  );
  test('duplicate concurrent page loads issue only one request and dispose ignores completion', () async {
    final api = Pages();
    final vm = PagedMoviesViewModel(api);
    await vm.loadInitial();
    final next = Completer<TmdbMoviePageDto>();
    api.pending = next;
    final a = vm.loadNextPage();
    final b = vm.loadNextPage();
    expect(api.requests, [1, 2]);
    vm.dispose();
    next.complete(const TmdbMoviePageDto([], 2));
    await Future.wait([a, b]);
  });
  test('bounded details never exceed five simultaneous requests and preserve order', () async {
    var active = 0, maximum = 0;
    final result = await mapBounded(List.generate(16, (i) => i), (int i) async {
      active++;
      if (active > maximum) maximum = active;
      await Future<void>.delayed(Duration.zero);
      active--;
      return i;
    });
    expect(maximum, 5);
    expect(result, List.generate(16, (i) => i));
  });
  test('partial TMDB failure keeps successful favorite cards', () async {
    final auth = signedInFixture();
    await auth.restoreSession();
    final vm = FavoritesViewModel(Favorites(), Pages(), auth);
    await vm.refresh();
    expect(vm.favorites.length, 2);
    expect(vm.movies.keys, [1]);
    expect(vm.failed, {2});
    vm.dispose();
    auth.dispose();
  });
  test(
    '409 reconciles without repeating POST, network error preserves icon',
    () async {
      final auth = signedInFixture();
      await auth.restoreSession();
      final api = Favorites();
      final vm = FavoriteDetailViewModel(api, auth, 1);
      await vm.refresh();
      api.value = true;
      api.failure = const ApiFailure('이미 등록', code: 'FAVORITE409_1');
      await vm.toggle();
      expect(api.writes, 1);
      expect(vm.isFavorite, true);
      api.failure = StateError('offline');
      await vm.toggle();
      expect(vm.isFavorite, true);
      expect(auth.status, AuthStatus.signedIn);
      vm.dispose();
      auth.dispose();
    },
  );
  test(
    'late favorite result after logout cannot leak into next session',
    () async {
      final auth = signedInFixture();
      await auth.restoreSession();
      final api = Favorites()..pending = Completer<bool>();
      final vm = FavoriteDetailViewModel(api, auth, 1);
      final request = vm.refresh();
      await auth.logout();
      api.pending!.complete(true);
      await request;
      expect(vm.isFavorite, false);
      vm.dispose();
      auth.dispose();
    },
  );
  test(
    'favorite service parses array, movieId route and DELETE 200 null',
    () async {
      final adapter = CaptureAdapter();
      final dio = Dio()..httpClientAdapter = adapter;
      final api = FavoriteApiService(dio);
      adapter.data = {
        'isSuccess': true,
        'result': [
          {'favoriteId': 9, 'movieId': 550, 'createdAt': '2026-01-01'},
        ],
      };
      expect((await api.fetchFavorites()).single.movieId, 550);
      adapter.data = {
        'isSuccess': true,
        'result': {'isFavorite': false},
      };
      expect(await api.check(550), false);
      expect(adapter.requests.last.path, '/v8/favorites/550');
      adapter.data = {'isSuccess': true, 'result': null};
      await api.remove(550);
      adapter.status = 204;
      await expectLater(api.remove(550), throwsA(isA<ApiFailure>()));
    },
  );
}
