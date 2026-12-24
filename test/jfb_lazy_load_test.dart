import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:the_blessed_bible/models/commentary_entry.dart';
import 'package:the_blessed_bible/state/commentary_provider.dart';

void main() {
  test('reading markers does not load JFB text until it is requested',
      () async {
    var loads = 0;
    final entry = CommentaryEntry.fromJson({'id': 'jfb-test', 'text': 'Study'});
    final container = ProviderContainer.test(overrides: [
      bundledCommentaryProvider.overrideWith((ref) async => []),
      jfbCommentaryProvider.overrideWith((ref) async {
        loads++;
        return [entry];
      }),
      jfbMarkersProvider.overrideWith((ref) async => {'Genesis|1'}),
    ]);
    expect(await container.read(commentaryProvider.future), isEmpty);
    await container.read(jfbMarkersProvider.future);
    expect(
        container.read(commentaryForChapterProvider(('Genesis', 1))), isTrue);
    expect(loads, 0);
    container.read(loadJfbProvider.notifier).open();
    expect(await container.read(commentaryProvider.future), [entry]);
    expect(loads, 1);
  });
}
