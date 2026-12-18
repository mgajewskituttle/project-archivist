# atlas-lib.pl — helpers for a KB's generated atlas/extract.pl (project-archivist plugin).
# The atlas skill copies this file into the KB as atlas/atlas-lib.pl, so the build runs without the plugin (CI).
# Load it with:  require "$FindBin::Bin/atlas-lib.pl";
# Core Perl only (JSON::PP is core since 5.14). Every function is deterministic: same KB, same output.
#
#   kb_notes($kb, %opt)           -> sorted .md paths relative to $kb, without skip_dirs, dot directories and skip_files
#                                    (opts: include_dirs => [..], all_files => 1)
#   read_note($kb, $path)         -> { path, fm{}, title, body, headings[], links[] }
#   tables($note)                 -> [ { heading, anchor, header[], rows[ [cells] ] } ]
#   table_rows($table)            -> [ { header => cell } ]  (keys as in the header row)
#   kv_table($note, $heading)     -> { Field => Value } from a two-column table (first one under $heading if given)
#   section($note, $heading)      -> text under a heading, up to the next heading of the same or higher level
#   cell_links($note, $cell)      -> [ { text, path, anchor } ]  relative links resolved to KB-root paths
#   plain($md)                    -> Markdown inline text without links, emphasis and code ticks
#   anchor($heading)              -> GitHub-style heading anchor
#   slug($text)                   -> kebab-case ASCII id part
#   visible($note, $audience)     -> false for hidden_statuses; for 'client' also client_hidden_statuses and _tags
#   strip_callouts($md, $aud)     -> labels callouts per `callouts`; client: drops those marked drop
#   new_atlas(%meta) / add_item / add_link / skip / write_atlas
#   html_escape($s)
#   conventions(%over)            -> the KB conventions below, after merging %over (call once, before reading notes)
#
# KB conventions. The defaults are project-archivist's; an extract.pl for another kind of Markdown collection
# overrides what differs, e.g.  conventions(skip_dirs => [qw(.obsidian templates)], client_hidden_tags => ['private']);
#   skip_dirs               top-level directories kb_notes() never reads (dot directories are always skipped)
#   skip_files              file names kb_notes() never returns (any directory)
#   sidecar_dirs            directories where only sidecars (name.ext.md) are notes, when a caller includes them
#   status_field, tags_field   front-matter keys for a note's status and tags
#   hidden_statuses         statuses never shown
#   client_hidden_statuses  statuses also hidden from the client audience
#   client_hidden_tags      tags that hide a note from the client audience
#   callouts                { kind => { label => 'prefix shown', client => 'drop' | 'keep' } } for > [!kind] blocks;
#                           other callout kinds are kept, unlabelled
#   date_fields             front-matter dates, in order of preference, that set atlas.json as_of

use strict;
use warnings;
use utf8;
use File::Find ();
use File::Spec ();
use JSON::PP ();

our $ATLAS_LIB_VERSION = 2;

my %DEFAULT_CONV = (
    skip_dirs              => [qw(sources inbox atlas exports node_modules)],
    skip_files             => [qw(README.md INDEX.md changelog.md CLAUDE.md)],
    sidecar_dirs           => [qw(sources)],
    status_field           => 'status',
    tags_field             => 'tags',
    hidden_statuses        => [qw(outdated)],
    client_hidden_statuses => [qw(draft)],
    client_hidden_tags     => [qw(internal)],
    callouts               => { internal   => { label => 'Internal: ',   client => 'drop' },
                                assumption => { label => 'Assumption: ', client => 'drop' } },
    date_fields            => [qw(updated created)],
);
my %CONV = %DEFAULT_CONV;

sub conventions {
    my %over = @_;
    for my $k (sort keys %over) {
        die "conventions: unknown key '$k'\n" unless exists $DEFAULT_CONV{$k};
        my $want = ref $DEFAULT_CONV{$k};
        die "conventions: '$k' must be " . { ARRAY => 'a list ([...])', HASH => 'a hash ({...})', '' => 'a string' }->{$want} . "\n"
            unless ref $over{$k} eq $want;
        $CONV{$k} = $over{$k};
    }
    return { %CONV };
}

sub _in { my ($v, $list) = @_; return scalar grep { $_ eq $v } @$list }

