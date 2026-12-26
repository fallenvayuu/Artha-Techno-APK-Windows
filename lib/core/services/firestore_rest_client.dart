import 'dart:convert';

import 'package:http/http.dart' as http;

/// Representasi dokumen hasil pembacaan dari **Cloud Firestore REST API v1**.
class FirestoreRestDoc {
  const FirestoreRestDoc({
    required this.id,
    required this.data,
  });

  final String id;
  final Map<String, dynamic> data;
}

/// Klien resmi **Google Cloud Firestore REST API v1** untuk target Windows.
///
/// Menggantikan penggunaan runtime C++ desktop SDK (`cloud_firestore` Windows
/// plugin yang berstatus dev/testing) agar sinkronisasi PC memakai endpoint
/// produksi Google Cloud resmi ber-SLA penuh, tanpa crash cache C++ SDK atau
/// masalah thread-safety callback, sambil tetap 100% kompatibel dengan koleksi
/// Android (`users`, `service_orders`, `service_logs`, `deleted_service_orders`).
class FirestoreRestClient {
  FirestoreRestClient({
    required this.projectId,
    required this.apiKey,
    http.Client? httpClient,
  }) : _client = httpClient ?? http.Client();

  final String projectId;
  final String apiKey;
  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 12);

  String get _baseDocumentsUrl =>
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';

  Uri _docUri(
    String collection,
    String docId, {
    Map<String, String>? extraQuery,
    List<String>? updateMaskPaths,
  }) {
    final encodedCol = Uri.encodeComponent(collection);
    final encodedId = Uri.encodeComponent(docId);
    final params = <String>[
      if (apiKey.trim().isNotEmpty) 'key=${Uri.encodeQueryComponent(apiKey)}',
      if (extraQuery != null)
        for (final e in extraQuery.entries)
          '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
      if (updateMaskPaths != null)
        for (final path in updateMaskPaths)
          'updateMask.fieldPaths=${Uri.encodeQueryComponent(path)}',
    ];
    final query = params.isEmpty ? '' : '?${params.join('&')}';
    return Uri.parse('$_baseDocumentsUrl/$encodedCol/$encodedId$query');
  }

  Uri _collectionUri(String collection, {int pageSize = 300, String? pageToken}) {
    final encodedCol = Uri.encodeComponent(collection);
    final params = <String>[
      'pageSize=$pageSize',
      if (apiKey.trim().isNotEmpty) 'key=${Uri.encodeQueryComponent(apiKey)}',
      if (pageToken != null && pageToken.isNotEmpty)
        'pageToken=${Uri.encodeQueryComponent(pageToken)}',
    ];
    return Uri.parse('$_baseDocumentsUrl/$encodedCol?${params.join('&')}');
  }

  Uri get _runQueryUri {
    final keyQuery = apiKey.trim().isNotEmpty
        ? '?key=${Uri.encodeQueryComponent(apiKey)}'
        : '';
    return Uri.parse('$_baseDocumentsUrl:runQuery$keyQuery');
  }

  /// Mengecek konektivitas ringan ke endpoint Firestore REST v1.
  Future<bool> checkHealth() async {
    try {
      final resp = await _client
          .get(_collectionUri('users', pageSize: 1))
          .timeout(const Duration(seconds: 8));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Membaca seluruh dokumen pada koleksi (mendukung pagination `nextPageToken`).
  Future<List<FirestoreRestDoc>> listDocuments(String collection) async {
    final results = <FirestoreRestDoc>[];
    String? pageToken;

    do {
      final resp = await _client
          .get(_collectionUri(collection, pageSize: 300, pageToken: pageToken))
          .timeout(_timeout);

      if (resp.statusCode == 404) break;
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw StateError(
          'Firestore REST GET $collection gagal (HTTP ${resp.statusCode}): ${resp.body}',
        );
      }

      final body = jsonDecode(resp.body);
      if (body is! Map<String, dynamic>) break;

      final docs = body['documents'];
      if (docs is List) {
        for (final rawDoc in docs) {
          if (rawDoc is! Map) continue;
          final name = (rawDoc['name'] ?? '').toString();
          final id = name.split('/').last;
          final fields = rawDoc['fields'] is Map
              ? Map<String, dynamic>.from(rawDoc['fields'] as Map)
              : const <String, dynamic>{};
          results.add(
            FirestoreRestDoc(
              id: id,
              data: decodeFields(fields),
            ),
          );
        }
      }

      pageToken = body['nextPageToken']?.toString();
    } while (pageToken != null && pageToken.isNotEmpty);

    return results;
  }

  /// Menulis/menggabungkan dokumen (setara `SetOptions(merge: true)`).
  Future<void> setDocumentMerge(
    String collection,
    String docId,
    Map<String, dynamic> data,
  ) async {
    final fieldPaths = data.keys.toList();
    final uri = _docUri(
      collection,
      docId,
      updateMaskPaths: fieldPaths,
    );
    final payload = jsonEncode({'fields': encodeFields(data)});

    final resp = await _client
        .patch(
          uri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: payload,
        )
        .timeout(_timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST PATCH $collection/$docId gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }
  }

  /// Menghapus dokumen (HTTP 404 dianggap sudah terhapus / sukses).
  Future<void> deleteDocument(String collection, String docId) async {
    final resp = await _client
        .delete(_docUri(collection, docId))
        .timeout(_timeout);
    if (resp.statusCode == 404) return;
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST DELETE $collection/$docId gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }
  }

  /// Menghapus semua dokumen di [collection] yang memiliki `[fieldName] == [value]`.
  Future<int> deleteDocumentsWhereEquals({
    required String collection,
    required String fieldName,
    required String value,
  }) async {
    final queryBody = jsonEncode({
      'structuredQuery': {
        'from': [
          {'collectionId': collection},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': fieldName},
            'op': 'EQUAL',
            'value': {'stringValue': value},
          },
        },
        'select': {
          'fields': [
            {'fieldPath': '__name__'},
          ],
        },
      },
    });

    final resp = await _client
        .post(
          _runQueryUri,
          headers: const {'Content-Type': 'application/json; charset=utf-8'},
          body: queryBody,
        )
        .timeout(_timeout);

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'Firestore REST runQuery $collection gagal (HTTP ${resp.statusCode}): ${resp.body}',
      );
    }

    final decoded = jsonDecode(resp.body);
    if (decoded is! List) return 0;

    var deleted = 0;
    for (final row in decoded) {
      if (row is! Map) continue;
      final doc = row['document'];
      if (doc is! Map) continue;
      final name = (doc['name'] ?? '').toString();
      if (name.isEmpty) continue;
      final docId = name.split('/').last;
      await deleteDocument(collection, docId);
      deleted++;
    }
    return deleted;
  }

  /// Mengubah `Map<String, dynamic>` Dart ke format `fields` Firestore REST v1.
  static Map<String, dynamic> encodeFields(Map<String, dynamic> data) {
    final out = <String, dynamic>{};
    for (final entry in data.entries) {
      out[entry.key] = _encodeValue(entry.value);
    }
    return out;
  }

  static Map<String, dynamic> _encodeValue(dynamic value) {
    if (value == null) return const {'nullValue': null};
    if (value is bool) return {'booleanValue': value};
    if (value is int) return {'integerValue': value.toString()};
    if (value is double) return {'doubleValue': value};
    return {'stringValue': value.toString()};
  }

  /// Mengubah `fields` Firestore REST v1 kembali ke `Map<String, dynamic>` Dart.
  static Map<String, dynamic> decodeFields(Map<String, dynamic> fields) {
    final out = <String, dynamic>{};
    for (final entry in fields.entries) {
      final raw = entry.value;
      if (raw is! Map) continue;
      out[entry.key] = _decodeValue(Map<String, dynamic>.from(raw));
    }
    return out;
  }

  static dynamic _decodeValue(Map<String, dynamic> v) {
    if (v.containsKey('stringValue')) return v['stringValue']?.toString() ?? '';
    if (v.containsKey('integerValue')) {
      final raw = v['integerValue'];
      return raw is int ? raw : (int.tryParse(raw.toString()) ?? 0);
    }
    if (v.containsKey('doubleValue')) {
      final raw = v['doubleValue'];
      return raw is num ? raw.toDouble() : (double.tryParse(raw.toString()) ?? 0.0);
    }
    if (v.containsKey('booleanValue')) return v['booleanValue'] == true;
    if (v.containsKey('timestampValue')) {
      final parsed = DateTime.tryParse(v['timestampValue']?.toString() ?? '');
      return parsed?.millisecondsSinceEpoch;
    }
    if (v.containsKey('nullValue')) return null;
    return null;
  }

  void dispose() {
    _client.close();
  }
}
