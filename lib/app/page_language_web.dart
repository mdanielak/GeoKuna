import 'dart:js_interop';

@JS('document.documentElement.lang')
external set _pageLanguage(String code);

/// For screen readers and so that the browser does not offer a translation.
void setPageLanguage(String code) => _pageLanguage = code;

@JS('document.querySelector')
external _Meta? _query(String selector);

extension type _Meta(JSObject _) implements JSObject {
  external set content(String value);
}

/// Bars of the phone around the installed app.
void setPageColor(int rgb) => _query('meta[name="theme-color"]')?.content =
    '#${rgb.toRadixString(16).padLeft(6, '0')}';