sub kb_notes {
    my ($kb, %opt) = @_;
    my %skip_dirs = map { $_ => 1 } @{ $CONV{skip_dirs} };
    my %skip_files = map { $_ => 1 } @{ $CONV{skip_files} };
    my %sidecar = map { $_ => 1 } @{ $CONV{sidecar_dirs} };
    delete $skip_dirs{$_} for @{ $opt{include_dirs} || [] };
    my @out;
    File::Find::find({ no_chdir => 1, wanted => sub {
        my $rel = File::Spec->abs2rel($File::Find::name, $kb);
        $rel =~ s{\\}{/}g;
        if (-d $File::Find::name) {
            my $top = (split m{/}, $rel)[0];
            $File::Find::prune = 1 if $rel ne '.' && ($skip_dirs{$top} || $rel =~ m{(?:^|/)\.});
            return;
        }
        return unless $rel =~ /\.md$/;
        my $base = (split m{/}, $rel)[-1];
        return if !$opt{all_files} && $skip_files{$base};
        return if $sidecar{ (split m{/}, $rel)[0] } && $rel !~ /\.\w+\.md$/ && !$opt{all_files};   # sidecars only
        push @out, $rel;
    } }, $kb);
    return sort @out;
}

sub _slurp {
    my $f = shift;
    open(my $fh, '<:encoding(UTF-8)', $f) or return undef;
    local $/; my $s = <$fh>; close $fh;
    $s =~ s/\r\n?/\n/g;
    return $s;
}

sub _yaml_scalar {
    my $v = shift;
    $v =~ s/\s+$//;
    if ($v =~ /^"((?:[^"\\]|\\.)*)"/) { ($v = $1) =~ s/\\(.)/$1/g; return $v }
    if ($v =~ /^'((?:[^']|'')*)'/)    { ($v = $1) =~ s/''/'/g; return $v }
    $v =~ s/\s+#.*$//;
    return $v;
}

