import 'package:hooks_riverpod/misc.dart';

Future<T?> futureOrNullOnProviderDisposed<T>(Future<T> future) async {
  try {
    return await future;
  } on ProviderDisposedException {
    return null;
  }
}
