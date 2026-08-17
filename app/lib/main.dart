import 'package:flutter/material.dart';

import 'assessment_screen.dart';
import 'config.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Edpire Flutter example',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFD23B2B)),
        useMaterial3: true,
      ),
      home: Config.isConfigured ? const _Home() : const _NotConfigured(),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edpire example')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'One button, one screen. Tapping this mints a token on your server '
                'and opens the assessment in a WebView.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: const Text('Start assessment'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        AssessmentScreen(assessmentId: Config.assessmentId),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              _Detail(label: 'Token server', value: Config.tokenServer),
              _Detail(label: 'Assessment', value: Config.assessmentId),
              _Detail(label: 'SDK', value: Config.sdkVersion),
            ],
          ),
        ),
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  final String label;
  final String value;
  const _Detail({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text(
      '$label: $value',
      style: const TextStyle(fontSize: 12, color: Colors.black45),
    ),
  );
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.settings, size: 48),
          SizedBox(height: 16),
          Text('No assessment configured', style: TextStyle(fontSize: 20)),
          SizedBox(height: 12),
          SelectableText(
            'Run it with an assessment ID:\n\n'
            'flutter run \\\n'
            '  --dart-define=ASSESSMENT_ID=your-uuid \\\n'
            '  --dart-define=TOKEN_SERVER=http://10.0.2.2:8787',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ],
      ),
    ),
  );
}
