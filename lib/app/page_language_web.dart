import 'dart:js_interop';

@JS('document.documentElement.lang')
external set _pageLanguage(String code);

/// For screen readers and so that the browser does not offer a translation.
void setPageLanguage(String code) => _pageLanguage = code;
