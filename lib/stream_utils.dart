import 'dart:async';

List<List<T>> chunk<T>(List<T> items, int size) {
  return [
    for (var i = 0; i < items.length; i += size)
      items.sublist(i, i + size > items.length ? items.length : i + size),
  ];
}

Stream<List<T>> combineLatestLists<T>(List<Stream<List<T>>> streams) {
  if (streams.isEmpty) {
    return Stream.value(<T>[]);
  }
  final latest = List<List<T>?>.filled(streams.length, null);
  final subscriptions = <StreamSubscription<List<T>>>[];
  late final StreamController<List<T>> controller;
  controller = StreamController<List<T>>(
    onListen: () {
      var done = 0;
      for (var i = 0; i < streams.length; i++) {
        subscriptions.add(streams[i].listen(
          (value) {
            latest[i] = value;
            if (latest.every((list) => list != null)) {
              controller.add([for (final list in latest) ...list!]);
            }
          },
          onError: controller.addError,
          onDone: () {
            if (++done == streams.length) {
              controller.close();
            }
          },
        ));
      }
    },
    onCancel: () => Future.wait(subscriptions.map((sub) => sub.cancel())),
  );
  return controller.stream;
}
