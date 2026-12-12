import 'repository.dart';

Future<Repository> openRepository() async {
  try {
    return await PrefsRepository.open();
  } catch (_) {
    return MemoryRepository();
  }
}
