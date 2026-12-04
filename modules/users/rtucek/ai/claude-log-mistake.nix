{ pkgs, ... }:
pkgs.writers.writePython3Bin "claude-log-mistake" { doCheck = false; } (
  builtins.readFile ./claude-log-mistake.py
)
