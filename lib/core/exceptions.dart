enum PermissionType { location, camera, microphone, storage, installPackages }

class ToastException implements Exception {
  final String message;
  const ToastException(this.message);
  @override
  String toString() => message;
}

class PermissionException implements Exception {
  final PermissionType type;
  final String message;
  const PermissionException(this.type, this.message);
  @override
  String toString() => 'PermissionException($type): $message';
}

class LoginCancelException implements Exception {
  final bool showPrompt;
  const LoginCancelException({this.showPrompt = true});
  @override
  String toString() => 'LoginCancelException';
}

class InsufficientPointsException implements Exception {
  const InsufficientPointsException();
  @override
  String toString() => 'InsufficientPointsException: 积分余额不足';
}
