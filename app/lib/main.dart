import 'package:flutter/material.dart';

import 'assessment_screen.dart';
import 'config.dart';
import 'token_service.dart';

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
      home: const HomeScreen(),
    );
  }
}

/// Lists the assessments your server offers, and opens the one you tap.
///
/// This is the whole point of the screen: **you never type an Edpire ID.** Your
/// server knows them, this list shows titles, and the ID travels invisibly from
/// the tap into the token request. Build the same thing in your own admin and
/// nobody on your team will ever paste a UUID.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AssessmentSummary>? _assessments;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _error = null;
      _assessments = null;
    });
    try {
      final list = await listAssessments();
      if (mounted) setState(() => _assessments = list);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _open(String assessmentId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssessmentScreen(assessmentId: assessmentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edpire example'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
            onPressed: _load,
          ),
        ],
      ),
      body: _buildBody(),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Text(
            'Token server: ${Config.tokenServer}   ·   SDK ${Config.sdkVersion}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.black45),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_error != null) return _ErrorState(message: _error!, onRetry: _load);

    if (_assessments == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Asking your server what is published...'),
          ],
        ),
      );
    }

    if (_assessments!.isEmpty) return _EmptyState(onRetry: _load);

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _assessments!.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        if (i == 0) {
          return const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text(
              'Published in your organisation. Tap one to play it.',
              style: TextStyle(color: Colors.black54),
            ),
          );
        }
        final a = _assessments![i - 1];
        return Card(
          margin: EdgeInsets.zero,
          child: ListTile(
            title: Text(a.title),
            subtitle: a.exerciseCount == null
                ? null
                : Text('${a.exerciseCount} exercise(s)'),
            trailing: const Icon(Icons.play_arrow),
            onTap: () => _open(a.id),
          ),
        );
      },
    );
  }
}

/// Shown when the organisation has nothing published yet.
///
/// This is a real first-run state, not an error: a brand new org has no
/// assessments, and the fix is in Edpire rather than in this app.
class _EmptyState extends StatelessWidget {
  final VoidCallback onRetry;
  const _EmptyState({required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.library_books_outlined,
            size: 52,
            color: Colors.black26,
          ),
          const SizedBox(height: 18),
          const Text(
            'Nothing published yet',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          const Text(
            'This organisation has no published assessments, so there is nothing '
            'for the app to open.\n\n'
            'Create one in Edpire, publish it, then reload. A draft will not '
            'appear here: only published assessments can be played.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, height: 1.45),
          ),
          const SizedBox(height: 22),
          const SelectableText(
            'docs.edpire.com/quickstart',
            style: TextStyle(fontFamily: 'monospace', fontSize: 13),
          ),
          const SizedBox(height: 18),
          FilledButton.icon(
            icon: const Icon(Icons.refresh),
            label: const Text('Reload'),
            onPressed: onRetry,
          ),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48, color: Colors.red),
          const SizedBox(height: 16),
          SelectableText(message, textAlign: TextAlign.center),
          const SizedBox(height: 22),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}
