#!/usr/bin/env bash
# Checks the policy page before and after publishing.
#   ./check.sh            # the local index.html
#   ./check.sh --live     # the published page
set -euo pipefail
if [[ "${1:-}" == --live ]]; then
  PAGE=$(curl -fsS https://danieldominguez8.github.io/captureplus-privacy/)
else
  PAGE=$(cat "$(dirname "$0")/index.html")
fi
fail() { echo "FAIL: $1" >&2; exit 1; }
grep -q "<h1>Capture Plus</h1>" <<<"$PAGE" || fail "heading not the app name"
grep -q "Capture Plus: Screen Recorder" <<<"$PAGE" || fail "store name not mentioned"
grep -q "effective December 24, 2026" <<<"$PAGE" || fail "effective date missing"
# Show shortcuts (Input Monitoring) was removed before 1.1 shipped (App Review 2.4.5(v), 2026-11-09).
grep -qi "Input Monitoring\|Show shortcuts\|shortcut caption" <<<"$PAGE" && fail "mentions the removed Show shortcuts / Input Monitoring"
for id in summary collect use retention share contact state-rights europe support; do
  grep -q "id=\"$id\"" <<<"$PAGE" || fail "no #$id section"
done
grep -q "General Legal" <<<"$PAGE" || fail "template credit missing (General Legal asks to keep it)"
grep -q "Google LLC (Gmail)" <<<"$PAGE" || fail "email provider not disclosed"
grep -q "GitHub Pages" <<<"$PAGE" || fail "page host not disclosed"
grep -qi "two-factor" <<<"$PAGE" && fail "claims two-factor authentication (not confirmed)"
grep -q "mailto:dominguezdanieldev@gmail.com" <<<"$PAGE" || fail "contact address missing"
# The app has no network code (no URLSession/NWConnection, no network entitlement): the page says so.
grep -q "never connects to the internet" <<<"$PAGE" || fail "no-network statement missing"
grep -q "We never receive them" <<<"$PAGE" || fail "recordings-stay-local statement missing"
grep -q "Screen Recording" <<<"$PAGE" || fail "Screen Recording permission not described"
grep -q "Microphone" <<<"$PAGE" || fail "microphone permission not described"
grep -q "Notifications" <<<"$PAGE" || fail "notifications permission not described"
# 1.3: text and codes are read on the Mac, a link opens only on a click, the capture list can be cleared.
grep -q "Vision framework" <<<"$PAGE" || fail "Copy Text: read on the Mac by Vision not stated"
grep -q "only if you click Open" <<<"$PAGE" || fail "QR code links: opened only on a click not stated"
grep -q "Keep a history of captures" <<<"$PAGE" || fail "capture history and its setting not described"
grep -q "scrolling screenshot" <<<"$PAGE" || fail "scrolling screenshot not described"
grep -q "draw on the screen while recording" <<<"$PAGE" || fail "drawing while recording not described"
grep -q "Pick Color" <<<"$PAGE" || fail "Pick Color not described"
# 1.4: pointer data for zoom (asked once, kept in the movie file, goes with it when shared).
grep -q "Keep pointer data for zoom effects" <<<"$PAGE" || fail "pointer data for zoom not described"
grep -q "goes with it if you share" <<<"$PAGE" || fail "pointer data travelling with a shared movie not stated"
grep -q "Export with Zoom" <<<"$PAGE" || fail "Export with Zoom not described"
# 1.6.1: the links in Settings › More Apps open the App Store or Discord, only on a click.
grep -q "Three things open web links outside the app, only when you click them" <<<"$PAGE" || fail "summary doesn't count the More Apps links"
grep -q "invitation to our Discord server" <<<"$PAGE" || fail "More Apps links (App Store, Discord) not described"
grep -q "your Discord name and profile if you join our Discord server" <<<"$PAGE" || fail "what we receive through Discord not stated"
# Nothing loaded from another origin (scripts, styles, fonts, images, frames); outbound links only to
# GitHub's privacy statement and the European data protection authorities.
if grep -Eoi '<(script|link|img|iframe)[^>]+(src|href)="https?://' <<<"$PAGE"; then fail "third-party resource"; fi
bad=$(grep -Eo '(src|href)="https?://[^"]+"' <<<"$PAGE" | grep -Ev '"https://(docs\.github\.com|www\.edpb\.europa\.eu|ico\.org\.uk)' || true)
[[ -z "$bad" ]] || fail "unexpected outbound link: $bad"
if [[ "${1:-}" != --live ]]; then
  (cd "$(dirname "$0")" && npx --yes html-validate@9 index.html >/dev/null) || fail "html-validate"
fi
echo "policy checks: all passed"
