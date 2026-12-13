import 'package:material_ui/material_ui.dart';

import '../../translation/presentation/translation_screen.dart';
import '../screens/transcription_screen.dart';

class TranscriptionPage extends StatefulWidget {
  const TranscriptionPage({super.key});

  @override
  State<TranscriptionPage> createState() => _TranscriptionPageState();
}

class _TranscriptionPageState extends State<TranscriptionPage> {
  String _translationDraft = '';

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) => Column(
          children: [
            const TabBar(
              tabs: [
                Tab(text: 'Transcrição', icon: Icon(Icons.graphic_eq_rounded)),
                Tab(text: 'Tradução', icon: Icon(Icons.translate_rounded)),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  TranscriptionScreen(
                    onTranslate: (text) {
                      setState(() => _translationDraft = text);
                      DefaultTabController.of(context).animateTo(1);
                    },
                  ),
                  TranslationScreen(initialText: _translationDraft),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
