#!/usr/bin/env perl
# Report relative Markdown links that do not resolve.
# Usage: check-links.pl FILE.md...   (paths relative to the KB root, which must be the cwd)
# Handles <angle bracket> targets, percent-encoding (%20), titles, #fragments and ?queries.
# Skips fenced code blocks, inline code spans, URLs with a scheme, absolute paths and pure #anchors.
# Works on raw bytes, so non-ASCII file names resolve as they are stored on disk.
use strict;
use warnings;
use File::Basename qw(dirname);

for my $p (@ARGV) {
    open(my $fh, '<', $p) or next;
    my $dir = dirname($p);
    my $fence = '';
    while (my $line = <$fh>) {
        if ($line =~ /^\s{0,3}(`{3,}|~{3,})/) {
            my $mark = substr($1, 0, 1);
            if ($fence eq '') { $fence = $mark; next }
            if ($mark eq $fence) { $fence = ''; next }
        }
        next if $fence ne '';
        $line =~ s/(`+).*?\1//g;    # inline code spans
        while ($line =~ /\]\(\s*(<[^>]*>|[^)\s]*)/g) {
            my $link = $1;
            $link =~ s/^<(.*)>$/$1/;
            next if $link eq '' || $link =~ m{^[A-Za-z][A-Za-z0-9+.-]*:} || $link =~ m{^[/#]};
            $link =~ s/[#?].*//;
            next if $link eq '';
            (my $path = $link) =~ s/%([0-9A-Fa-f]{2})/chr(hex($1))/ge;
            print "- BROKEN LINK: $p -> $link\n" unless -e "$dir/$path";
        }
    }
    close($fh);
}
