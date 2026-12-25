import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides the current local clock callback used by services and screens.
final Provider<DateTime Function()> clockProvider =
    Provider<DateTime Function()>((Ref ref) => DateTime.now);