sub _yaml_list {
    my $v = shift;
    $v =~ s/^\[\s*//; $v =~ s/\s*\]\s*(?:#.*)?$//;
    return [ grep { length } map { _yaml_scalar($_) } split /\s*,\s*/, $v ];
}

# Front matter: the flat subset the KB uses (key: value, key: [a, b], key: then "- item" lines).
sub parse_front_matter {
    my $text = shift;
    my %fm;
    return (\%fm, $text) unless $text =~ s/\A---\n(.*?)\n---[ \t]*\n?//s;
    my $key;
    for my $line (split /\n/, $1) {
        if ($line =~ /^([A-Za-z_][\w-]*):\s*(.*)$/) {
            ($key, my $v) = ($1, $2);
            $fm{$key} = $v =~ /^\[/ ? _yaml_list($v) : $v eq '' ? '' : _yaml_scalar($v);
        } elsif (defined $key && $line =~ /^\s+-\s+(.*)$/) {
            $fm{$key} = [] unless ref $fm{$key};
            push @{ $fm{$key} }, _yaml_scalar($1);
        }
    }
    return (\%fm, $text);
}

sub anchor {
    my $h = lc plain(shift);
    $h =~ s/[^\w\- ]//g;    # \w is Unicode-aware on decoded text, like GitHub
    $h =~ s/ /-/g;
    return $h;
}

sub slug {
    my $s = lc plain(shift);
    my %tr = ('ą'=>'a','ć'=>'c','ę'=>'e','ł'=>'l','ń'=>'n','ó'=>'o','ś'=>'s','ź'=>'z','ż'=>'z','ä'=>'a','ö'=>'o',
              'ü'=>'u','ß'=>'ss','é'=>'e','è'=>'e','á'=>'a','à'=>'a','í'=>'i','ú'=>'u','ç'=>'c','ñ'=>'n','ø'=>'o',
              'å'=>'a','æ'=>'ae','č'=>'c','š'=>'s','ž'=>'z','ř'=>'r','ý'=>'y');
    $s =~ s/([^\x00-\x7f])/exists $tr{$1} ? $tr{$1} : '-'/ge;
    $s =~ s/[^a-z0-9]+/-/g;
    $s =~ s/^-+|-+$//g;
    return $s;
}

sub plain {
    my $s = shift // '';
    $s =~ s/!?\[([^\]]*)\]\([^)]*\)/$1/g;
    $s =~ s/`([^`]*)`/$1/g;
    $s =~ s/(\*\*|__)(.+?)\1/$2/g;
    $s =~ s/(?<![\w*])\*(?!\s)(.+?)(?<!\s)\*(?![\w*])/$1/g;
    $s =~ s/<[^>]*>//g;
    $s =~ s/\s+/ /g;
    $s =~ s/^ | $//g;
    return $s;
}

sub _norm_path {
    my $p = shift;
    my @out;
    for my $part (split m{/}, $p) {
        next if $part eq '' || $part eq '.';
        if ($part eq '..') { pop @out } else { push @out, $part }
    }
    return join '/', @out;
}

sub _links_in {
    my ($dir, $text) = @_;
    my @links;
    my $t = $text;
    $t =~ s/(`+).*?\1//g;
    while ($t =~ /(?<!!)\[([^\]]*)\]\(\s*<?([^)\s>]*)>?[^)]*\)/g) {
        my ($label, $target) = ($1, $2);
        next if $target eq '' || $target =~ m{^[A-Za-z][A-Za-z0-9+.-]*:} || $target =~ m{^/};
        my ($path, $anc) = $target =~ /^([^#]*)(?:#(.*))?$/;
        $path =~ s/%([0-9A-Fa-f]{2})/chr(hex($1))/ge;
        push @links, { text => plain($label), anchor => $anc // '',
                       path => $path eq '' ? '' : _norm_path($dir eq '.' ? $path : "$dir/$path") };
    }
    return \@links;
}

sub read_note {
    my ($kb, $path) = @_;
    my $raw = _slurp("$kb/$path");
    return undef unless defined $raw;
    my ($fm, $body) = parse_front_matter($raw);
    (my $dir = $path) =~ s{/?[^/]*$}{};
    $dir = '.' if $dir eq '';
    my (@headings, $fence);
    my $n = 0;
    for my $line (split /\n/, $body) {
        $n++;
        if ($line =~ /^\s{0,3}(`{3,}|~{3,})/) { $fence = $fence ? undef : 1; next }
        next if $fence;
        push @headings, { level => length $1, text => plain($2), anchor => anchor($2), line => $n }
            if $line =~ /^(#{1,6})\s+(.*?)\s*#*\s*$/;
    }
    my $title = $fm->{title} // (@headings ? $headings[0]{text} : $path);
    my $note = { path => $path, dir => $dir, fm => $fm, title => $title, body => $body, headings => \@headings };
    $note->{links} = _links_in($dir, $body);
    return $note;
}

sub section {
    my ($note, $heading) = @_;
    my @lines = split /\n/, $note->{body};
    my ($start, $level);
    for my $h (@{ $note->{headings} }) {
        if (!defined $start) {
            ($start, $level) = ($h->{line}, $h->{level}) if $h->{text} eq $heading || $h->{anchor} eq anchor($heading);
        } elsif ($h->{level} <= $level) {
            return join "\n", @lines[$start .. $h->{line} - 2];
        }
    }
    return defined $start ? join("\n", @lines[$start .. $#lines]) : undef;
}

sub _split_row {
    my $line = shift;
    $line =~ s/^\s*\|//; $line =~ s/\|\s*$//;
    my @cells;
    my $cur = '';
    my $code = 0;
    for my $ch (split //, $line) {
        if ($ch eq '`') { $code = !$code }
        if ($ch eq '|' && !$code && $cur !~ /\\$/) { push @cells, $cur; $cur = ''; next }
        $cur .= $ch;
    }
    push @cells, $cur;
    s/^\s+|\s+$//g for @cells;
    s/\\\|/|/g for @cells;
    return \@cells;
}

sub tables {
    my $note = shift;
    my @lines = split /\n/, $note->{body};
    my (@tables, $cur, $heading, $anc, $fence);
    ($heading, $anc) = ('', '');
    for my $i (0 .. $#lines) {
        my $l = $lines[$i];
        if ($l =~ /^\s{0,3}(`{3,}|~{3,})/) { $fence = $fence ? undef : 1; $cur = undef; next }
        next if $fence;
        if ($l =~ /^(#{1,6})\s+(.*?)\s*#*\s*$/) { ($heading, $anc) = (plain($2), anchor($2)); $cur = undef; next }
        if ($l =~ /^\s*\|/) {
            if (!$cur) {
                next unless $i < $#lines && $lines[$i + 1] =~ /^\s*\|?\s*:?-{3,}/;
                $cur = { heading => $heading, anchor => $anc, header => [ map { plain($_) } @{ _split_row($l) } ],
                         rows => [] };
                push @tables, $cur;
            } elsif ($l !~ /^\s*\|?\s*:?-{3,}:?\s*(\|\s*:?-{3,}:?\s*)*\|?\s*$/) {
                push @{ $cur->{rows} }, _split_row($l);
            }
        } else {
            $cur = undef;
        }
    }
    return \@tables;
}

sub table_rows {
    my $t = shift;
    my @out;
    for my $r (@{ $t->{rows} }) {
        my %h;
        @h{ @{ $t->{header} } } = map { $r->[$_] // '' } 0 .. $#{ $t->{header} };
        push @out, \%h;
    }
    return \@out;
}

sub kv_table {
    my ($note, $heading) = @_;
    for my $t (@{ tables($note) }) {
        next if defined $heading && $t->{heading} ne $heading && $t->{anchor} ne anchor($heading);
        next unless @{ $t->{header} } >= 2;
        return { map { (plain($_->[0]) => $_->[1] // '') } @{ $t->{rows} } };
    }
    return {};
}

sub cell_links {
    my ($note, $cell) = @_;
    return _links_in($note->{dir}, $cell // '');
}

sub _tags { my $t = shift->{fm}{ $CONV{tags_field} }; return ref $t ? @$t : defined $t && $t ne '' ? ($t) : () }
sub _status { my $s = shift->{fm}{ $CONV{status_field} }; return defined $s && !ref $s ? $s : '' }

sub visible {
    my ($note, $audience) = @_;
    my $status = _status($note);
    return 0 if _in($status, $CONV{hidden_statuses});
    if (($audience // 'internal') eq 'client') {
        return 0 if _in($status, $CONV{client_hidden_statuses});
        my %hide = map { lc($_) => 1 } @{ $CONV{client_hidden_tags} };
        return 0 if grep { $hide{ lc $_ } } _tags($note);
    }
    return 1;
}

sub strip_callouts {
    my ($md, $audience) = @_;
    my @out;
    my $client = ($audience // 'internal') eq 'client';
    my ($drop, $in) = (0, 0);
    for my $line (split /\n/, $md // '') {
        if ($line =~ /^\s*>\s*\[!(\w+)\]\s*(.*)$/) {
            my ($kind, $rest) = (lc $1, $2);
            my $c = $CONV{callouts}{$kind} || {};
            ($drop, $in) = ($client && ($c->{client} // 'keep') eq 'drop', 1);
            next if $drop;
            $line = ($c->{label} // '') . $rest;
        } elsif ($in && $line =~ /^\s*>\s?(.*)$/) {
            next if $drop;
            $line = $1;
        } else {
            ($drop, $in) = (0, 0);
        }
        push @out, $line;
    }
    return join "\n", @out;
}

sub html_escape {
    my $s = shift // '';
    $s =~ s/&/&amp;/g; $s =~ s/</&lt;/g; $s =~ s/>/&gt;/g; $s =~ s/"/&quot;/g; $s =~ s/'/&#39;/g;
    return $s;
}

# --- the atlas graph ------------------------------------------------------------------------------------------------

# new_atlas(kb => slug, name => ..., audience => ..., kinds => {k => {label}}, views => [ {id, label, form, kinds, rels, about} ])
sub new_atlas {
    my %m = @_;
    return { kb => $m{kb}, name => $m{name} // $m{kb}, audience => $m{audience} // 'internal',
             as_of => '', kinds => $m{kinds} || {}, views => $m{views} || [], items => {}, links => [],
             skipped => [], published => $m{published} // '' };
}

# add_item($atlas, $note, id => 'kind/slug', kind => ..., title => ..., summary => ..., anchor => ..., fields => {}, date => ...)
sub add_item {
    my ($at, $note, %i) = @_;
    die "add_item: kind '$i{kind}' is not declared\n" unless $at->{kinds}{ $i{kind} };
    my $id = $i{id} // "$i{kind}/" . slug($i{title});
    my %item = (id => $id, kind => $i{kind}, title => plain($i{title}),
                summary => plain(strip_callouts($i{summary} // '', $at->{audience})),
                note => $note->{path} . ($i{anchor} ? "#$i{anchor}" : ''),
                status => $i{status} // _status($note),
                fields => { map { ($_ => plain(strip_callouts($i{fields}{$_}, $at->{audience}))) }
                            grep { defined $i{fields}{$_} && $i{fields}{$_} ne '' } keys %{ $i{fields} || {} } });
    $item{date} = $i{date} if $i{date};
    $item{tags} = [ sort(_tags($note)) ] if _tags($note);
    my ($upd) = grep { defined && !ref } map { $note->{fm}{$_} } @{ $CONV{date_fields} };
    $upd //= '';
    $at->{as_of} = $upd if $upd =~ /^\d{4}-\d\d-\d\d$/ && $upd gt $at->{as_of};
    $at->{items}{$id} = \%item;
    return $id;
}

sub add_link {
    my ($at, $from, $to, $rel) = @_;
    push @{ $at->{links} }, { from => $from, to => $to, rel => $rel } if defined $from && defined $to && $from ne $to;
}

# skip($atlas, $kind, $note_path, $reason): an item the design expects but the KB doesn't yet support.
sub skip {
    my ($at, $kind, $path, $reason) = @_;
    push @{ $at->{skipped} }, { kind => $kind, note => $path, reason => $reason };
}

# item_for_path($atlas, $path[, $anchor]) -> the item a link to that note (and anchor) points at: the one item from
# that anchor, else the only item from that note; undef when there is none or it is ambiguous (a table of many items)
sub item_for_path {
    my ($at, $path, $anc) = @_;
    my @from = grep { (split /#/, $_->{note}, 2)[0] eq $path } values %{ $at->{items} };
    if (defined $anc && $anc ne q()) {
        my @x = grep { (split /#/, $_->{note}, 2)[1] // q() } @from;
        @x = grep { (split /#/, $_->{note}, 2)[1] eq $anc } @x;
        return $x[0]{id} if @x == 1;
    }
    return @from == 1 ? $from[0]{id} : undef;
}

sub _json {
    my $j = JSON::PP->new->utf8->canonical->pretty->space_before(0);
    my $s = $j->encode(shift);
    # Safe inside <script> and when sniffed as HTML: no raw < > & from KB text.
    $s =~ s/</\\u003c/g; $s =~ s/>/\\u003e/g; $s =~ s/&/\\u0026/g;
    $s =~ s/\x{2028}/\\u2028/g; $s =~ s/\x{2029}/\\u2029/g;
    return $s;
}

# write_atlas($atlas, $file): drops links to unknown items (recorded as skipped), sorts, writes JSON.
sub write_atlas {
    my ($at, $file) = @_;
    my %seen;
    my @links;
    for my $l (sort { $a->{from} cmp $b->{from} || $a->{to} cmp $b->{to} || $a->{rel} cmp $b->{rel} } @{ $at->{links} }) {
        next if $seen{"$l->{from}\0$l->{to}\0$l->{rel}"}++;
        my $missing = !$at->{items}{ $l->{from} } ? $l->{from} : !$at->{items}{ $l->{to} } ? $l->{to} : undef;
        if (defined $missing) {
            my $src = $at->{items}{ $l->{from} } || $at->{items}{ $l->{to} };
            skip($at, (split m{/}, $missing)[0], $src ? (split /#/, $src->{note})[0] : '',
                 "$l->{rel} link to $missing, which is not in the atlas");
            next;
        }
        push @links, $l;
    }
    my %sk;
    my @skipped = grep { !$sk{"$_->{kind}\0$_->{note}\0$_->{reason}"}++ }
                  sort { $a->{kind} cmp $b->{kind} || $a->{note} cmp $b->{note} || $a->{reason} cmp $b->{reason} }
                  @{ $at->{skipped} };
    my $out = { kb => $at->{kb}, name => $at->{name}, audience => $at->{audience}, as_of => $at->{as_of},
                kinds => $at->{kinds}, views => $at->{views}, published => $at->{published},
                items => [ map { $at->{items}{$_} } sort keys %{ $at->{items} } ], links => \@links,
                skipped => \@skipped };
    my $fh;
    if (defined $file && $file ne '-') { open($fh, '>:raw', $file) or die "cannot write $file\n" }
    else { $fh = \*STDOUT; binmode $fh, ':raw' }
    print $fh _json($out);
    close $fh if defined $file && $file ne '-';
}

1;
