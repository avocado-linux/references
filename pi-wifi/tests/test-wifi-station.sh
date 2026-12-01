#!/usr/bin/env bash
# Host test for overlay/usr/libexec/wifi-station/wifi-station. It points the
# script at config files in a temporary directory and replaces wpa_supplicant
# with a stand-in that prints its arguments, so it runs without a device.
# It runs the script under the host /bin/sh and grep, not the device's
# BusyBox, and does not test systemd.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
script="$here/../overlay/usr/libexec/wifi-station/wifi-station"

pass=0
fail=0
ok() {
  printf '  ok   - %s\n' "$1"
  pass=$((pass + 1))
}
bad() {
  printf '  FAIL - %s\n' "$1"
  fail=$((fail + 1))
}

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cat >"$work/wpa_supplicant" <<'EOF'
#!/bin/sh
echo "wpa_supplicant $*"
EOF
chmod +x "$work/wpa_supplicant"
export WIFI_STATION_VAR_CONF="$work/var.conf"
export WIFI_STATION_ETC_CONF="$work/etc.conf"
export WIFI_STATION_WPA_SUPPLICANT="$work/wpa_supplicant"

# The shape scripts/provision-wifi.sh writes: hex SSID, 64-hex key.
good_var() {
  printf 'ctrl_interface=DIR=/run/wpa_supplicant GROUP=0\nupdate_config=0\nnetwork={\n\tssid=686f6d65\n\tpsk=%s\n\tkey_mgmt=WPA-PSK\n}\n' "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef" >"$WIFI_STATION_VAR_CONF"
}
placeholders() {
  printf '# YOUR_ in a comment is ignored\ncountry=YOUR_COUNTRY_CODE\nnetwork={\n\tssid="YOUR_SSID"\n\tpsk="YOUR_PASSPHRASE"\n}\n' >"$WIFI_STATION_ETC_CONF"
}
filled() {
  printf 'country=US\nnetwork={\n\tssid="home-net"\n\tpsk="secret-pass"\n}\n' >"$WIFI_STATION_ETC_CONF"
}
run() { # <mode> -> sets $rc, $out, $err
  set +e
  out="$("$script" "$1" 2>"$work/err")"
  rc=$?
  set -e
  err="$(cat "$work/err")"
}

# /var config present: it wins, even over an overlay with placeholders.
placeholders
good_var
run check
if [[ $rc -eq 0 ]]; then ok "a /var config passes the check, even with overlay placeholders"; else bad "check failed with a /var config (rc=$rc): $err"; fi
run start
if grep -q -- "-c$WIFI_STATION_VAR_CONF -Dnl80211 -iwlan0" <<<"$out"; then ok "start uses the /var config"; else bad "start did not use the /var config: $out"; fi
rm -f "$WIFI_STATION_VAR_CONF"

# No /var config, overlay still has placeholders: skip and list all three.
placeholders
run check
if [[ $rc -eq 1 ]] && grep -qx "country=YOUR_COUNTRY_CODE" <<<"$err" && grep -qx 'ssid="YOUR_SSID"' <<<"$err" && grep -qx 'psk="YOUR_PASSPHRASE"' <<<"$err" && ! grep -q "comment" <<<"$err"; then
  ok "placeholders skip the unit and each one is listed, comments are not"
else bad "placeholder check is wrong (rc=$rc): $err"; fi

# Only country left: only that line is listed, the real values are not.
printf 'country=YOUR_COUNTRY_CODE\nnetwork={\n\tssid="home-net"\n\tpsk="secret-pass"\n}\n' >"$WIFI_STATION_ETC_CONF"
run check
if [[ $rc -eq 1 ]] && grep -q "country=YOUR_COUNTRY_CODE" <<<"$err" && ! grep -qE "home-net|secret-pass" <<<"$err"; then
  ok "a single leftover placeholder is listed and the real values are not printed"
else bad "single placeholder check is wrong (rc=$rc): $err"; fi

# No /var config, overlay filled in: pass and use the overlay config.
filled
run check
if [[ $rc -eq 0 ]]; then ok "a filled-in overlay config passes the check"; else bad "check failed with a filled-in overlay (rc=$rc): $err"; fi
run start
if grep -q -- "-c$WIFI_STATION_ETC_CONF -Dnl80211 -iwlan0" <<<"$out"; then ok "start uses the overlay config when there is no /var config"; else bad "start did not use the overlay config: $out"; fi

# An empty /var config is reported and the overlay config is used.
filled
: >"$WIFI_STATION_VAR_CONF"
run check
if [[ $rc -eq 0 ]] && grep -q "empty or incomplete" <<<"$err"; then ok "an empty /var config is reported and the overlay config passes"; else bad "empty /var config handling is wrong (rc=$rc): $err"; fi
run start
if grep -q -- "-c$WIFI_STATION_ETC_CONF " <<<"$out"; then ok "start skips an empty /var config and uses the overlay config"; else bad "start used an empty /var config: $out"; fi

# A /var config with no network block, and overlay placeholders: skip.
placeholders
printf 'ctrl_interface=DIR=/run/wpa_supplicant\n' >"$WIFI_STATION_VAR_CONF"
run check
if [[ $rc -eq 1 ]] && grep -q "empty or incomplete" <<<"$err" && grep -q "country=YOUR_COUNTRY_CODE" <<<"$err"; then ok "a broken /var config with overlay placeholders skips the unit"; else bad "broken /var config handling is wrong (rc=$rc): $err"; fi
rm -f "$WIFI_STATION_VAR_CONF"

# A /var config cut off after the SSID: reported, and the overlay config is used.
filled
printf 'network={\n\tssid=686f6d65\n' >"$WIFI_STATION_VAR_CONF"
run check
if [[ $rc -eq 0 ]] && grep -q "empty or incomplete" <<<"$err"; then ok "a truncated /var config is reported and the overlay config passes"; else bad "truncated /var config handling is wrong (rc=$rc): $err"; fi
run start
if grep -q -- "-c$WIFI_STATION_ETC_CONF " <<<"$out"; then ok "start skips a truncated /var config and uses the overlay config"; else bad "start used a truncated /var config: $out"; fi
rm -f "$WIFI_STATION_VAR_CONF"

# A real passphrase that contains YOUR_ is not a placeholder and is never logged.
printf 'country=US\nnetwork={\n\tssid="home-net"\n\tpsk="KEEP_YOUR_SECRETS"\n}\n' >"$WIFI_STATION_ETC_CONF"
run check
if [[ $rc -eq 0 ]] && ! grep -q "KEEP_YOUR_SECRETS" <<<"$err"; then ok "a passphrase containing YOUR_ passes and is not logged"; else bad "a passphrase containing YOUR_ was treated as a placeholder (rc=$rc): $err"; fi

# No config at all.
rm -f "$WIFI_STATION_ETC_CONF"
run check
if [[ $rc -eq 1 ]] && grep -q "no config" <<<"$err"; then ok "no config at all skips the unit with a message"; else bad "missing config check is wrong (rc=$rc): $err"; fi

# Unknown mode.
run bogus
if [[ $rc -eq 2 ]] && grep -q "usage" <<<"$err"; then ok "an unknown mode prints usage and exits 2"; else bad "unknown mode handling is wrong (rc=$rc)"; fi

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]]
