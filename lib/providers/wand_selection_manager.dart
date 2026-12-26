part of 'app_provider.dart';

/// Owns the magic-wand selection request queue and the rasterized source cache.
///
/// Extracting this state out of `AppProvider` keeps wand request sequencing and
/// pixel caching together as a single, testable responsibility instead of a
/// loose cluster of public fields on the app-wide provider.
class WandSelectionManager implements WandSourceCache {
  /// Whether a magic-wand computation is currently running.
  bool isInProgress = false;

  final StaleRequestGuard _requests = StaleRequestGuard();
  Offset? _pendingPosition;
  bool _pendingSampleAllLayers = false;

  int _cachedSignature = -AppMath.one;
  Uint8List? _cachedPixels;
  int _cachedWidth = AppMath.zero;
  int _cachedHeight = AppMath.zero;
  double _cachedCanvasScaleX = AppVisual.full;
  double _cachedCanvasScaleY = AppVisual.full;

  /// Whether [version] belongs to the latest queued request.
  bool isRequestCurrent(int version) => _requests.isCurrent(version);

  /// Whether a request is waiting to be processed.
  bool get hasPendingRequest => _pendingPosition != null;

  /// Queues a new request, invalidating any older in-flight result.
  void queueRequest({
    required Offset position,
    required bool sampleAllLayers,
  }) {
    _requests.begin();
    _pendingPosition = position;
    _pendingSampleAllLayers = sampleAllLayers;
  }

  /// Takes the queued request (if any), clearing it from the queue.
  WandSelectionRequest? takePendingRequest() {
    final Offset? position = _pendingPosition;
    if (position == null) {
      return null;
    }
    final WandSelectionRequest request = WandSelectionRequest(
      position: position,
      sampleAllLayers: _pendingSampleAllLayers,
      version: _requests.current,
    );
    _pendingPosition = null;
    _pendingSampleAllLayers = false;
    return request;
  }

  /// Invalidates any queued request without touching the cached raster.
  void cancelPendingRequest() {
    _requests.invalidate();
    _pendingPosition = null;
    _pendingSampleAllLayers = false;
  }

  /// Fully resets the queue and drops the cached source raster.
  void reset() {
    cancelPendingRequest();
    clearCache();
  }

  /// Drops the cached source raster so the next request re-samples pixels.
  void clearCache() {
    _cachedSignature = -AppMath.one;
    _cachedPixels = null;
    _cachedWidth = AppMath.zero;
    _cachedHeight = AppMath.zero;
    _cachedCanvasScaleX = AppVisual.full;
    _cachedCanvasScaleY = AppVisual.full;
  }

  /// Returns the cached source data when [signature] still matches, else null.
  @override
  FillImageData? cachedImageData(int signature) {
    if (signature == _cachedSignature &&
        _cachedPixels != null &&
        _cachedWidth > AppMath.zero &&
        _cachedHeight > AppMath.zero) {
      return FillImageData(
        pixels: _cachedPixels!,
        width: _cachedWidth,
        height: _cachedHeight,
        canvasScaleX: _cachedCanvasScaleX,
        canvasScaleY: _cachedCanvasScaleY,
      );
    }
    return null;
  }

  /// Stores freshly rasterized source pixels under [signature].
  @override
  void storeCache({
    required int signature,
    required Uint8List pixels,
    required int width,
    required int height,
    double canvasScaleX = AppVisual.full,
    double canvasScaleY = AppVisual.full,
  }) {
    _cachedSignature = signature;
    _cachedPixels = pixels;
    _cachedWidth = width;
    _cachedHeight = height;
    _cachedCanvasScaleX = canvasScaleX;
    _cachedCanvasScaleY = canvasScaleY;
  }
}
