import 'package:cv_artha_techno_stok/core/services/firestore_rest_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FirestoreRestClient codec', () {
    test('encodeFields dan decodeFields mempertahankan tipe data utama', () {
      final input = <String, dynamic>{
        'syncUuid': 'abc-123',
        'customerName': 'Budi Santoso',
        'estimatedCost': 250000,
        'rating': 4.5,
        'isActive': true,
        'completedAtMs': null,
      };

      final encoded = FirestoreRestClient.encodeFields(input);
      expect(encoded['syncUuid'], {'stringValue': 'abc-123'});
      expect(encoded['estimatedCost'], {'integerValue': '250000'});
      expect(encoded['rating'], {'doubleValue': 4.5});
      expect(encoded['isActive'], {'booleanValue': true});
      expect(encoded['completedAtMs'], {'nullValue': null});

      final decoded = FirestoreRestClient.decodeFields(encoded);
      expect(decoded['syncUuid'], 'abc-123');
      expect(decoded['customerName'], 'Budi Santoso');
      expect(decoded['estimatedCost'], 250000);
      expect(decoded['rating'], 4.5);
      expect(decoded['isActive'], true);
      expect(decoded['completedAtMs'], isNull);
    });

    test('decodeFields menangani timestampValue ISO ke milliseconds', () {
      final decoded = FirestoreRestClient.decodeFields({
        'createdAt': {'timestampValue': '2026-12-26T10:00:00Z'},
      });
      expect(
        decoded['createdAt'],
        DateTime.utc(2026, 12, 26, 10, 0, 0).millisecondsSinceEpoch,
      );
    });
  });
}
