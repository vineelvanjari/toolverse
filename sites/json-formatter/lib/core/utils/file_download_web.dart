import 'dart:js_interop';
import 'dart:js_interop_unsafe';

@JS('Blob')
extension type _JSBlob._(JSObject _) implements JSObject {
  external factory _JSBlob(JSArray<JSAny?> parts, JSObject options);
}

@JS('URL.createObjectURL')
external JSString _createObjectURL(JSObject blob);

@JS('URL.revokeObjectURL')
external void _revokeObjectURL(JSString url);

@JS('document.createElement')
external JSObject _createElement(JSString tag);

bool downloadTextFile({
  required String filename,
  required String content,
  String mimeType = 'application/json;charset=utf-8',
}) {
  try {
    final options = JSObject();
    options['type'] = mimeType.toJS;
    final blob = _JSBlob([content.toJS].toJS, options);
    final url = _createObjectURL(blob);
    final anchor = _createElement('a'.toJS);
    anchor['href'] = url;
    anchor['download'] = filename.toJS;
    anchor.callMethod('click'.toJS);
    _revokeObjectURL(url);
    return true;
  } catch (_) {
    return false;
  }
}
