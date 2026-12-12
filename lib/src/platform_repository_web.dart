import 'dart:convert';

import 'package:web/web.dart' as web;

import 'data.dart';
import 'repository.dart';

const storageKey = 'porovnu.v1';
const legacyStorageKey = 'flutter.porovnu.v1';

class WebRepository implements Repository {
  @override
  Future<Snapshot> load() async {
    final storage = web.window.localStorage;
    final snapshot = readStored(
      storage.getItem(storageKey),
      storage.getItem(legacyStorageKey),
    );
    if (storage.getItem(storageKey) == null && snapshot.groups.isNotEmpty) {
      await save(snapshot);
    }
    return snapshot;
  }

  @override
  Future<void> save(Snapshot snapshot) async {
    web.window.localStorage.setItem(
      storageKey,
      jsonEncode(snapshot.toJson()),
    );
  }
}

Future<Repository> openRepository() async => WebRepository();
