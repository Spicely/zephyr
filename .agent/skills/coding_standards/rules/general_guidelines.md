# 3. General Guidelines

- **Architecture:** Feature-first pages under `lib/features/<feature>/`, shared widgets under `lib/widgets/`, core infrastructure under `lib/core/`.
- **State Management:** Use `flutter_riverpod` (`Notifier` / `NotifierProvider`, handwritten without codegen).
- **Category UI:** Prefer `TabBar + TabBarView` for category switching.
- **Colors & Tokens:** Read theme colors from `context.tokens` (`lib/core/theme/theme_tokens.dart`).
