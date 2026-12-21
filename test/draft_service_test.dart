import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/core/data/draft_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'un brouillon survit à la fermeture, puis disparaît une fois enregistré',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final d = DraftService(
        prefs,
        debounce: const Duration(milliseconds: 10),
        clock: () => DateTime(2026, 12, 21, 2, 15),
      );
      d.save('question:new', {
        'text': 'Il respire bruyamment la n',
        'category': 'respiration',
      });
      await Future<void>.delayed(const Duration(milliseconds: 40));
      d.dispose();

      final reopened = DraftService(prefs);
      final draft = reopened.read('question:new')!;
      expect(draft.fields['text'], 'Il respire bruyamment la n');
      expect(draft.savedAt, DateTime(2026, 12, 21, 2, 15));
      expect(reopened.keys(), ['question:new']);

      await reopened.saveNow('question:new', {'text': '  '});
      expect(reopened.read('question:new'), isNull);

      await reopened.saveNow('report:rdv1', {'conclusion': 'Bonne croissance'});
      await reopened.discard('report:rdv1');
      expect(reopened.keys(), isEmpty);
    },
  );
}
