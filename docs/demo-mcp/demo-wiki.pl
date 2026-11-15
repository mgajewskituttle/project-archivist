#!/usr/bin/env perl
# demo-wiki: a tiny stand-in for a team wiki, served as an MCP server over stdio. Used only to record the export demo
# (docs/export.tape) without a real wiki account. Pages are Markdown files in $DEMO_WIKI_DIR (default ./demo-wiki).
#   perl demo-wiki.pl            MCP server (newline-delimited JSON-RPC on stdin/stdout)
#   perl demo-wiki.pl list       list the pages
#   perl demo-wiki.pl show [ID]  print a page (default: the newest)
# Tools: list_spaces, search_pages, get_page, create_page, update_page. Core Perl only (JSON::PP).
use strict;
use warnings;
use utf8;
use JSON::PP;
use File::Path qw(make_path);

my $DIR   = $ENV{DEMO_WIKI_DIR} || './demo-wiki';
my $SPACE = $ENV{DEMO_WIKI_SPACE} || 'DEMO';
my $BASE  = 'https://wiki.example.test';
my $J     = JSON::PP->new->utf8->canonical;            # one JSON-RPC message per line, UTF-8 bytes
my $T     = JSON::PP->new->canonical->pretty;          # tool results: a character string inside a message
my $F     = JSON::PP->new->utf8->canonical->pretty;    # the index file

sub index_file { "$DIR/index.json" }
sub load_index {
  open my $fh, '<', index_file() or return { next => 1, pages => {} };
  local $/; my $d = $J->decode(<$fh>); close $fh; $d;
}
sub save_index {
  my ($ix) = @_;
  make_path("$DIR/pages");
  open my $fh, '>', index_file() or die "cannot write index: $!";
  print $fh $F->encode($ix); close $fh;
}
sub page_url { my ($p) = @_; "$BASE/spaces/$p->{space}/pages/$p->{id}" }
sub read_body {
  my ($id) = @_;
  open my $fh, '<:utf8', "$DIR/pages/$id.md" or return '';
  local $/; my $b = <$fh>; close $fh; $b;
}
sub write_body {
  my ($id, $body) = @_;
  make_path("$DIR/pages");
  open my $fh, '>:utf8', "$DIR/pages/$id.md" or die "cannot write page: $!";
  print $fh $body; close $fh;
}
sub summary { my ($p) = @_; { id => $p->{id}, title => $p->{title}, space => $p->{space}, version => $p->{version}, url => page_url($p) } }

