import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voztexto_ai/main.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('exibe a home e os quatro destinos principais', (tester) async {
    await tester.pumpWidget(const VozTextoApp());

    expect(find.text('VozTexto AI'), findsOneWidget);
    expect(find.text('Início'), findsWidgets);
    expect(find.text('Biblioteca'), findsWidgets);
    expect(find.text('Conversor'), findsWidgets);
    expect(find.text('Transcrição'), findsWidgets);
    expect(find.text('Histórico'), findsNothing);
  });

  testWidgets('abre as definições, muda o tema e persiste a preferência', (
    tester,
  ) async {
    await tester.pumpWidget(const VozTextoApp());
    await tester.tap(find.byTooltip('Definições'));
    await tester.pumpAndSettle();

    expect(find.text('Sistema'), findsOneWidget);
    expect(find.text('Claro'), findsOneWidget);
    expect(find.text('Escuro'), findsOneWidget);
    final settingsList = find
        .descendant(
          of: find.byType(Scaffold).last,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Estado do serviço online'),
      200,
      scrollable: settingsList,
    );
    expect(find.text('Estado do serviço online'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Pasta de destino do conversor'),
      200,
      scrollable: settingsList,
    );
    expect(find.text('Pasta de destino do conversor'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Escuro'),
      -200,
      scrollable: settingsList,
    );
    await tester.tap(find.text('Escuro'));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('theme_mode'), 'dark');
  });

  testWidgets('abre a biblioteca com separadores e criação de playlist', (
    tester,
  ) async {
    await tester.pumpWidget(const VozTextoApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Biblioteca'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Tudo'), findsOneWidget);
    expect(find.text('Favoritos'), findsOneWidget);
    expect(find.text('Playlists'), findsOneWidget);
    expect(find.text('A biblioteca está vazia'), findsOneWidget);

    await tester.tap(find.text('Playlists'));
    await tester.pumpAndSettle();

    expect(find.text('Criar playlist'), findsOneWidget);
    await tester.tap(find.text('Criar playlist'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Favoritas');
    await tester.tap(find.text('Criar'));
    await tester.pumpAndSettle();

    expect(find.text('Favoritas'), findsOneWidget);
    expect(find.text('0 itens'), findsOneWidget);
  });

  testWidgets('alterna blocos, lista e colunas e salva a preferência', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'library_tracks_v1',
      '[{"uri":"content://video/1","title":"Aula.mp4","kind":"video"}]',
    );

    await tester.pumpWidget(const VozTextoApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Biblioteca'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aula.mp4'), findsOneWidget);
    expect(find.byType(ListView), findsOneWidget);

    await tester.tap(find.text('Blocos'));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    expect(find.text('Aula.mp4'), findsOneWidget);
    expect(prefs.getString('library_view_mode_v1'), 'blocks');

    await tester.tap(find.text('Colunas'));
    await tester.pumpAndSettle();
    expect(find.byType(GridView), findsOneWidget);
    expect(prefs.getString('library_view_mode_v1'), 'columns');

    await tester.tap(find.text('Lista'));
    await tester.pumpAndSettle();
    expect(find.byType(ListView), findsOneWidget);
    expect(prefs.getString('library_view_mode_v1'), 'list');
  });

  testWidgets('abre o conversor com seleção de vídeo e áudio', (tester) async {
    await tester.pumpWidget(const VozTextoApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Conversor'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Conversor de áudio e vídeo'), findsOneWidget);
    expect(find.text('Vídeo MP4'), findsOneWidget);
    expect(find.text('Áudio'), findsOneWidget);
    expect(find.text('Selecionar vídeo MP4'), findsOneWidget);
    expect(find.textContaining('não é enviado'), findsOneWidget);
    expect(find.text('Áudio de vídeos sem converter'), findsOneWidget);
    expect(find.text('Escolher pasta de vídeos'), findsOneWidget);

    await tester.ensureVisible(find.text('Selecionar vídeo MP4'));
    await tester.tap(find.text('Selecionar vídeo MP4'));
    await tester.pumpAndSettle();

    expect(find.text('Galeria'), findsOneWidget);
    expect(find.text('Arquivos'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Áudio'));
    await tester.tap(find.text('Áudio'));
    await tester.pumpAndSettle();

    expect(find.text('Selecionar ficheiro de áudio'), findsOneWidget);
  });

  testWidgets('abre transcrição e tradução com troca de idiomas', (
    tester,
  ) async {
    await tester.pumpWidget(const VozTextoApp());
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Transcrição'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Transcrever áudio'), findsOneWidget);
    expect(find.text('Selecionar ficheiro de áudio'), findsOneWidget);

    await tester.tap(find.text('Tradução'));
    await tester.pumpAndSettle();

    expect(find.text('Texto para traduzir'), findsOneWidget);
    expect(find.text('Traduzir online'), findsOneWidget);
    expect(find.byTooltip('Inverter idiomas'), findsOneWidget);
  });
}
