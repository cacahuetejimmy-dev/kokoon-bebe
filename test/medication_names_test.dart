import 'package:flutter_test/flutter_test.dart';
import 'package:kokoon_bebe/features/treatments/medication_names.dart';

void main() {
  test('propositions de médicaments', () {
    expect(suggestMedications('d'), isEmpty);
    expect(suggestMedications('dol').first, startsWith('Doliprane'));
    expect(suggestMedications('amox').first, 'Amoxicilline');
    // Sans accents, et par molécule.
    expect(suggestMedications('celest').first, startsWith('Célestène'));
    expect(suggestMedications('ibupro'), contains('Ibuprofène'));
    // Les médicaments de la famille d'abord.
    expect(
      suggestMedications('amo', known: ['Amoxicilline 250 mg/5 ml']).first,
      'Amoxicilline 250 mg/5 ml',
    );
  });
}
