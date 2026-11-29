import 'dart:math';

Future<List<R>> mapBounded<T, R>(
  List<T> values,
  Future<R> Function(T) action, {
  int concurrency = 5,
}) async {
  if (concurrency < 1) throw ArgumentError.value(concurrency);
  final output = List<R?>.filled(values.length, null);
  var next = 0;
  await Future.wait(
    List.generate(min(concurrency, values.length), (_) async {
      while (next < values.length) {
        final i = next++;
        output[i] = await action(values[i]);
      }
    }),
  );
  return output.cast<R>();
}
