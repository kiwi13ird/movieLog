import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:movielog/widgets/rating_dialog.dart';
import 'package:movielog/data/models/api_failure.dart';

Future<void> open(
  WidgetTester tester,
  Future<void> Function(int, String?, bool) submit, {
  bool checkbox = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => RatingDialog(
                initialScore: 4,
                showAddToFavorite: checkbox,
                onSubmit: submit,
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('열기'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('integrated save passes true and closes after success', (
    tester,
  ) async {
    ({int score, String? comment, bool favorite})? saved;
    await open(tester, (s, c, f) async {
      saved = (score: s, comment: c, favorite: f);
    });
    await tester.enterText(find.byKey(const Key('ratingCommentField')), '좋아요');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ratingConfirmButton')));
    await tester.pumpAndSettle();
    expect(saved, (score: 4, comment: '좋아요', favorite: true));
    expect(find.byType(RatingDialog), findsNothing);
  });
  testWidgets('400 keeps score comment and checkbox for retry', (tester) async {
    await open(tester, (s, c, f) async {
      throw const ApiFailure('입력 확인', code: 'COMMON400');
    });
    await tester.enterText(find.byKey(const Key('ratingCommentField')), '유지');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.byKey(const Key('ratingConfirmButton')));
    await tester.pumpAndSettle();
    expect(find.byType(RatingDialog), findsOneWidget);
    expect(find.text('입력 확인'), findsOneWidget);
    expect(find.text('유지'), findsOneWidget);
    expect(
      tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
      true,
    );
  });
  testWidgets('conflict closes dialog with snackbar and edit hides checkbox', (
    tester,
  ) async {
    await open(tester, (s, c, f) async {
      expect(f, false);
      throw const ApiFailure('이미 평점 있음', code: 'RATING409_1');
    }, checkbox: false);
    expect(find.byType(CheckboxListTile), findsNothing);
    await tester.tap(find.byKey(const Key('ratingConfirmButton')));
    await tester.pumpAndSettle();
    expect(find.byType(RatingDialog), findsNothing);
    expect(find.text('이미 평점 있음'), findsOneWidget);
  });
}
