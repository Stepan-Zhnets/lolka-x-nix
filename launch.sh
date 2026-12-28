# Sourced by the generated FHS launcher.
set -e
cd "$clientDir"
mode="$defaultMode"
if [ "$LOLKA_VPN" = 1 ]; then mode=system; fi
case "${1-}" in
  --direct) mode=direct; shift ;;
  --system) mode=system; shift ;;
esac
if [ "$LOLKA_DEBUG" = 1 ]; then
  export LD_TRACE_LOADED_OBJECTS=1
elif [ "$mode" = direct ]; then
  if [ "$defaultMode" = system-only ] || [ -z "$selector" ]; then
    echo "Lolka X: direct mode disabled by network.mode=system-only" >&2
    exit 64
  fi
  export LOLKA_IFACE="${LOLKA_IFACE:-$defaultInterface}"
  device=$("$python" "$selector")
  test -n "$device"
  echo "Lolka X: direct via $device" >&2
  unset http_proxy https_proxy all_proxy HTTP_PROXY HTTPS_PROXY ALL_PROXY
  export LOLKA_DEVICE="$device"
  export LOLKA_PREVIOUS_PRELOAD="$LD_PRELOAD"
  export LD_PRELOAD="$bindLib${LD_PRELOAD:+:$LD_PRELOAD}"
fi
exec ./lolka-x "$@"
