name = "mizchi/markdown"

version = "0.8.5"

import {
  "moonbitlang/async@0.22.11",
  "moonbitlang/parser@0.4.9",
  "moonbitlang/x@0.5.9",
  "mizchi/syntree@0.2.5",
  "mizchi/moomaid@0.4.0",
  // Minimum migrated versions for moomaid's transitive dependencies.
  "mizchi/font@0.8.0",
  "mizchi/layout@0.2.2",
  "mizchi/pixelmatch@0.6.2",
  "mizchi/tui-terminal-buffer@0.1.5",
  "mizchi/css@0.8.3",
  "mizchi/crater-layout@0.19.2",
  "mizchi/crater-core@0.19.2",
  "mizchi/tui@0.10.3",
  "mizchi/svg@0.2.3",
  "mizchi/signals@0.6.6",
}

readme = "README.md"

repository = "https://github.com/mizchi/markdown.mbt"

license = "MIT"

keywords = [ "markdown", "parser", "cst", "incremental", "gfm" ]

description = "Incremental Markdown parser and compiler"

source = "src"

preferred_target = "js"

supported_targets = "js+wasm+wasm-gc+native"
