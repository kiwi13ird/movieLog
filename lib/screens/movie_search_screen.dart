import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../view_models/paged_movies_view_model.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_page_footer.dart';

class MovieSearchScreen extends StatefulWidget {
  const MovieSearchScreen({super.key});
  @override
  State<MovieSearchScreen> createState() => _MovieSearchScreenState();
}

class _MovieSearchScreenState extends State<MovieSearchScreen> {
  Timer? _debounce;
  final _text = TextEditingController();
  void _changed(String value) {
    _debounce?.cancel();
    final vm = context.read<PagedMoviesViewModel>();
    // Invalidate in-flight results immediately, before the debounce timer fires.
    vm.loadInitial(query: '', search: true);
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (mounted) _search(value);
    });
  }

  void _search(String value) {
    _debounce?.cancel();
    context.read<PagedMoviesViewModel>().loadInitial(
      query: value.trim(),
      search: true,
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PagedMoviesViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('영화 검색')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              key: const Key('movieSearchField'),
              controller: _text,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: _changed,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: '영화 제목 입력 (500ms 후 자동 검색)',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () => _search(_text.text),
                ),
              ),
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
                : !vm.started
                ? const Center(child: Text('검색어를 입력해 주세요.'))
                : vm.movies.isEmpty
                ? const Center(child: Text('검색 결과가 없습니다.'))
                : ListView.separated(
                    key: ValueKey(vm.criteria.query),
                    padding: const EdgeInsets.all(20),
                    itemCount: vm.movies.length + 1,
                    separatorBuilder: (_, i) => const SizedBox(height: 12),
                    itemBuilder: (context, i) {
                      if (i == vm.movies.length) return MoviePageFooter(vm);
                      final m = vm.movies[i];
                      return MovieCard(
                        movie: m.toMovie(const []),
                        onTap: () => context.push('/movies/${m.id}', extra: m),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
