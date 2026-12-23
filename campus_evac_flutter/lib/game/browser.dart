/// What only a browser can do: hold the mouse, fill the screen, keep it lit and
/// share a link. Elsewhere all of it is simply not there.
library;

export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
