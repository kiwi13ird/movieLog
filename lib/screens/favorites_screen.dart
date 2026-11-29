import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../view_models/favorite_view_models.dart';
import '../widgets/movie_card.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FavoritesViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('내 즐겨찾기')),
      body: vm.loading
          ? const Center(child: CircularProgressIndicator())
          : vm.error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(vm.error!),
                  TextButton(onPressed: vm.refresh, child: const Text('다시 시도')),
                ],
              ),
            )
          : vm.favorites.isEmpty
          ? const Center(child: Text('즐겨찾기한 영화가 없습니다.'))
          : RefreshIndicator(
              onRefresh: vm.refresh,
              child: ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: vm.favorites.length,
                separatorBuilder: (_, i) => const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final f = vm.favorites[i];
                  final movie = vm.movies[f.movieId];
                  if (movie == null) {
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.broken_image_outlined),
                        title: Text('영화 #${f.movieId}'),
                        subtitle: const Text('영화 정보를 불러오지 못했습니다.'),
                        trailing: vm.retrying.contains(f.movieId)
                            ? const CircularProgressIndicator()
                            : IconButton(
                                tooltip: '이 영화 다시 조회',
                                icon: const Icon(Icons.refresh),
                                onPressed: () => vm.retry(f.movieId),
                              ),
                        onTap: () async {
                          await context.push('/movies/${f.movieId}');
                          if (context.mounted) vm.refresh();
                        },
                      ),
                    );
                  }
                  return MovieCard(
                    movie: movie.toMovie(const []),
                    onTap: () async {
                      await context.push('/movies/${movie.id}', extra: movie);
                      if (context.mounted) vm.refresh();
                    },
                  );
                },
              ),
            ),
    );
  }
}
