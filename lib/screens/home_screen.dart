import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../theme.dart';
import 'session_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AppState>(
          builder: (context, state, _) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(state: state),
                  const Spacer(flex: 2),
                  _StatusSection(state: state),
                  const Spacer(flex: 3),
                  _ActionSection(state: state),
                  const SizedBox(height: 12),
                  _SettingsButton(),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// ─────────────────────── Header ───────────────────────

class _Header extends StatelessWidget {
  final AppState state;
  const _Header({required this.state});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.primary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.visibility_rounded,
              color: AppTheme.onPrimary, size: 26),
        ),
        const SizedBox(width: 12),
        Text('VisionPath',
            style: Theme.of(context).textTheme.headlineMedium),
        const Spacer(),
        if (state.isConnected) const _ConnectedBadge(),
      ],
    );
  }
}

class _ConnectedBadge extends StatelessWidget {
  const _ConnectedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppTheme.success.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.success.withOpacity(0.6), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
                color: AppTheme.success, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          const Text('Connected',
              style: TextStyle(
                  color: AppTheme.success,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ─────────────────────── Status section ───────────────────────

class _StatusSection extends StatelessWidget {
  final AppState state;
  const _StatusSection({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StatusIcon(status: state.status),
        const SizedBox(height: 20),
        Semantics(
          label: state.statusMessage,
          child: Text(
            state.statusMessage,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppTheme.textSecondary,
                ),
            textAlign: TextAlign.center,
          ),
        ),
        if (state.status == AppStatus.scanning) ...[
          const SizedBox(height: 20),
          const SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
                strokeWidth: 3, color: AppTheme.primary),
          ),
        ],
        if (state.scanResults.isNotEmpty && !state.isConnected) ...[
          const SizedBox(height: 28),
          _DeviceList(state: state),
        ],
      ],
    );
  }
}

class _StatusIcon extends StatelessWidget {
  final AppStatus status;
  const _StatusIcon({required this.status});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (status) {
      case AppStatus.connected:
      case AppStatus.active:
        icon = Icons.bluetooth_connected_rounded;
        color = AppTheme.success;
        break;
      case AppStatus.scanning:
        icon = Icons.bluetooth_searching_rounded;
        color = AppTheme.primary;
        break;
      case AppStatus.connecting:
        icon = Icons.bluetooth_rounded;
        color = AppTheme.primary;
        break;
      case AppStatus.error:
        icon = Icons.error_outline_rounded;
        color = AppTheme.danger;
        break;
      default:
        icon = Icons.bluetooth_rounded;
        color = AppTheme.textSecondary;
    }

    return Icon(icon, size: 88, color: color);
  }
}

// ─────────────────────── Device list ───────────────────────

class _DeviceList extends StatelessWidget {
  final AppState state;
  const _DeviceList({required this.state});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Nearby Devices',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 10),
        ...state.scanResults.map((r) => _DeviceTile(
              result: r,
              onTap: () =>
                  context.read<AppState>().connectToDevice(r.device),
            )),
      ],
    );
  }
}

class _DeviceTile extends StatelessWidget {
  final ScanResult result;
  final VoidCallback onTap;
  const _DeviceTile({required this.result, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final name = result.device.platformName.isEmpty
        ? 'VisionPath Device'
        : result.device.platformName;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        label: 'Connect to $name',
        child: Material(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(Icons.bluetooth_rounded,
                      color: AppTheme.primary, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(name,
                        style: const TextStyle(
                            fontSize: 18,
                            color: AppTheme.textPrimary,
                            fontWeight: FontWeight.w600)),
                  ),
                  const Icon(Icons.chevron_right_rounded,
                      color: AppTheme.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────── Action section ───────────────────────

class _ActionSection extends StatelessWidget {
  final AppState state;
  const _ActionSection({required this.state});

  @override
  Widget build(BuildContext context) {
    if (state.status == AppStatus.connecting) {
      return const Column(
        children: [
          SizedBox(
            width: 36,
            height: 36,
            child: CircularProgressIndicator(
                strokeWidth: 3, color: AppTheme.primary),
          ),
          SizedBox(height: 14),
          Text('Connecting…',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
        ],
      );
    }

    if (state.isConnected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: 'Start detection session',
            child: ElevatedButton.icon(
              onPressed: () async {
                await context.read<AppState>().startSession();
                if (context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const SessionScreen()),
                  );
                }
              },
              icon: const Icon(Icons.play_circle_outline_rounded, size: 28),
              label: const Text('Start Session'),
            ),
          ),
          const SizedBox(height: 10),
          Semantics(
            button: true,
            label: 'Disconnect from device',
            child: TextButton.icon(
              onPressed: () => context.read<AppState>().disconnect(),
              icon: const Icon(Icons.bluetooth_disabled_rounded,
                  color: AppTheme.textSecondary, size: 20),
              label: const Text('Disconnect',
                  style: TextStyle(
                      color: AppTheme.textSecondary, fontSize: 16)),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: 'Find VisionPath device via Bluetooth',
          child: ElevatedButton.icon(
            onPressed: state.status == AppStatus.scanning
                ? null
                : () => context.read<AppState>().startScan(),
            icon: const Icon(Icons.bluetooth_searching_rounded, size: 28),
            label: const Text('Find Device'),
          ),
        ),
        const SizedBox(height: 12),
        // Demo mode — visible when no device is connected
        if (state.status != AppStatus.scanning)
          Semantics(
            button: true,
            label: 'Try demo mode without a device',
            child: OutlinedButton.icon(
              onPressed: () async {
                await context.read<AppState>().startDemoSession();
                if (context.mounted) {
                  await Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const SessionScreen()),
                  );
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.primary, width: 1.5),
                minimumSize: const Size.fromHeight(68),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18)),
                textStyle: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w600),
              ),
              icon: const Icon(Icons.play_circle_outline_rounded, size: 26),
              label: const Text('Try Demo'),
            ),
          ),
        const SizedBox(height: 4),
        if (state.status != AppStatus.scanning)
          const Text(
            'Simulates live detections — no device needed',
            textAlign: TextAlign.center,
            style: TextStyle(
                color: AppTheme.textSecondary, fontSize: 13),
          ),
      ],
    );
  }
}

// ─────────────────────── Settings link ───────────────────────

class _SettingsButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Open settings',
      child: TextButton.icon(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SettingsScreen()),
        ),
        icon: const Icon(Icons.settings_outlined,
            color: AppTheme.textSecondary, size: 20),
        label: const Text('Settings',
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
      ),
    );
  }
}
