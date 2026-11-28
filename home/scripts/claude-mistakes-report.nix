{ pkgs, ... }:
pkgs.writers.writePython3Bin "claude-mistakes-report" { doCheck = false; } (
  builtins.readFile ./claude-mistakes-report.py
)
