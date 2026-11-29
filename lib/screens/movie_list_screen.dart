import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../view_models/paged_movies_view_model.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_page_footer.dart';

class MovieListScreen extends StatefulWidget {
  const MovieListScreen({super.key});
  @override
  State<MovieListScreen> createState() => _MovieListScreenState();
}

class _MovieListScreenState extends State<MovieListScreen> {
  final _scroll = ScrollController();
  bool _automatic = true;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_automatic ||
        !_scroll.hasClients ||
        _scroll.position.extentAfter > 500) {
      return;
    }
    final vm = context.read<PagedMoviesViewModel>();
    if (vm.loadMoreError == null) vm.loadNextPage();
  }

  void _selectGenres(List<int> ids) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    context.read<PagedMoviesViewModel>().loadInitial(genreIds: ids);
  }

  @override
  void dispose() {
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PagedMoviesViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('영화'),
        actions: [
          IconButton(
            tooltip: '영화 검색',
            onPressed: () => context.push('/movies/search'),
            icon: const Icon(Icons.search),
          ),
          PopupMenuButton<bool>(
            tooltip: '목록 불러오기 방식',
            initialValue: _automatic,
            onSelected: (v) => setState(() => _automatic = v),
            itemBuilder: (_) => [
              const PopupMenuItem(value: true, child: Text('무한 스크롤')),
              const PopupMenuItem(value: false, child: Text('더 보기 버튼')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.all(4),
                  child: ChoiceChip(
                    label: const Text('전체'),
                    selected: vm.criteria.genres.isEmpty,
                    onSelected: (_) => _selectGenres([]),
                  ),
                ),
                for (final genre in vm.genres)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: ChoiceChip(
                      label: Text(genre.name),
                      selected: vm.criteria.genres.contains(genre.id),
                      onSelected: (_) => _selectGenres([genre.id]),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: vm.loading
                ? const Center(child: CircularProgressIndicator())
                : vm.error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(vm.error!),
                        TextButton(
                          onPressed: vm.retryInitial,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: vm.retryInitial,
                    child: ListView.separated(
                      controller: _scroll,
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      itemCount: vm.movies.length + 1,
                      separatorBuilder: (_, i) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        if (i == vm.movies.length) {
                          return vm.movies.isEmpty
                              ? const Center(child: Text('영화가 없습니다.'))
                              : MoviePageFooter(vm, automatic: _automatic);
                        }
                        final movie = vm.movies[i];
                        return MovieCard(
                          movie: movie.toMovie(vm.genres),
                          onTap: () =>
                              context.push('/movies/${movie.id}', extra: movie),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
