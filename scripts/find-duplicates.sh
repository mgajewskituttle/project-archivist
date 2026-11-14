#!/usr/bin/env bash
# Finds files with identical content (SHA-256) in a KB's inbox/ and sources/, for one KB or every KB in a workspace.
# Used by /project-archivist:ingest (don't file the same original twice) and /project-archivist:lint.
#   [DIR]   optional start directory (default: $CLAUDE_PROJECT_DIR or pwd)
# Output: one line per group of identical files, paths relative to the KB root, filed copies (sources/) first:
#   - DUPLICATE: inbox/spec.pdf = sources/specs/2026-10-30-spec.pdf
# Sidecars (<file>.md next to <file>), README.md, .gitkeep, .DS_Store and empty files are skipped.
# Exit 1 if duplicates were found, 0 otherwise. Silent outside a KB.

START="${1:-${CLAUDE_PROJECT_DIR:-$(pwd)}}"
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
. "$SCRIPTS/lib.sh"

roots=$(kb_roots "$START")
[ -z "$roots" ] && exit 0
count=$(printf '%s\n' "$roots" | wc -l | tr -d ' ')

found=0
while IFS= read -r root; do
  out=$(cd "$root" && perl -MDigest::SHA -e '
    use File::Find;
    my (%by, @files);
    for my $top (grep { -d } qw(sources inbox)) {
      find({ no_chdir => 1, wanted => sub {
        return unless -f $_ && !-l $_ && -s $_;
        my $p = $File::Find::name;
        return if $p =~ m{(^|/)(README\.md|\.gitkeep|\.DS_Store)$};
        return if $p =~ /^(.+)\.md$/ && -f $1;   # sidecar of an existing file
        push @files, $p;
      } }, $top);
    }
    for my $p (sort @files) {
      my $d = Digest::SHA->new(256); $d->addfile($p, "b"); push @{ $by{$d->hexdigest} }, $p;
    }
    for my $g (sort { $a->[0] cmp $b->[0] } map { [ sort { ($a =~ /^inbox/) <=> ($b =~ /^inbox/) || $a cmp $b } @$_ ] }
               grep { @$_ > 1 } values %by) {
      print "- DUPLICATE: ", join(" = ", @$g), "\n";
    }')
  [ -z "$out" ] && continue
  found=1
  [ "$count" -gt 1 ] && echo "## $(kb_field "$root/kb.yaml" slug) ($root)"
  printf '%s\n' "$out"
done <<< "$roots"

exit "$found"
