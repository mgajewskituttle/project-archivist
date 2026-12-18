#!/usr/bin/env bash
# Rebuild this KB's atlas from its notes. No Claude, no network: bash and perl only.
# Copied into a KB as atlas/build.sh by /project-archivist:atlas (project-archivist plugin); don't edit it there,
# the next design review replaces it. The project-specific parts are extract.pl and template.html.
#
# Usage: bash atlas/build.sh [--audience internal|client] [--out DIR]
#   --audience  internal (default): everything except outdated notes, drafts and assumptions marked as such
#               client: also leaves out drafts, notes tagged internal, > [!internal] and > [!assumption] callouts
#   --out       output directory (default: atlas/dist)
# Output: DIR/atlas.json (the item graph) and DIR/index.html (one self-contained page).
# Items the design expects but the notes don't support yet are listed on stderr as "- SKIPPED: …"; exit 0.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
audience=internal
out="$here/dist"
while [ $# -gt 0 ]; do
  case "$1" in
    --audience) audience="${2:-}"; shift 2 ;;
    --out)      out="${2:-}"; shift 2 ;;
    -h|--help)  sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "build.sh: unknown argument: $1" >&2; exit 64 ;;
  esac
done
case "$audience" in internal|client) ;; *) echo "build.sh: --audience must be internal or client" >&2; exit 64 ;; esac
[ -n "$out" ] || { echo "build.sh: --out needs a directory" >&2; exit 64; }

mkdir -p "$out"
tmp="$out/.atlas.json.$$"
trap 'rm -f "$tmp"' EXIT
perl "$here/extract.pl" --kb "$(dirname "$here")" --audience "$audience" > "$tmp"
mv "$tmp" "$out/atlas.json"

# Embed the data in the template: the one <script id="atlas-data" type="application/json"></script> element.
# atlas.json is already safe inside <script> (atlas-lib.pl escapes < > & as \u003c \u003e \u0026).
perl -e '
  my ($tpl, $json, $dst) = @ARGV;
  local $/;
  open(my $t, "<:raw", $tpl) or die "cannot read $tpl\n"; my $html = <$t>;
  open(my $j, "<:raw", $json) or die "cannot read $json\n"; my $data = <$j>;
  my $n = ($html =~ s{(<script id="atlas-data" type="application/json">)</script>}{$1\n$data</script>});
  $n == 1 or die "template.html must contain exactly one empty <script id=\"atlas-data\" type=\"application/json\"></script>\n";
  open(my $o, ">:raw", $dst) or die "cannot write $dst\n"; print $o $html;
' "$here/template.html" "$out/atlas.json" "$out/index.html"

perl -MJSON::PP -e '
  local $/; open(my $f, "<:raw", shift) or exit; my $a = JSON::PP->new->utf8->decode(<$f>);
  printf STDERR "- SKIPPED: %s %s — %s\n", $_->{kind}, $_->{note}, $_->{reason} for @{ $a->{skipped} || [] };
  printf STDERR "atlas: %d items, %d links, %d skipped (%s) -> %s\n",
    scalar @{ $a->{items} }, scalar @{ $a->{links} }, scalar @{ $a->{skipped} || [] }, $a->{audience}, shift;
' "$out/atlas.json" "$out/index.html"
