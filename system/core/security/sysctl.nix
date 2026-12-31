{
  # All credit to...
  # - @fufexan via https://github.com/fufexan/dotfiles/blob/main/system/core/security.nix
  # - @hlissner via https://github.com/hlissner/dotfiles/blob/master/modules/security.nix

  boot.kernel.sysctl = {
    # The Magic SysRq key is a key combo that allows users connected to the system console of a
    # Linux kernel to perform some low-level commands. Disable it. We don't need it and it's a
    # potential security concern.
    "kernel.sysrq" = 0;

    ## Kernel hardening
    # Several of these are already the kernel's or systemd's defaults. Setting them pins them
    # against a changed default.
    #
    # Hide kernel pointers from everyone, including root (1 only hides them from users).
    "kernel.kptr_restrict" = 2;
    # The kernel log is for root only.
    "kernel.dmesg_restrict" = 1;
    # No BPF programs for unprivileged users. Unlike 2, 1 can't be turned back on until reboot. The
    # JIT hardens root's programs against spraying attacks.
    "kernel.unprivileged_bpf_disabled" = 1;
    "net.core.bpf_jit_harden" = 2;
    # Processes may only ptrace their own descendants: `strace cmd` and `gdb ./prog` work, attaching
    # to a running process (`gdb -p`, `strace -p`) needs sudo. Debuggers can be allowed per process
    # with `prctl(PR_SET_PTRACER)`.
    "kernel.yama.ptrace_scope" = 1;
    # Deliberate exception to CIS, which asks for 0: core dumps of setuid programs stay on. They were
    # needed for debugging before. systemd sets 2 ("suidsafe") for systemd-coredump [^1], which
    # stores these dumps owned by root.
    #
    # [^1]: https://github.com/systemd/systemd/blob/8cc40e0c5e9234bf45084751ac53b1fbfe70b492/sysctl.d/50-coredump.conf.in#L28-L37
    "fs.suid_dumpable" = 2;
    # Full address space layout randomization.
    "kernel.randomize_va_space" = 2;

    ## TCP hardening
    # Prevent bogus ICMP errors from filling up logs.
    "net.ipv4.icmp_ignore_bogus_error_responses" = 1;
    # Don't answer pings sent to a broadcast address (smurf amplification).
    "net.ipv4.icmp_echo_ignore_broadcasts" = 1;
    # Log packets with impossible source addresses. The kernel rate limits these messages.
    "net.ipv4.conf.all.log_martians" = 1;
    "net.ipv4.conf.default.log_martians" = 1;
    # No reverse path filtering here: the NixOS firewall's `checkReversePath` does it, in loose mode
    # by default. Strict mode would drop legitimate traffic on a laptop with Wi-Fi, VPNs and Docker
    # (asymmetric routing). A strict `rp_filter` sysctl wouldn't take effect anyway: the kernel uses
    # the higher of `all` and the interface's own value [^1], which systemd sets to loose (2) for
    # every interface [^2].
    #
    # [^1]: https://github.com/torvalds/linux/blob/7d0a66e4bb9081d75c82ec4957c50034cb0ea449/Documentation/networking/ip-sysctl.rst?plain=1#L2020-L2021
    # [^2]: https://github.com/systemd/systemd/blob/8cc40e0c5e9234bf45084751ac53b1fbfe70b492/sysctl.d/50-default.conf#L25-L27

    # Do not accept IP source route packets.
    "net.ipv4.conf.all.accept_source_route" = 0;
    "net.ipv6.conf.all.accept_source_route" = 0;
    # Don't send ICMP redirects. Docker turns on forwarding, but the laptop isn't anyone's gateway.
    "net.ipv4.conf.all.send_redirects" = 0;
    "net.ipv4.conf.default.send_redirects" = 0;
    # Refuse ICMP redirects (MITM mitigations)
    "net.ipv4.conf.all.accept_redirects" = 0;
    "net.ipv4.conf.default.accept_redirects" = 0;
    "net.ipv4.conf.all.secure_redirects" = 0;
    "net.ipv4.conf.default.secure_redirects" = 0;
    "net.ipv6.conf.all.accept_redirects" = 0;
    "net.ipv6.conf.default.accept_redirects" = 0;
    # Protects against SYN flood attacks
    "net.ipv4.tcp_syncookies" = 1;
    # Incomplete protection again TIME-WAIT assassination
    "net.ipv4.tcp_rfc1337" = 1;

    ## TCP optimization
    # TCP Fast Open is a TCP extension that reduces network latency by packing data in the sender's
    # initial TCP SYN. Setting 3 = enable TCP Fast Open for both incoming and outgoing connections:
    "net.ipv4.tcp_fastopen" = 3;
    # Bufferbloat mitigations + slight improvement in throughput & latency
    "net.ipv4.tcp_congestion_control" = "bbr";
    "net.core.default_qdisc" = "cake";
  };

  # make sure, kernel module is available for `net.ipv4.tcp_congestion_control`
  boot.kernelModules = [ "tcp_bbr" ];
}
