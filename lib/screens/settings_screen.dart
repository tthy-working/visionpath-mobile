import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded,
              color: AppTheme.primary),
          onPressed: () => Navigator.of(context).pop(),
          tooltip: 'Back',
        ),
      ),
      body: Consumer<AppState>(
        builder: (context, state, _) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            _sectionLabel('Audio'),
            _SpeechRateCard(state: state),
            const SizedBox(height: 28),
            _sectionLabel('Device'),
            _DeviceCard(state: state),
            const SizedBox(height: 28),
            _sectionLabel('About'),
            const _AboutCard(),
          ],
        ),
      ),
    );
  }

  static Widget _sectionLabel(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: AppTheme.primary,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            letterSpacing: 2.5,
          ),
        ),
      );
}

// ─────────────────────── Speech rate ───────────────────────

class _SpeechRateCard extends StatelessWidget {
  final AppState state;
  const _SpeechRateCard({required this.state});

  String get _label {
    if (state.speechRate < 0.42) return 'Slow';
    if (state.speechRate < 0.65) return 'Normal';
    return 'Fast';
  }

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Speech Speed',
                  style: TextStyle(
                      fontSize: 18,
                      color: AppTheme.textPrimary,
                      fontWeight: FontWeight.w600)),
              Text(_label,
                  style: const TextStyle(
                      fontSize: 16,
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          Semantics(
            label: 'Speech speed slider, currently $_label',
            child: Slider(
              value: state.speechRate,
              min: 0.3,
              max: 1.0,
              divisions: 14,
              onChanged: (v) => context.read<AppState>().setSpeechRate(v),
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Slow',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
              Text('Fast',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────── Device card ───────────────────────

class _DeviceCard extends StatelessWidget {
  final AppState state;
  const _DeviceCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return _Card(
      child: Column(
        children: [
          _InfoRow(
            label: 'Status',
            value: state.isConnected ? 'Connected' : 'Disconnected',
            valueColor:
                state.isConnected ? AppTheme.success : AppTheme.danger,
          ),
          if (state.isConnected) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Semantics(
              button: true,
              label: 'Disconnect from VisionPath device',
              child: SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  onPressed: () {
                    context.read<AppState>().disconnect();
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.bluetooth_disabled_rounded,
                      color: AppTheme.danger),
                  label: const Text('Disconnect Device',
                      style: TextStyle(
                          color: AppTheme.danger,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow(
      {required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(
                color: AppTheme.textSecondary, fontSize: 16)),
        Text(value,
            style: TextStyle(
                color: valueColor ?? AppTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600)),
      ],
    );
  }
}

// ─────────────────────── About card ───────────────────────

class _AboutCard extends StatelessWidget {
  const _AboutCard();

  @override
  Widget build(BuildContext context) {
    return const _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.visibility_rounded,
                  color: AppTheme.primary, size: 34),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('VisionPath',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary)),
                  Text('Assistive Vision System',
                      style: TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary)),
                ],
              ),
            ],
          ),
          SizedBox(height: 14),
          Text(
            'VisionPath uses YOLOv8 and Google Gemini AI to detect '
            'objects and safety hazards in real time, helping '
            'visually impaired individuals navigate safely.',
            style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary,
                height: 1.65),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────── Shared card wrapper ───────────────────────

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}
