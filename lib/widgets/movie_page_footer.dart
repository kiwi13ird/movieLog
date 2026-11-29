import 'package:flutter/material.dart';

import '../view_models/paged_movies_view_model.dart';

class MoviePageFooter extends StatelessWidget {
  const MoviePageFooter(this.vm, {super.key, this.automatic = false});
  final PagedMoviesViewModel vm;
  final bool automatic;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      children: [
        Text('${vm.movies.length}개 · 다음 ${vm.nextPage}페이지'),
        if (vm.loadingMore)
          const CircularProgressIndicator()
        else if (vm.loadMoreError != null) ...[
          Text(vm.loadMoreError!),
          TextButton(
            onPressed: vm.loadNextPage,
            child: const Text('같은 페이지 재시도'),
          ),
        ] else if (vm.hasMore && !automatic)
          FilledButton(onPressed: vm.loadNextPage, child: const Text('더 보기'))
        else if (!vm.hasMore && vm.started)
          const Text('마지막 영화입니다.'),
      ],
    ),
  );
}
