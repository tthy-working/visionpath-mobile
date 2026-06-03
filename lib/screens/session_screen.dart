import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/detection.dart';
import '../providers/app_state.dart';
import '../theme.dart';

class SessionScreen extends StatelessWidget {
  const SessionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) async {
        await context.read<AppState>().stopSession();
        if (context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Consumer<AppState>(
            builder: (context, state, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(state: state),
                Expanded(child: _ObjectList(objects: state.objects)),
                _StopButton(onStop: () async {
                  await context.read<AppState>().stopSession();
                  if (context.mounted) Navigator.of(context).pop();
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────── Top bar ───────────────────────

class _TopBar extends StatelessWidget {
  final AppState state;
  const _TopBar({required this.state});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Row(
        children: [
          if (state.isDemoMode) ...[
            _DemoBadge(),
          ] else ...[
            _PulseDot(),
            const SizedBox(width: 8),
            Semantics(
              label: 'Detection active',
              child: const Text(
                'DETECTING',
                style: TextStyle(
                  color: AppTheme.success,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.5,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (state.fps > 0)
            Text(
              '${state.fps.toStringAsFixed(0)} FPS',
              style: const TextStyle(
                  color: AppTheme.textSecondary, fontSize: 14),
            ),
        ],
      ),
    );
  }
}

class _DemoBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primary.withOpacity(0.6), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.science_outlined,
              color: AppTheme.primary, size: 15),
          const SizedBox(width: 5),
          const Text(
            'DEMO MODE',
            style: TextStyle(
              color: AppTheme.primary,
              fontSize: 13,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(_ctrl);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _anim,
      child: Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          color: AppTheme.success,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ─────────────────────── Object list ───────────────────────

class _ObjectList extends StatelessWidget {
  final List<DetectedObject> objects;
  const _ObjectList({required this.objects});

  @override
  Widget build(BuildContext context) {
    if (objects.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.visibility_off_outlined,
                size: 72, color: AppTheme.textSecondary.withOpacity(0.4)),
            const SizedBox(height: 16),
            Semantics(
              label: 'No objects detected. Area appears clear.',
              child: const Text(
                'Area clear',
                style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 26,
                    fontWeight: FontWeight.w300),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      itemCount: objects.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => _ObjectTile(object: objects[i]),
    );
  }
}

class _ObjectTile extends StatelessWidget {
  final DetectedObject object;
  const _ObjectTile({required this.object});

  @override
  Widget build(BuildContext context) {
    final isHazard = object.source == DetectionSource.gemini;
    final accentColor = isHazard ? AppTheme.geminiBlue : AppTheme.yoloGreen;
    final confidencePct = (object.confidence * 100).toInt();

    return Semantics(
      label:
          '${object.label}, ${object.positionText}, $confidencePct% confidence',
      child: Container(
        padding: const EdgeInsets.fromLTRB(0, 14, 16, 14),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: accentColor.withOpacity(0.25), width: 1.5),
        ),
        child: Row(
          children: [
            // Left accent bar
            Container(
              width: 4,
              height: 52,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Label + position
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    object.label.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    object.positionText,
                    style: const TextStyle(
                        fontSize: 16, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            // Confidence + source badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$confidencePct%',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: accentColor),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    isHazard ? 'AI' : 'YOLO',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: accentColor.withOpacity(0.85),
                        letterSpacing: 1),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────── Stop button ───────────────────────

class _StopButton extends StatelessWidget {
  final VoidCallback onStop;
  const _StopButton({required this.onStop});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
      child: Semantics(
        button: true,
        label: 'Stop detection session',
        child: ElevatedButton.icon(
          onPressed: onStop,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.danger,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(68),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18)),
          ),
          icon: const Icon(Icons.stop_circle_outlined, size: 28),
          label: const Text('Stop Session',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}
