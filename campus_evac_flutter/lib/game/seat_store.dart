/// Remembers this tab's seat, so reloading the page rejoins the game. It uses
/// session storage, which other tabs cannot read.
library;

export 'seat_store_stub.dart'
    if (dart.library.js_interop) 'seat_store_web.dart';
