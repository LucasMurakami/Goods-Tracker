/// States and guidance levels for the camera scanning flow state machine.
library;

/// Represents the distinct, mutually exclusive states of the camera flow.
enum CameraFlowState {
  /// Hardware is released, no frames are processed. Active when widget is paused or inactive.
  idle,

  /// Camera hardware is being acquired and initialized (0 to 3.2s).
  initializing,

  /// Initialization is taking longer than expected (> 3.2s, e.g. CameraX retry on emulator).
  initializingTakingLonger,

  /// Camera preview is live, image stream is active, scanning for codes.
  scanning,

  /// Candidate detected in frame 1, awaiting frame 2 confirmation (amber viewfinder).
  stabilizing,

  /// Code confirmed (2-frame stability or high confidence OCR).
  /// Viewfinder turns green, callback invoked, frame processing locked during cooldown.
  detected,

  /// Camera hardware error, no cameras available, or initialization timed out (>= 14s).
  error,
}

/// Extensions on [CameraFlowState] for expressive state queries.
extension CameraFlowStateX on CameraFlowState {
  bool get isIdle => this == CameraFlowState.idle;
  bool get isInitializing =>
      this == CameraFlowState.initializing || this == CameraFlowState.initializingTakingLonger;
  bool get isScanning => this == CameraFlowState.scanning;
  bool get isStabilizing => this == CameraFlowState.stabilizing;
  bool get isDetected => this == CameraFlowState.detected;
  bool get isError => this == CameraFlowState.error;

  /// True when the camera hardware preview is active and visible.
  bool get isLivePreview =>
      this == CameraFlowState.scanning ||
      this == CameraFlowState.stabilizing ||
      this == CameraFlowState.detected;

  /// True when camera image frames should be fed to MLKit detectors.
  bool get canProcessFrames =>
      this == CameraFlowState.scanning || this == CameraFlowState.stabilizing;
}

/// Represents the progressive guidance levels during active scanning.
enum GuidanceLevel {
  /// Standard prompt for the active scanner mode.
  standard,

  /// 6s elapsed without detecting any code candidate in the viewfinder.
  noCodeSeen,

  /// 15s elapsed without capture; offers torch or manual input hint.
  trouble,
}
