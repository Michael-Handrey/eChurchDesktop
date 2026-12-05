# ⛪ eChurch Desktop - Arquitetura e Stack

Este documento define as diretrizes tecnológicas, arquiteturais e a estrutura de pastas do projeto de gestão de igreja (Desktop).

## 🛠 Tech Stack

* **Framework:** Flutter 3.50.1 (fixado via FVM em `.fvmrc`)

* **Linguagem:** Dart 3.14.0 (Restrição SDK: `^3.14.0`)

* **Arquitetura:** MVVM (Model-View-ViewModel) + Repository Pattern

* **Gerenciamento de Estado (UI):** `ChangeNotifier` e `ValueNotifier`

* **Injeção de Dependências (DI):** `provider` (Injeção via construtor, sem Service Locators globais)

* **Roteamento e Navegação:** `go_router` (com suporte a Route Guards reativos para proteção de rotas)

* **Requisições HTTP:** `dio`

* **Modelagem de Dados:** `json_serializable` (Serialização seguras)

* **Design System (UI):** `material_ui` (Pacote desacoplado do Flutter core para componentes visuais e temas Material).

## 📐 Princípios de Clean Code (UI)

1. **Proibido retornar Widgets em métodos:** Não utilizar métodos como `Widget _buildHeader()`.

2. **Componentização estrita:** Toda parte reutilizável ou com estado independente da interface deve ser extraída para uma classe própria (ex: estendendo `StatelessWidget` ou `StatefulWidget`).

3. **Uso de `const`:** Maximizar o uso de construtores constantes para otimizar a árvore de renderização do Flutter.

4. **Responsabilidades:** A `View` apenas exibe o estado e capta ações. A regra de negócio da tela e o controle de estado residem no `ViewModel`. O acesso a dados reside no `Repository`.

## 📂 Estrutura de Pastas (por camada → feature)

O que é comum aos apps — `core/`, `data/`,
`domain/`, tema e `ErrorMessages` — fica no package `../eChurchCore` (`echurch_core`, imports `package:echurch_core/...`).
Aqui ficam só as telas e o que é do Windows. Padrão: skill `flutter-mvvm` + particularidades em
`../eChurchWorkspace/FLUTTER_PROJECT.md`. **Leia as particularidades antes de criar arquivos.**

```
lib/
├── main.dart                       # runApp(ApplicationBindings(child: MainApp()))
├── config/
│   ├── application_bindings.dart   # MultiProvider global (services, repositórios, notifiers, GoRouter)
│   └── environment.dart            # BASE_URL via --dart-define e versão do app
├── data/services/local/            # document_folder / document_files (pasta dos documentos no Windows)
├── routing/
│   ├── routes.dart                 # Constantes de path (Routes.login, Routes.dashboard...)
│   └── router.dart                 # GoRouter com Bindings por rota
└── ui/
    ├── core/
    │   ├── share/                  # Widgets compartilhados (AppErrorBanner, ConfirmDialog...)
    │   └── window/                 # AppWindow, RouteWindowSizer (window_manager)
    ├── main/                       # Shell desktop: MainScreen, sidebar, top_header, MainBindings
    └── <feature>/                  # auth, dashboard, members, children, events, reports...
```
