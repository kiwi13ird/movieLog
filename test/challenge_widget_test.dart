import 'support/session_fixture.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/main.dart';
import 'package:movielog/data/services/fixture_movie_service.dart';
import 'package:movielog/data/services/tmdb_movie_service.dart';
import 'package:movielog/data/models/tmdb_movie_dto.dart';
import 'package:movielog/screens/movie_search_screen.dart';
import 'package:movielog/view_models/paged_movies_view_model.dart';
import 'package:provider/provider.dart';
import 'package:dio/dio.dart';

class SearchSpy extends TmdbMovieService {
  SearchSpy() : super(Dio());
  final queries = <String>[];
  @override
  Future<TmdbMoviePageDto> searchMovies(
    String query, {
    required int page,
  }) async {
    queries.add(query);
    return const TmdbMoviePageDto([], 1);
  }
}

void main() {
  testWidgets('list exposes search and both pagination modes', (tester) async {
    await tester.pumpWidget(
      MovieLogApp(
        initialLocation: '/movies',
        service: FixtureMovieService('posters'),
        auth: signedInFixture(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('영화 검색'), findsOneWidget);
    await tester.tap(find.byTooltip('목록 불러오기 방식'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('더 보기 버튼'));
    await tester.pumpAndSettle();
    expect(find.text('전체'), findsOneWidget);
  });
  testWidgets(
    '500ms debounce, explicit submit, blank and dispose cancel timers',
    (tester) async {
      final api = SearchSpy();
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => PagedMoviesViewModel(api),
          child: const MaterialApp(home: MovieSearchScreen()),
        ),
      );
      await tester.enterText(find.byType(TextField), '어');
      await tester.pump(const Duration(milliseconds: 300));
      await tester.enterText(find.byType(TextField), '어벤져스');
      await tester.pump(const Duration(milliseconds: 499));
      expect(api.queries, isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      expect(api.queries, ['어벤져스']);
      await tester.enterText(find.byType(TextField), '기생충');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(api.queries, ['어벤져스', '기생충']);
      await tester.enterText(find.byType(TextField), '  ');
      await tester.pump(const Duration(milliseconds: 600));
      expect(api.queries.length, 2);
      await tester.enterText(find.byType(TextField), '취소');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(milliseconds: 600));
      expect(api.queries.length, 2);
    },
  );
}
