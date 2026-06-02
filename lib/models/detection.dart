enum DetectionSource { yolo, gemini }

class DetectedObject {
  final int id;
  final String label;
  final double confidence;
  final DetectionSource source;
  final String position;
  final DateTime timestamp;

  DetectedObject({
    required this.id,
    required this.label,
    required this.confidence,
    required this.source,
    required this.position,
    required this.timestamp,
  });

  factory DetectedObject.fromJson(Map<String, dynamic> json) {
    return DetectedObject(
      id: (json['id'] as num?)?.toInt() ?? 0,
      label: json['label'] as String? ?? 'unknown',
      confidence: (json['conf'] as num?)?.toDouble() ?? 0.0,
      source: json['src'] == 'g' ? DetectionSource.gemini : DetectionSource.yolo,
      position: json['pos'] as String? ?? 'ahead',
      timestamp: DateTime.now(),
    );
  }

  String get positionText {
    switch (position) {
      case 'left':
        return 'on your left';
      case 'right':
        return 'on your right';
      case 'close':
        return 'very close';
      default:
        return 'ahead';
    }
  }

  String get announcement => '$label $positionText';
}

class DetectionFrame {
  final List<DetectedObject> objects;
  final double fps;
  final DateTime timestamp;

  DetectionFrame({
    required this.objects,
    required this.fps,
    required this.timestamp,
  });

  factory DetectionFrame.fromJson(Map<String, dynamic> json) {
    final raw = json['objects'] as List<dynamic>? ?? [];
    final objects = raw
        .whereType<Map<String, dynamic>>()
        .map(DetectedObject.fromJson)
        .toList();

    return DetectionFrame(
      objects: objects,
      fps: (json['fps'] as num?)?.toDouble() ?? 0.0,
      timestamp: DateTime.now(),
    );
  }
}
