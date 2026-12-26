import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// Libraries a WebAssembly build does not have.
const Set<String> _wasmMissingLibraries = <String>{
  'dart:cli',
  'dart:ffi',
  'dart:html',
  'dart:indexed_db',
  'dart:io',
  'dart:isolate',
  'dart:js',
  'dart:js_util',
  'dart:mirrors',
  'dart:svg',
  'dart:web_audio',
  'dart:web_gl',
};

/// The `dart.library.*` conditions that hold in a WebAssembly build.
const Set<String> _wasmConditions = <String>{'js_interop', 'js_interop_unsafe', 'ui', 'ui_web'};

/// Flutter SDK packages: pub.dev leaves them out of its WebAssembly check.
const Set<String> _sdkPackages = <String>{
  'flutter',
  'flutter_localizations',
  'flutter_test',
  'flutter_web_plugins',
  'sky_engine',
};

/// The package's public library and the standalone app.
const List<String> _entryLibraries = <String>['lib/fpaint.dart', 'lib/main.dart'];

const String _packageConfigPath = '.dart_tool/package_config.json';
const String _dartScheme = 'dart:';
const String _fileScheme = 'file://';
const String _packageScheme = 'package:';
const String _defaultPackageUri = 'lib/';
const String _chainSeparator = ' <- ';

final RegExp _directive = RegExp(r'^\s*(?:import|export)\s+([\s\S]*?);', multiLine: true);
final RegExp _uri = RegExp(r'''['"]([^'"]+)['"]''');
final RegExp _condition = RegExp(
  r'''if\s*\(\s*dart\.library\.(\w+)(?:\s*==\s*['"]true['"])?\s*\)\s*['"]([^'"]+)['"]''',
);
final RegExp _blockComment = RegExp(r'/\*[\s\S]*?\*/');
final RegExp _lineComment = RegExp(r'//[^\n]*');

/// Guards pub.dev's WebAssembly check, worth 10 pub points: no library a WASM
/// build lacks may be reachable from the package or the app once conditional
/// imports resolve as they do in a WASM build (`dart.library.js_interop`).
/// Native-only code belongs in an `_io.dart` file behind such a condition.
void main() {
  final Map<String, String> packageRoots = _readPackageRoots();

  for (final String entry in _entryLibraries) {
    test('$entry reaches no library a WebAssembly build lacks', () {
      final List<String> violations = _findWasmViolations(p.absolute(entry), packageRoots);
      expect(violations, isEmpty, reason: violations.join('\n'));
    });
  }
}

/// Maps each package name to the folder its `package:` URIs resolve in.
Map<String, String> _readPackageRoots() {
  final Map<String, Object?> config = jsonDecode(File(_packageConfigPath).readAsStringSync()) as Map<String, Object?>;
  final String configFolder = p.absolute(p.dirname(_packageConfigPath));
  final Map<String, String> roots = <String, String>{};
  for (final Object? entry in config['packages']! as List<Object?>) {
    final Map<String, Object?> package = entry! as Map<String, Object?>;
    final String rootUri = package['rootUri']! as String;
    final String root = rootUri.startsWith(_fileScheme)
        ? Uri.parse(rootUri).toFilePath()
        : p.normalize(p.join(configFolder, rootUri));
    roots[package['name']! as String] = p.join(root, package['packageUri'] as String? ?? _defaultPackageUri);
  }
  return roots;
}

/// Walks the libraries [entry] imports and exports, resolved for WebAssembly,
/// and returns one import chain per library that reaches a forbidden one.
List<String> _findWasmViolations(String entry, Map<String, String> packageRoots) {
  final Map<String, String?> importedBy = <String, String?>{entry: null};
  final List<String> pending = <String>[entry];
  final List<String> violations = <String>[];

  while (pending.isNotEmpty) {
    final String library = pending.removeLast();
    final String source = File(library).readAsStringSync().replaceAll(_blockComment, '').replaceAll(_lineComment, '');
    for (final RegExpMatch directive in _directive.allMatches(source)) {
      final String target = _wasmTarget(directive.group(1)!);
      if (target.startsWith(_dartScheme)) {
        if (_wasmMissingLibraries.contains(target)) {
          violations.add(<String>[target, ..._chain(library, importedBy)].join(_chainSeparator));
        }
        continue;
      }
      final String? path = _resolve(target, library, packageRoots);
      if (path != null && !importedBy.containsKey(path)) {
        importedBy[path] = library;
        pending.add(path);
      }
    }
  }
  return violations;
}

/// The URI a directive loads in a WebAssembly build.
String _wasmTarget(String directive) {
  for (final RegExpMatch condition in _condition.allMatches(directive)) {
    if (_wasmConditions.contains(condition.group(1))) {
      return condition.group(2)!;
    }
  }
  return _uri.firstMatch(directive)!.group(1)!;
}

/// The file [uri] names from [library], or null for a Flutter SDK package.
String? _resolve(String uri, String library, Map<String, String> packageRoots) {
  if (!uri.startsWith(_packageScheme)) {
    return p.normalize(p.join(p.dirname(library), uri));
  }
  final String path = uri.substring(_packageScheme.length);
  final String package = path.substring(0, path.indexOf('/'));
  if (_sdkPackages.contains(package)) {
    return null;
  }
  return p.join(packageRoots[package]!, path.substring(package.length + 1));
}

/// [library] followed by the libraries that imported it, back to the entry.
List<String> _chain(String library, Map<String, String?> importedBy) {
  final List<String> chain = <String>[];
  for (String? node = library; node != null; node = importedBy[node]) {
    chain.add(p.relative(node));
  }
  return chain;
}
