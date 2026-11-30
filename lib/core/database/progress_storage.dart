/// Where progress is kept. Only [memoryOnly] loses data when the app closes.
///
/// Kept out of `database.dart`: drift_dev stops generating the part file
/// when an enum is declared there.
enum ProgressStorage { device, browser, memoryOnly }
