# Contributing to fPaint

## 🚀 Welcome, Future Contributor

**Thank you for considering contributing to fPaint!** You're joining a movement to create professional-grade graphics software that's completely free and open source. Your contributions will help democratize creative tools and make high-quality graphics software accessible to everyone.

Whether you're fixing bugs, adding features, improving documentation, or spreading the word - **every contribution matters** and brings us closer to our goal of replacing expensive commercial graphics software.

## Our Vision

fPaint isn't just another drawing app. We're building a **free alternative to paid commercial graphics editors** that artists, designers, and creators can rely on. Your code could be part of the next generation of creative tools that empower millions.

## One Codebase, Two Products

This repository is both:

- **The standalone fPaint app** for Android, iOS, macOS, Windows, Linux and
  Web: [lib/main.dart](lib/main.dart) and the platform runners.
- **The [`fpaint`](https://pub.dev/packages/fpaint) package on pub.dev**,
  which other Flutter apps add to embed the editor. Its public API is what
  [lib/fpaint.dart](lib/fpaint.dart) exports, and
  [example/main.dart](example/main.dart) shows how a host app uses it.

The app is built on the package's public library, so a change under `lib/`
reaches both. Before you open a pull request, make sure your change:

- works in the standalone app and when the editor is embedded. Editor code
  never relies on the app's `mainApp` global or on scopes only the app
  provides, and loads assets with `package: appAssetsPackage`;
- keeps all six platforms building, with platform-specific code behind
  conditional imports or platform guards;
- treats a change to what `lib/fpaint.dart` exports as a public API change,
  and says so in the pull request.

[AGENTS.md](AGENTS.md) holds the complete rules.

## Code of Conduct

This project follows a code of conduct to ensure a welcoming environment for all contributors. Please read our [Code of Conduct](CODE_OF_CONDUCT.md) before contributing.

## How to Contribute

### Reporting Bugs

If you find a bug, please create an issue on GitHub with the following information:

- A clear, descriptive title
- Steps to reproduce the issue
- Expected behavior
- Actual behavior
- Screenshots if applicable
- Your environment: the platform (Android, iOS, macOS, Windows, Linux or
  Web), whether you use the standalone app or the `fpaint` package in your own
  app, and the fPaint and Flutter versions

### Suggesting Features

Feature requests are welcome! Please create an issue with:

- A clear, descriptive title
- Detailed description of the proposed feature
- Why this feature would be useful
- Any relevant mockups or examples

### Contributing Code

1. Fork the repository
2. Create a feature branch from `main`
3. Make your changes
4. Ensure `tool/check.sh` passes
5. Update documentation if necessary
6. Submit a pull request

### Development Setup

1. Clone the repository:

   ```bash
   git clone https://github.com/vteam-com/fPaint.git
   cd fPaint
   ```

2. Install dependencies:

   ```bash
   flutter pub get
   ```

3. Run the quality gate (fCheck at 100%, format, analyze, tests and the
   coverage floor):

   ```bash
   tool/check.sh
   ```

4. Run the standalone app, or the embedding example:

   ```bash
   flutter run -d <device>                     # e.g. chrome, macos, windows, linux
   flutter run -d <device> -t example/main.dart
   ```

[DEVELOPMENT.md](DEVELOPMENT.md) covers prerequisites, each platform's build
host, the tests, CI and releases.

### Code Style

We follow the **DRY** (Don't Repeat Yourself) principle: avoid code
duplication by extracting reusable logic into functions, classes, or
constants. We also adhere to the **SOLID** principles:

- Single Responsibility: Each class/module should have one responsibility.
- Open/Closed: Code should be open for extension, closed for modification.
- Liskov Substitution: Subtypes must be substitutable for their base types.
- Interface Segregation: Prefer many small, specific interfaces over large, general ones.
- Dependency Inversion: Depend on abstractions, not concretions.

This project uses:

- Flutter's default linting rules (see `analysis_options.yaml`)
- Single quotes for strings
- Trailing commas in multi-line structures
- Descriptive variable and function names

### Testing

- Write unit tests for new functionality
- Update existing tests when modifying code
- Run `tool/check.sh` and make sure it passes with a clean report
- The end-to-end painting scenario is `test/painting_scenario_test.dart`; it
  drives the real UI and records `test/output/unit_test_video.mp4`

### Commit Messages

Use clear, descriptive commit messages following this format:

- `feature:` for new features
- `fix:` for bug fixes
- `docs:` for documentation changes
- `style:` for code style changes
- `refactor:` for code refactoring
- `test:` for test-related changes

### Pull Request Process

1. Ensure your PR description clearly describes the changes
2. Reference any related issues
3. Ensure CI checks pass
4. Request review from maintainers
5. Address any feedback from reviewers

## Areas for Contribution

- Bug fixes
- New features
- Documentation improvements
- Performance optimizations
- UI/UX improvements
- Platform-specific enhancements
- Test coverage improvements

## Roadmap

We're building toward feature parity with commercial graphics editors. Current priorities include:

### Phase 1: Core Enhancement (Current)

- [x] Multi-layer system with blending modes
- [x] Advanced selection tools (Magic Wand, Lasso)
- [x] Professional color management
- [x] Multiple file format support
- [ ] **Advanced brush engines** (contributions needed!)
- [ ] **Text tool improvements** (contributions needed!)
- [ ] **Performance optimizations** (contributions needed!)

### Phase 2: Professional Features

- [ ] Non-destructive filters and effects
- [ ] Advanced typography and text-on-path
- [ ] CMYK color management
- [ ] Scripting/automation

**Your expertise in any of these areas would accelerate our progress tremendously!**

## Getting Help

If you need help or have questions:

- Check existing issues and documentation
- Create a discussion on GitHub
- Contact the maintainers

Thank you for contributing to fPaint!
