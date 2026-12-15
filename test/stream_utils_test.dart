import 'dart:async';

import 'package:boing/data/stream_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('chunk', () {
    test('returns no chunks for an empty list', () {
      expect(chunk(<int>[], 30), isEmpty);
    });

    test('keeps a list at the size limit in one chunk', () {
      final items = List.generate(30, (i) => i);
      expect(chunk(items, 30), [items]);
    });

    test('splits a longer list with a shorter final chunk', () {
      final items = List.generate(65, (i) => i);
      final chunks = chunk(items, 30);
      expect(chunks.map((c) => c.length), [30, 30, 5]);
      expect(chunks.expand((c) => c), items);
    });
  });

  group('combineLatestLists', () {
    test('emits an empty list for no streams', () async {
      expect(await combineLatestLists<int>([]).toList(), [<int>[]]);
    });

    test('waits for every stream, then re-emits on each update', () async {
      final a = StreamController<List<int>>();
      final b = StreamController<List<int>>();
      final results = <List<int>>[];
      final sub = combineLatestLists([a.stream, b.stream]).listen(results.add);

      a.add([1, 2]);
      await pumpEventQueue();
      expect(results, isEmpty);

      b.add([3]);
      await pumpEventQueue();
      expect(results, [[1, 2, 3]]);

      a.add([4]);
      await pumpEventQueue();
      expect(results.last, [4, 3]);

      await sub.cancel();
      expect(a.hasListener, isFalse);
      expect(b.hasListener, isFalse);
    });

    test('forwards errors and closes when every stream is done', () async {
      final a = StreamController<List<int>>();
      final b = StreamController<List<int>>();
      final errors = <Object>[];
      final done = Completer<void>();
      combineLatestLists([a.stream, b.stream]).listen(
        (_) {},
        onError: errors.add,
        onDone: done.complete,
      );

      a.addError('boom');
      await a.close();
      await b.close();
      await done.future;
      expect(errors, ['boom']);
    });
  });
}
