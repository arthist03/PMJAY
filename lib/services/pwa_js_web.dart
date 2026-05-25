import 'dart:js_interop';

@JS('isInstallPromptAvailable')
external JSBoolean _isInstallPromptAvailableJs();

@JS('promptInstall')
external JSBoolean _promptInstallJs();

bool isInstallPromptAvailableJs() => _isInstallPromptAvailableJs().toDart;
bool promptInstallJs() => _promptInstallJs().toDart;