my %TOOLS = (
  list_spaces => {
    description => 'List the wiki spaces.',
    schema => { type => 'object', properties => {} },
    run => sub {
      my $ix = load_index(); my %s = ($SPACE => 1); $s{$_->{space}} = 1 for values %{$ix->{pages}};
      [ map { { key => $_, url => "$BASE/spaces/$_" } } sort keys %s ];
    },
  },
  search_pages => {
    description => 'Find pages whose title or text contains the query (case-insensitive). Empty query lists all pages.',
    schema => { type => 'object', properties => { query => { type => 'string' } } },
    run => sub {
      my ($a) = @_; my $q = lc($a->{query} // ''); my $ix = load_index();
      [ map { summary($_) } grep { $q eq '' || index(lc($_->{title}), $q) >= 0 || index(lc(read_body($_->{id})), $q) >= 0 }
        sort { $a->{id} <=> $b->{id} } values %{$ix->{pages}} ];
    },
  },
  get_page => {
    description => 'Get a page by ID, with its Markdown body.',
    schema => { type => 'object', properties => { page_id => { type => 'string' } }, required => ['page_id'] },
    run => sub {
      my ($a) = @_; my $p = load_index()->{pages}{$a->{page_id}} or die "no page $a->{page_id}\n";
      { %{ summary($p) }, body => read_body($p->{id}) };
    },
  },
  create_page => {
    description => 'Create a page in a space. The body is Markdown.',
    schema => { type => 'object', required => ['title', 'body'], properties => {
      space => { type => 'string', description => "space key (default $SPACE)" },
      title => { type => 'string' }, body => { type => 'string' },
      parent_id => { type => 'string', description => 'optional parent page ID' } } },
    run => sub {
      my ($a) = @_; my $ix = load_index(); my $id = $ix->{next}++;
      my $p = { id => $id, title => $a->{title}, space => $a->{space} || $SPACE, version => 1,
                parent_id => $a->{parent_id} // '', created => scalar gmtime, updated => scalar gmtime };
      $ix->{pages}{$id} = $p; write_body($id, $a->{body}); save_index($ix); summary($p);
    },
  },
  update_page => {
    description => 'Replace the body (and optionally the title) of a page; the version goes up by one.',
    schema => { type => 'object', required => ['page_id', 'body'], properties => {
      page_id => { type => 'string' }, body => { type => 'string' }, title => { type => 'string' },
      version_comment => { type => 'string' } } },
    run => sub {
      my ($a) = @_; my $ix = load_index(); my $p = $ix->{pages}{$a->{page_id}} or die "no page $a->{page_id}\n";
      $p->{title} = $a->{title} if defined $a->{title}; $p->{version}++; $p->{updated} = scalar gmtime;
      write_body($p->{id}, $a->{body}); save_index($ix); summary($p);
    },
  },
);

# --- CLI ------------------------------------------------------------------------------------------------------------
if (@ARGV) {
  binmode STDOUT, ':utf8';
  my $ix = load_index(); my @pages = sort { $a->{id} <=> $b->{id} } values %{$ix->{pages}};
  if ($ARGV[0] eq 'list') {
    printf "%-4s %-8s %-3s %s\n", $_->{id}, $_->{space}, "v$_->{version}", $_->{title} for @pages;
    print "(no pages)\n" unless @pages;
  } elsif ($ARGV[0] eq 'show') {
    my $p = defined $ARGV[1] ? $ix->{pages}{$ARGV[1]} : $pages[-1];
    $p or do { print "(no page)\n"; exit 1 };
    print "── demo-wiki · $p->{space} · page $p->{id} · v$p->{version} · ", page_url($p), "\n\n", read_body($p->{id}), "\n";
  } else { die "usage: demo-wiki.pl [list | show [ID]]\n" }
  exit 0;
}

# --- MCP server -----------------------------------------------------------------------------------------------------
$| = 1;
binmode STDIN; binmode STDOUT;
sub reply { print $J->encode({ jsonrpc => '2.0', @_ }), "\n" }
while (my $line = <STDIN>) {
  next unless $line =~ /\S/;
  my $m = eval { $J->decode($line) } or do { reply(id => undef, error => { code => -32700, message => 'parse error' }); next };
  my ($id, $method, $params) = ($m->{id}, $m->{method} // '', $m->{params} || {});
  next unless defined $id;    # notifications (e.g. notifications/initialized) get no reply
  if ($method eq 'initialize') {
    reply(id => $id, result => { protocolVersion => $params->{protocolVersion} || '2025-06-18',
      capabilities => { tools => {} }, serverInfo => { name => 'demo-wiki', version => '1.0.0' },
      instructions => 'A demo team wiki. Pages are Markdown; create_page returns the page URL.' });
  } elsif ($method eq 'ping') {
    reply(id => $id, result => {});
  } elsif ($method eq 'tools/list') {
    reply(id => $id, result => { tools => [ map { { name => $_, description => $TOOLS{$_}{description},
      inputSchema => $TOOLS{$_}{schema} } } sort keys %TOOLS ] });
  } elsif ($method eq 'tools/call') {
    my $t = $TOOLS{ $params->{name} // '' };
    if (!$t) { reply(id => $id, error => { code => -32602, message => "unknown tool $params->{name}" }); next }
    my $out = eval { $t->{run}->($params->{arguments} || {}) };
    if ($@) { reply(id => $id, result => { isError => JSON::PP::true, content => [ { type => 'text', text => "$@" } ] }) }
    else    { reply(id => $id, result => { content => [ { type => 'text', text => $T->encode($out) } ] }) }
  } else {
    reply(id => $id, error => { code => -32601, message => "method not found: $method" });
  }
}
