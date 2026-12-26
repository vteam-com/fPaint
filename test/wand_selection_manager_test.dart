import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fpaint/providers/app_provider.dart';
import 'package:fpaint/providers/fill_service.dart';

void main() {
  group('WandSelectionManager', () {
    test('starts idle with no pending request and no cache', () {
      final WandSelectionManager manager = WandSelectionManager();

      expect(manager.isInProgress, isFalse);
      expect(manager.hasPendingRequest, isFalse);
      expect(manager.cachedImageData(0), isNull);
    });

    test('queueRequest stores the request and makes older tickets stale', () {
      final WandSelectionManager manager = WandSelectionManager();
      manager.queueRequest(position: const Offset(1, 1), sampleAllLayers: false);
      final int first = manager.takePendingRequest()!.version;

      manager.queueRequest(position: const Offset(4, 6), sampleAllLayers: true);

      expect(manager.hasPendingRequest, isTrue);
      expect(manager.isRequestCurrent(first), isFalse);

      final WandSelectionRequest? request = manager.takePendingRequest();
      expect(request!.position, const Offset(4, 6));
      expect(request.sampleAllLayers, isTrue);
      expect(manager.isRequestCurrent(request.version), isTrue);
    });

    test('takePendingRequest returns the queued request once then null', () {
      final WandSelectionManager manager = WandSelectionManager();
      manager.queueRequest(position: const Offset(1, 2), sampleAllLayers: false);

      final WandSelectionRequest? request = manager.takePendingRequest();

      expect(request, isNotNull);
      expect(request!.position, const Offset(1, 2));
      expect(request.sampleAllLayers, isFalse);
      expect(manager.isRequestCurrent(request.version), isTrue);
      expect(manager.hasPendingRequest, isFalse);
      expect(manager.takePendingRequest(), isNull);
    });

    test('cancelPendingRequest clears the queue and invalidates in-flight results', () {
      final WandSelectionManager manager = WandSelectionManager();
      manager.queueRequest(position: const Offset(3, 3), sampleAllLayers: true);
      manager.cancelPendingRequest();
      expect(manager.hasPendingRequest, isFalse);

      manager.queueRequest(position: const Offset(3, 3), sampleAllLayers: true);
      final int inFlight = manager.takePendingRequest()!.version;
      expect(manager.isRequestCurrent(inFlight), isTrue);
      manager.cancelPendingRequest();
      expect(manager.isRequestCurrent(inFlight), isFalse);
    });

    test('cache round-trips data only while the signature matches', () {
      final WandSelectionManager manager = WandSelectionManager();
      final Uint8List pixels = Uint8List.fromList(<int>[1, 2, 3, 4]);

      manager.storeCache(signature: 42, pixels: pixels, width: 1, height: 1);

      final FillImageData? hit = manager.cachedImageData(42);
      expect(hit, isNotNull);
      expect(hit!.pixels, same(pixels));
      expect(hit.width, 1);
      expect(hit.height, 1);

      expect(manager.cachedImageData(43), isNull);
    });

    test('reset clears both the queue and the cache', () {
      final WandSelectionManager manager = WandSelectionManager();
      manager.queueRequest(position: const Offset(5, 5), sampleAllLayers: false);
      manager.storeCache(
        signature: 7,
        pixels: Uint8List.fromList(<int>[0, 0, 0, 0]),
        width: 1,
        height: 1,
      );

      manager.reset();

      expect(manager.hasPendingRequest, isFalse);
      expect(manager.cachedImageData(7), isNull);
    });
  });
}
