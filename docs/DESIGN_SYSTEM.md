# Sistema Visual — VozTexto AI 2.0

## Direção estética

Estilo **Cinematográfico + Azul moderno**, construído sobre **Flutter Material 3** com foco em legibilidade, hierarquia visual clara e baixo custo de renderização em dispositivos Android modestos.

## Paleta oficial (`AppColors`)

Definida em [app_colors.dart](file:///home/tchali/Meus-projetos/voztexto_ai/lib/core/constants/app_colors.dart):

| Token | Hex | Utilização |
| :--- | :--- | :--- |
| `midnight` | `#080F1E` | Fundo principal do tema escuro |
| `navy` | `#111D32` | Superfície de cartões e barras no tema escuro |
| `elevatedNavy` | `#192943` | Superfície elevada no tema escuro |
| `darkInk` | `#F1F5F9` | Texto principal no tema escuro |
| `lightCanvas` | `#F4F7FC` | Fundo principal do tema claro |
| `lightSurface` | `#FFFFFF` | Superfície de cartões e barras no tema claro |
| `lightInk` | `#14213A` | Texto principal no tema claro |
| `blue` | `#2563EB` | Cor primária (ações principais, destaques e seleção) |
| `sky` | `#38BDF8` | Cor secundária / acento luminoso |
| `border` | `#DCE5F2` | Contornos subtis no tema claro (`#263954` no escuro) |

## Temas e persistência (`AppTheme` e `VozTextoApp`)

- Definidos em [app_theme.dart](file:///home/tchali/Meus-projetos/voztexto_ai/lib/core/config/app_theme.dart) via `ColorScheme.fromSeed(seedColor: AppColors.blue, ...)`.
- Modos suportados: `ThemeMode.system` (por omissão), `ThemeMode.light` e `ThemeMode.dark`.
- A seleção manual feita em [SettingsPage](file:///home/tchali/Meus-projetos/voztexto_ai/lib/features/settings/presentation/settings_page.dart) é persistida em `SharedPreferences` sob a chave `'theme_mode'`.

## Tipografia, superfícies e componentes

- **Cartões (`CardThemeData`)**: elevação `0`, cantos arredondados com raio `20` e contorno de `1 px` (`border`). Contentores principais de ecrãs usam raio `24` e caixas internas raio `14`–`18`.
- **Campos de formulário (`InputDecorationTheme`)**: preenchimento sólido com `surface`, bordas arredondadas com raio `14`.
- **Barra de navegação (`NavigationBarThemeData`)**: fundo `surface`, elevação `0` e indicador com `AppColors.blue.withValues(alpha: 0.14)`.
- **Tipografia**:
  - `headlineSmall`: `27`, `FontWeight.w700`, altura `1.2`.
  - `titleMedium`: `FontWeight.w700`.
  - `bodyMedium`: cor atenuada (`#65738B` no claro, `#AAB8CC` no escuro) e altura `1.45`.
- **Regras visuais aplicadas**: sem excesso de gradientes, sem efeitos de vidro nem animações pesadas; todos os ícones e estados usam `Theme.of(context).colorScheme`.
