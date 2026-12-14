// На веб, включая Wasm, dart.library.html уже нет. Без этой проверки
// комнаты попадали в оперативную память и пропадали при перезапуске.
export 'platform_repository_io.dart'
    if (dart.library.js_interop) 'platform_repository_web.dart';
