#!/usr/bin/env perl
# Find likely secrets (credentials, keys, tokens) in a knowledge base, without printing them.
# Usage: find-secrets.pl DIR
# Output: one line per hit, "path:line: kind — <masked value>". Exit 1 if any hit, 0 if none.
# Matches value-shaped patterns (known key formats, key=value assignments with a real-looking value, credentials in
# URLs), not bare words: a note about "token refresh" or "the API key lives in Vault" is not reported.
use strict;
use warnings;
use File::Find;

my $root = shift @ARGV or die "usage: find-secrets.pl DIR\n";
chdir $root or die "cannot cd to $root\n";

my @patterns = (
    [ 'private key',          qr/-----BEGIN (?:[A-Z]+ )*PRIVATE KEY(?: BLOCK)?-----/ ],
    [ 'AWS access key',       qr/\b((?:AKIA|ASIA)[0-9A-Z]{16})\b/ ],
    [ 'GitHub token',         qr/\b(gh[pousr]_[A-Za-z0-9]{36,}|github_pat_[A-Za-z0-9_]{22,})\b/ ],
    [ 'GitLab token',         qr/\b(glpat-[A-Za-z0-9_-]{20,})/ ],
    [ 'Slack token',          qr/\b(xox[abprs]-[A-Za-z0-9-]{10,})/ ],
    [ 'Google API key',       qr/\b(AIza[0-9A-Za-z_-]{35})/ ],
    [ 'Stripe key',           qr/\b((?:sk|rk)_live_[0-9A-Za-z]{20,})/ ],
    [ 'Anthropic/OpenAI key', qr/\b(sk-(?:ant-|proj-)?[A-Za-z0-9_-]{20,})/ ],
    [ 'JWT',                  qr/\b(eyJ[A-Za-z0-9_-]{10,}\.eyJ[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]{10,})/ ],
    [ 'credentials in URL',   qr{\b[a-z][a-z0-9+.-]*://[^/\s:@"'<>]+:([^/\s@"'<>]{3,})@} ],
    [ 'assigned secret',      qr/\b(?:password|passwd|pwd|passphrase|secret|client_secret|token|access_token|api[_-]?key|apikey)\b["']?\s*[:=]\s*["']?([^\s"'<>`|,;]{8,})/i ],
);

# Values that are clearly placeholders, not secrets.
my $placeholder = qr/^(?:x+|\*+|\.+|<.*>|\$\{?\w+\}?|\{\{.*\}\}|.*(?:example|redacted|placeholder|changeme|your[_-]|xxxx|dummy|sample).*)$/i;

sub mask {
    my $v = shift;
    return '****' if length($v) <= 8;
    return substr($v, 0, 4) . '…' . '*' x 4;
}

my $hits = 0;
my @files;
find({ no_chdir => 1, wanted => sub {
    if (-d $_ && $_ =~ m{(?:^|/)\.git$}) { $File::Find::prune = 1; return }
    push @files, $_ if -f $_ && -s _ < 5_000_000 && -T $_;
} }, '.');

for my $f (sort @files) {
    open(my $fh, '<', $f) or next;
    (my $p = $f) =~ s{^\./}{};
    while (my $line = <$fh>) {
        for my $pat (@patterns) {
            my ($kind, $re) = @$pat;
            next unless $line =~ $re;
            my $v = defined $1 ? $1 : '';
            next if $v ne '' && $v =~ $placeholder;
            $hits++;
            print "$p:$.: $kind", ($v ne '' ? " — " . mask($v) : ''), "\n";
            last;    # one report per line is enough
        }
    }
    close($fh);
}
exit($hits ? 1 : 0);
