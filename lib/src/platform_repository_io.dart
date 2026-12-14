import 'dart:convert';
import 'dart:io';

import 'data.dart';
import 'repository.dart';

Future<Repository> openRepository() async {
  try {
    return await PrefsRepository.open();
  } catch (_) {
    return FileRepository(porovnuStoreFile());
  }
}

File porovnuStoreFile() {
  final root = Platform.environment['LOCALAPPDATA'] ??
      Platform.environment['HOME'] ??
      Directory.systemTemp.path;
  return File(
    '$root${Platform.pathSeparator}porovnu${Platform.pathSeparator}porovnu.v1.json',
  );
}

/// Запасное хранилище, если системные настройки недоступны.
class FileRepository implements Repository {
  FileRepository(this.file);

  final File file;

  @override
  Future<Snapshot> load() async {
    if (!file.existsSync()) return Snapshot.empty();
    try {
      return Snapshot.decode(await file.readAsString());
    } catch (_) {
      return Snapshot.empty();
    }
  }

  @override
  Future<void> save(Snapshot snapshot) async {
    await file.parent.create(recursive: true);
    await file.writeAsString(jsonEncode(snapshot.toJson()));
  }
}
