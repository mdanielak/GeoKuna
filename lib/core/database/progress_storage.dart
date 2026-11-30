/// Where progress is kept. Only [memoryOnly] loses data when the app closes;
/// [browserOneTab] (no shared worker, e.g. Chrome on Android) can lose
/// answers when two tabs write at once.
///
/// Kept out of `database.dart`: drift_dev stops generating the part file
/// when an enum is declared there.
enum ProgressStorage { device, browser, browserOneTab, memoryOnly }
