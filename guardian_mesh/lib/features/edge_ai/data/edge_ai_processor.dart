// Conditional Export Pattern
export 'edge_ai_web.dart'
  if (dart.library.io) 'edge_ai_native.dart';
