# SPDX-FileCopyrightText: 2024-2026 The Virtual Electronic Repair Management Assistant Developers
#
# SPDX-License-Identifier: GPL-3.0-only
{inputs}: let
  inherit (inputs) nixos-hardware;
in {
  inherit (nixos-hardware.nixosModules) common-pc;
}
