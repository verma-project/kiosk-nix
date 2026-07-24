# SPDX-FileCopyrightText: 2024-2026 The Virtual Electronic Repair Management Assistant Developers
#
# SPDX-License-Identifier: GPL-3.0-only
{
  pkgs,
  self,
  ...
}:
with pkgs; {
  libcec-daemon = callPackage ./libcec-daemon {};
  build-script = callPackage ./scripts/build-script {inherit self;};
}
