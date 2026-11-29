import 'package:flutter/material.dart';

class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    required this.isFavorite,
    required this.onPressed,
    super.key,
  });

  final bool isFavorite;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('favoriteButton'),
      tooltip: isFavorite ? '즐겨찾기 삭제' : '즐겨찾기 추가',
      onPressed: onPressed,
      icon: Icon(
        isFavorite ? Icons.bookmark : Icons.bookmark_border,
        color: isFavorite ? const Color(0xFFE5484D) : null,
      ),
    );
  }
}
