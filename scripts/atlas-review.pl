#!/usr/bin/env perl
# Structural review of a KB's atlas: does the design still fit the KB's shape? (project-archivist plugin)
# Compares the shape of the current build (atlas/dist/atlas.json) and of the KB's notes with the baseline recorded in
# atlas/design.md, under "## Baseline", in a ```json atlas-baseline fenced block. Content changes never trigger.
#
# Usage:
#   atlas-review.pl baseline KB [--write]   print the baseline for the current build (--write: store it in design.md)
#   atlas-review.pl check KB                print one line per trigger; exit 0 = the design still fits, 1 = triggers,
#                                           2 = no build or no baseline
# Run atlas/build.sh first: both modes read atlas/dist/atlas.json.
#
# Triggers (thresholds are fixed here so a review is predictable):
#   NO VIEW            a top-level directory or tag with >= 5 notes, < 20 % of them shown in the atlas, that wasn't
#                      already like that in the baseline; or a kind with items that no view shows
#   OUTGREW            a view with more items than its form stays readable with (columns 60, cards 120, timeline 150,
#                      table 300) that was within it at baseline, or at least double its baseline and 15 more
#   EMPTY              a view showing at most 1 item
#   UNSHOWN RELATION   a relation with >= 5 links that no view draws, which had < 5 at baseline
#   SKIPPED            >= 5 items skipped by the build, more than at baseline
use strict;
use warnings;
use FindBin;
use JSON::PP;
require "$FindBin::Bin/atlas-lib.pl";

my %CAP = (columns => 60, cards => 120, timeline => 150, table => 300);
my ($mode, $kb, $flag) = @ARGV;
die "usage: atlas-review.pl baseline|check KB [--write]\n" unless $mode && $mode =~ /^(baseline|check)$/ && $kb && -d $kb;

my $json = JSON::PP->new->utf8->canonical;
my $atlas_file = "$kb/atlas/dist/atlas.json";
my $design = "$kb/atlas/design.md";
-f $atlas_file or do { print STDERR "no build: run bash atlas/build.sh first\n"; exit 2 };
my $atlas = do { local $/; open(my $f, '<:raw', $atlas_file) or die "cannot read $atlas_file\n"; $json->decode(<$f>) };

