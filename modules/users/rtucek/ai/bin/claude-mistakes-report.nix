{ pkgs, ... }:
pkgs.writers.writePython3Bin "claude-mistakes-report" {
  # Line length follows the repo's editorconfig (100), not PEP 8's 79.
  flakeIgnore = [ "E501" ];
} (
  builtins.readFile ./claude-mistakes-report.py
)
