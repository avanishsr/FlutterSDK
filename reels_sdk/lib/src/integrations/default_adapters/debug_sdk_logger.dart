import 'dart:developer';

import '../../core/contracts/sdk_logger.dart';

class DebugSdkLogger implements SdkLogger {
  const DebugSdkLogger();

  @override
  void debug(String message, {Object? error, StackTrace? stackTrace}) {
    log(message, error: error, stackTrace: stackTrace, name: 'ReelsSDK:DEBUG');
  }

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    log(message, error: error, stackTrace: stackTrace, name: 'ReelsSDK:ERROR');
  }

  @override
  void info(String message, {Object? error, StackTrace? stackTrace}) {
    log(message, error: error, stackTrace: stackTrace, name: 'ReelsSDK:INFO');
  }

  @override
  void warn(String message, {Object? error, StackTrace? stackTrace}) {
    log(message, error: error, stackTrace: stackTrace, name: 'ReelsSDK:WARN');
  }
}