sub shape {
    my $a = shift;
    my (%kinds, %rels, %views, %groups, %covered);
    $kinds{ $_->{kind} }++ for @{ $a->{items} };
    $rels{ $_->{rel} }++ for @{ $a->{links} };
    for my $i (@{ $a->{items} }) { (my $p = $i->{note}) =~ s/#.*//; $covered{$p} = 1 }
    my %kind_of = map { ($_->{id} => $_->{kind}) } @{ $a->{items} };
    for my $v (@{ $a->{views} }) {
        my %k = map { ($_ => 1) } @{ $v->{kinds} || [] };
        my %r = map { ($_ => 1) } @{ $v->{rels} || [] };
        my $n = grep { $k{ $_->{kind} } } @{ $a->{items} };
        my $l = grep { $k{ $kind_of{ $_->{from} } // '' } && $k{ $kind_of{ $_->{to} } // '' }
                       && (!%r || $r{ $_->{rel} }) } @{ $a->{links} };
        $views{ $v->{id} } = { form => $v->{form} // 'cards', kinds => [ sort keys %k ], rels => [ sort keys %r ],
                               items => $n + 0, links => $l + 0 };
    }
    for my $p (kb_notes($kb)) {
        my $note = read_note($kb, $p) or next;
        my @g = $p =~ m{^([^/]+)/} ? ("dir:$1") : ();
        my $t = $note->{fm}{tags};
        push @g, map { "tag:$_" } ref $t ? @$t : ();
        for my $g (@g) { $groups{$g}{notes}++; $groups{$g}{covered} += $covered{$p} ? 1 : 0 }
    }
    return { kinds => \%kinds, rels => \%rels, views => \%views, groups => \%groups,
             skipped => scalar @{ $a->{skipped} || [] } };
}

my $now = shape($atlas);

if ($mode eq 'baseline') {
    # Two levels deep, one entry per line: short, and diffs show what changed.
    my $c = JSON::PP->new->utf8->canonical;
    my $text = "{\n" . join(",\n", map {
        my $v = $now->{$_};
        ref $v eq "HASH" && %$v
            ? "  \"$_\": {\n" . join(",\n", map { "    \"$_\": " . $c->encode($v->{$_}) } sort keys %$v) . "\n  }"
            : "  \"$_\": " . $c->encode($v)
    } sort keys %$now) . "\n}\n";
    unless (($flag // '') eq '--write') { print $text; exit 0 }
    -f $design or die "no $design\n";
    my $md = do { local $/; open(my $f, '<:raw', $design) or die; <$f> };
    my $block = "```json atlas-baseline\n$text```";
    unless ($md =~ s/```json atlas-baseline\n.*?```/$block/s) {
        $md =~ s/\n*\z/\n\n## Baseline\n\nThe shape this design was made for; `atlas-review.pl check` compares against it.\n\n$block\n/;
    }
    open(my $o, '>:raw', $design) or die "cannot write $design\n";
    print $o $md;
    exit 0;
}

my $md = -f $design ? do { local $/; open(my $f, '<:raw', $design) or die; <$f> } : '';
my ($bj) = $md =~ /```json atlas-baseline\n(.*?)```/s;
defined $bj or do { print STDERR "no baseline in atlas/design.md: run atlas-review.pl baseline KB --write\n"; exit 2 };
my $base = $json->decode($bj);

my @t;
my $pct = sub { my $g = shift; $g->{notes} ? $g->{covered} / $g->{notes} : 1 };
for my $g (sort keys %{ $now->{groups} }) {
    my $n = $now->{groups}{$g};
    next unless $n->{notes} >= 5 && $pct->($n) < 0.2;
    my $b = $base->{groups}{$g};
    next if $b && $b->{notes} >= 5 && $pct->($b) < 0.2;    # the design chose to leave it out
    (my $name = $g) =~ s/^dir:(.*)/$1\//; $name =~ s/^tag:/tag /;
    push @t, "NO VIEW: $name — $n->{notes} notes, $n->{covered} in the atlas";
}
my %shown = map { ($_ => 1) } map { @{ $_->{kinds} } } values %{ $now->{views} };
for my $k (sort keys %{ $now->{kinds} }) {
    push @t, "NO VIEW: kind $k — $now->{kinds}{$k} items, no view shows them" unless $shown{$k};
}
for my $id (sort keys %{ $now->{views} }) {
    my $v = $now->{views}{$id};
    my $b = $base->{views}{$id};
    my $cap = $CAP{ $v->{form} } // 120;
    if ($v->{items} > $cap && (!$b || $b->{items} <= $cap)) {
        push @t, "OUTGREW: view $id — $v->{items} items, more than a $v->{form} view stays readable with ($cap)";
    } elsif ($b && $v->{items} >= 2 * $b->{items} && $v->{items} >= $b->{items} + 15) {
        push @t, "OUTGREW: view $id — $v->{items} items, designed for $b->{items}";
    }
    push @t, "EMPTY: view $id — $v->{items} item(s)" if $v->{items} <= 1;
}
my %drawn = map { ($_ => 1) } map { @{ $_->{rels} } } values %{ $now->{views} };
for my $r (sort keys %{ $now->{rels} }) {
    next if $drawn{$r} || $now->{rels}{$r} < 5 || ($base->{rels}{$r} // 0) >= 5;
    push @t, "UNSHOWN RELATION: $r — $now->{rels}{$r} links, no view draws them";
}
if ($now->{skipped} >= 5 && $now->{skipped} > ($base->{skipped} // 0)) {
    push @t, "SKIPPED: $now->{skipped} items skipped by the build (baseline $base->{skipped})";
}
print "- $_\n" for @t;
exit(@t ? 1 : 0);
