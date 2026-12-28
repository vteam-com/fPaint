#!/bin/sh
# Runs every test, several times faster than a bare `flutter test`.
#
# `flutter test` compiles each test file into its own program and starts a new
# process for it, which costs far more than most of the tests themselves. This
# script groups the files into a few generated entry points, so that cost is
# paid once per group. Two tests keep their own process: the painting scenario,
# the longest, which starts first, and the app startup test, which needs a
# process where the app has never started.
#
# Files in a group share one process, so a test must undo any global state it
# changes, and set its own up in setUp rather than at the top of main.
# test/helpers/shared_test_state.dart resets what the app itself keeps globally.
# CI runs the plain `flutter test`, where every file is isolated.
#
# Arguments are passed to `flutter test`, e.g. tool/test.sh --coverage

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
BUNDLE_DIR="build/test_bundles"
BUNDLE_COUNT="6"
SCENARIO_TEST="test/painting_scenario_test.dart"
STARTUP_TEST="test/main_app_startup_test.dart"

cd "$ROOT_DIR" || exit 1

rm -rf "$BUNDLE_DIR"
mkdir -p "$BUNDLE_DIR"
trap 'rm -rf "$BUNDLE_DIR"' EXIT

echo "export '../../test/flutter_test_config.dart';" > "$BUNDLE_DIR/flutter_test_config.dart"

# Deal the files out largest first, back and forth, so the groups even out.
find test -name '*_test.dart' ! -path "$SCENARIO_TEST" ! -path "$STARTUP_TEST" -exec wc -c {} \; |
	LC_ALL=C sort -k1,1nr -k2 |
	awk -v bundle_count="$BUNDLE_COUNT" -v bundle_dir="$BUNDLE_DIR" '
		{
			round = int((NR - 1) / bundle_count)
			slot = (NR - 1) % bundle_count
			bundle = round % 2 ? bundle_count - 1 - slot : slot
			imports[bundle] = imports[bundle] "import \"../../" $2 "\" as t" NR ";\n"
			groups[bundle] = groups[bundle] "  group(\"" $2 "\", () {\n    setUpAll(resetSharedTestState);\n    t" NR ".main();\n  });\n"
		}
		END {
			for (bundle in imports) {
				file = bundle_dir "/bundle_" bundle "_test.dart"
				printf "import \"package:flutter_test/flutter_test.dart\";\nimport \"../../test/helpers/shared_test_state.dart\";\n%s\nvoid main() {\n%s}\n", imports[bundle], groups[bundle] > file
			}
		}
	'

flutter test "$@" "$SCENARIO_TEST" "$BUNDLE_DIR" "$STARTUP_TEST"
