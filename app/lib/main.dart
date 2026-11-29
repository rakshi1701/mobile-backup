import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

void main() => runApp(
  const MaterialApp(title: 'Phone Backup', home: SpikePage()),
);

/// Sprint 0 spike screen; replaced in Sprint 1.
class SpikePage extends StatefulWidget {
  const SpikePage({super.key});

  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  static const _channel = MethodChannel('spike');
  static const _actions = {
    'status': 'Status',
    'allFiles': '1. All-files access',
    'mediaPermissions': '2. Media and location',
    'scan': '3. Scan',
    'gps': '4. GPS check',
    'pick': '5. Pick destination',
    'copy': '6. Copy largest video',
    'verify': '7. Verify after replug',
  };

  bool _busy = false;
  String _progress = '';
  String _log = '';

  @override
  void initState() {
    super.initState();
    _channel.setMethodCallHandler((call) async {
      if (mounted && call.method == 'progress') {
        setState(() => _progress = call.arguments as String);
      }
    });
    _run('status');
  }

  Future<void> _run(String method) async {
    setState(() => _busy = true);
    String text;
    try {
      text = await _channel.invokeMethod<String>(method) ?? '';
    } on PlatformException catch (e) {
      text = 'FAILED: ${e.message}';
    }
    // Also goes to logcat (tag "flutter"), so results can be read with adb.
    // ignore: avoid_print
    print('SPIKE [${_actions[method]}]\n$text');
    if (!mounted) return;
    setState(() {
      _busy = false;
      _progress = '';
      _log = '[${_actions[method]}]\n$text\n\n$_log';
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Sprint 0 spikes')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in _actions.entries)
                FilledButton(
                  onPressed: _busy ? null : () => _run(a.key),
                  child: Text(a.value),
                ),
            ],
          ),
          if (_busy) const LinearProgressIndicator(),
          Text(_progress),
          SelectableText(_log),
        ],
      ),
    ),
  );
}
