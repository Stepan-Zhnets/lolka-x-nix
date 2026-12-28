{ pkgs, payload, bypass, mode, interface }:
let
  select = pkgs.writeText "lolka-uplink.py" ''
    import json, os, subprocess, sys
    from pathlib import Path
    ip = "${pkgs.iproute2}/bin/ip"
    def routes(*args):
        return json.loads(subprocess.check_output([ip, "-j", *args]))
    requested = os.getenv("LOLKA_IFACE")
    for family, address in [("-4", "192.0.2.1"), ("-6", "2001:db8::1")]:
        candidates = []
        try:
            defaults = routes(family, "route", "show", "table", "main", "default")
        except subprocess.CalledProcessError:
            continue
        for r in defaults:
            dev = r.get("dev")
            if not dev or (requested and dev != requested):
                continue
            if not (Path("/sys/class/net") / dev / "device").exists():
                continue
            if "linkdown" in r.get("flags", []):
                continue
            candidates.append((r.get("metric", 0), dev))
        for _, dev in sorted(candidates):
            try:
                route = routes(family, "route", "get", address, "oif", dev)
            except subprocess.CalledProcessError:
                continue
            if route and route[0].get("dev") == dev:
                print(dev)
                sys.exit(0)
    sys.exit("Lolka X: нет прямого маршрута. Проверьте интерфейс или запустите lolka-x-system.")
  '';

  source = pkgs.writeText "lolka-bind.c" ''
    #define _GNU_SOURCE
    #include <sys/socket.h>
    #include <sys/syscall.h>
    #include <unistd.h>
    #include <stdlib.h>
    #include <string.h>
    #include <errno.h>
    #include <stdio.h>
    #include <net/if.h>
    static char device[IFNAMSIZ];
    static int verbose;
    __attribute__((constructor)) static void init(void) {
        const char *name = getenv("LOLKA_DEVICE");
        if (!name || !*name || strlen(name) >= sizeof device) _exit(125);
        strcpy(device, name);
        verbose = getenv("LOLKA_LOG") != NULL;
        /* Не передавать привязку внешним приложениям, например браузеру. */
        const char *old = getenv("LOLKA_PREVIOUS_PRELOAD");
        if (old && *old) setenv("LD_PRELOAD", old, 1);
        else unsetenv("LD_PRELOAD");
        unsetenv("LOLKA_PREVIOUS_PRELOAD");
        unsetenv("LOLKA_DEVICE");
    }
    int socket(int family, int type, int protocol) {
        int fd = syscall(SYS_socket, family, type, protocol);
        if (fd < 0 || (family != AF_INET && family != AF_INET6)) return fd;
        if (setsockopt(fd, SOL_SOCKET, SO_BINDTODEVICE, device, strlen(device)+1)) {
            int err = errno;
            close(fd);
            fprintf(stderr, "Lolka X: bind %s: %s\n", device, strerror(err));
            errno = err;
            return -1;
        }
        if (verbose) fprintf(stderr, "Lolka X: socket %d -> %s\n", fd, device);
        return fd;
    }
  '';
  bind = pkgs.runCommandCC "lolka-direct-lib" {} ''
    mkdir -p "$out/lib"
    $CC -O2 -Wall -shared -fPIC ${source} -o "$out/lib/lolka-direct.so"
  '';
in
pkgs.writeShellScript "start-lolka-x" ''
  clientDir="${payload}/opt/lolka-x/bin"
  defaultMode=${pkgs.lib.escapeShellArg mode}
  defaultInterface=${pkgs.lib.escapeShellArg (if interface == null then "" else interface)}
  selector="${if bypass then select else ""}"
  python="${if bypass then "${pkgs.python3}/bin/python3" else ""}"
  bindLib="${if bypass then "${bind}/lib/lolka-direct.so" else ""}"
  ${builtins.readFile ./launch.sh}
''
