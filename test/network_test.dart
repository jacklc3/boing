import 'package:boing/data/network.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reads friend and request ids', () {
    final network = Network.fromData({
      'friends': ['a', 'b'],
      'requests': ['c', 7],
    });
    expect(network.friends, ['a', 'b']);
    expect(network.requests, ['c']);
  });

  test('treats missing data as an empty network', () {
    expect(Network.fromData(null).friends, isEmpty);
    expect(Network.fromData({'friends': 'a'}).friends, isEmpty);
  });

  test('explains each friend request result', () {
    expect(requestMessage('added'), 'Friend request sent');
    expect(requestMessage('self'), "That's your own code");
    expect(requestMessage('notFound'), 'No one has that code');
    expect(requestMessage('failed'), "Couldn't send the request. Try again.");
  });
}
