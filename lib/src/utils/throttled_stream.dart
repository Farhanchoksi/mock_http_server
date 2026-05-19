import 'dart:async';
import 'dart:math';

/// A [StreamTransformer] that throttles byte streams (List of integers)
/// to simulate custom network bandwidth (e.g. 56 Kbps, slow 3G).
class ThrottledStreamTransformer
    extends StreamTransformerBase<List<int>, List<int>> {
  /// The maximum number of bytes allowed to pass through per second.
  final int bytesPerSecond;

  /// Creates a transformer with a specified [bytesPerSecond] limit.
  const ThrottledStreamTransformer(this.bytesPerSecond)
      : assert(bytesPerSecond > 0, 'bytesPerSecond must be greater than zero.');

  @override
  Stream<List<int>> bind(Stream<List<int>> stream) {
    final controller = StreamController<List<int>>(sync: true);
    StreamSubscription<List<int>>? subscription;

    controller.onListen = () {
      subscription = stream.listen(
        (data) async {
          // Pause incoming stream chunk delivery during micro-throttling pauses
          subscription?.pause();

          try {
            int offset = 0;
            // Split chunks into sub-chunks of 1KB to ensure smooth delivery pacing
            const int subChunkSizeLimit = 1024;

            while (offset < data.length) {
              if (controller.isClosed) return;

              final int remaining = data.length - offset;
              final int subChunkSize = min(subChunkSizeLimit, remaining);
              final List<int> subChunk =
                  data.sublist(offset, offset + subChunkSize);

              // Calculate required delay for this sub-chunk
              // Formula: delaySeconds = bytes / bytesPerSecond
              final double delayMs = (subChunkSize / bytesPerSecond) * 1000.0;

              if (delayMs > 0) {
                await Future<void>.delayed(
                    Duration(microseconds: (delayMs * 1000).round()));
              }

              controller.add(subChunk);
              offset += subChunkSize;
            }
          } catch (e, s) {
            controller.addError(e, s);
          } finally {
            if (subscription?.isPaused ?? false) {
              subscription?.resume();
            }
          }
        },
        onError: controller.addError,
        onDone: controller.close,
        cancelOnError: true,
      );
    };

    controller.onPause = () => subscription?.pause();
    controller.onResume = () => subscription?.resume();
    controller.onCancel = () => subscription?.cancel();

    return controller.stream;
  }
}
