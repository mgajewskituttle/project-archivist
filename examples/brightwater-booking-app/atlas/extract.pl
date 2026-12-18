#!/usr/bin/env perl
# Brightwater booking app: KB -> atlas.json. Written by /project-archivist:atlas for this KB's structure; see
# design.md for what each view reads and why. Run through build.sh, not on its own.
# Usage: perl atlas/extract.pl --kb DIR [--audience internal|client] > atlas.json
use strict;
use warnings;
use utf8;
use FindBin;
use Getopt::Long;
require "$FindBin::Bin/atlas-lib.pl";

my ($kb, $audience) = ('.', 'internal');
GetOptions('kb=s' => \$kb, 'audience=s' => \$audience) or die "usage: extract.pl --kb DIR [--audience A]\n";
my $client = $audience eq 'client';

my $atlas = new_atlas(
    kb => 'brightwater-booking-app', name => 'Brightwater booking app', audience => $audience,
    kinds => {
        component    => { label => 'Components' },
        integration  => { label => 'External systems' },
        requirement  => { label => 'Requirements' },
        person       => { label => 'People' },
        organization => { label => 'Organizations' },
        meeting      => { label => 'Meetings' },
        decision     => { label => 'Decisions' },
        question     => { label => 'Open questions', fields => [ 'Status', 'Raised', 'Owner' ] },
        term         => { label => 'Glossary', fields => [ 'Meaning', 'Original' ] },
    },
    views => [
        { id => 'systems', label => 'Systems', form => 'columns', kinds => [ 'component', 'integration' ],
          rels => [ 'talks to' ], subtitle => 'Technology',
          about => 'What the app is made of and what it talks to. Hover a box to see its connections.' },
        { id => 'scope', label => 'Scope', form => 'columns', kinds => [ 'requirement', 'integration' ],
          rels => [ 'relies on' ], subtitle => 'Requirement',
          about => 'MVP requirements (spec v0.3, draft) and the external systems they rely on.' },
        { id => 'people', label => "Who's who", form => 'columns', kinds => [ 'person', 'organization' ],
          rels => [ 'works for' ], subtitle => 'Role',
          about => 'People on the project and the organization each works for.' },
        { id => 'timeline', label => 'Meetings and decisions', form => 'timeline', kinds => [ 'meeting', 'decision' ],
          rels => [ 'decided at' ], about => 'What was agreed, when, and where.' },
        ($client ? () : (
        { id => 'questions', label => 'Open questions', form => 'table', kinds => [ 'question' ],
          about => 'Unknowns and contradictions, from open-questions.md.' })),
        { id => 'glossary', label => 'Glossary', form => 'table', kinds => [ 'term' ] },
    ],
);

sub note { return read_note($kb, shift) }
# Ids of one-note items come from the file name, so they survive title edits: people/claire-morgan.md -> person/claire-morgan.
sub file_id { my ($kind, $p) = @_; $p =~ s{^.*/|\.md$}{}g; return "$kind/$p" }
# Requirements and integrations are the client's own spec: shown in the client edition too, marked draft.
sub shown { my ($n, %o) = @_; return $n && ($o{drafts_ok} && $client ? ($n->{fm}{status} // '') ne 'outdated' : visible($n, $audience)) }

# --- components (technical/architecture.md, the Component table) -----------------------------------------------
my %by_title;    # lowercased title -> item id, to resolve "Talks to" names
my $arch = note('technical/architecture.md');
my @talks;
if (shown($arch, drafts_ok => 1)) {
    for my $t (grep { $_->{header}[0] eq 'Component' } @{ tables($arch) }) {
        for my $r (@{ table_rows($t) }) {
            my $id = add_item($atlas, $arch, kind => 'component', title => $r->{Component}, anchor => '',
                              fields => { Technology => $r->{Technology}, 'Talks to' => $r->{'Talks to'} },
                              summary => '');
            $by_title{ lc plain($r->{Component}) } = $id;
            my ($tech) = split /\s*,\s*/, lc plain($r->{Technology});    # "PostgreSQL, EU region" is also "postgresql"
            $by_title{$tech} //= $id if $tech;
            push @talks, [ $id, $r->{'Talks to'} ];
        }
    }
}

# --- integrations (technical/integrations.md, one ## section per external system with a Field/Value table) -------
my $int = note('technical/integrations.md');
my @mentions;
if (shown($int, drafts_ok => 1)) {
    for my $h (grep { $_->{level} == 2 && $_->{text} ne 'Environments' } @{ $int->{headings} }) {
        my $kv = kv_table($int, $h->{text});
        my %f = map { ($_ => $kv->{$_}) } grep { $_ ne 'Contact' } keys %$kv;
        my $id = add_item($atlas, $int, kind => 'integration', title => $h->{text}, anchor => $h->{anchor},
                          summary => $kv->{Purpose} // '', fields => \%f);
        $by_title{ lc $h->{text} } = $id;
        (my $short = lc $h->{text}) =~ s/\s+\S+$//;    # "MedRecord EHR" is also "MedRecord"
        $by_title{$short} //= $id;
        push @mentions, [ $id, join ' ', values %$kv ];
        skip($atlas, 'integration', $int->{path}, "$h->{text}: no Purpose row") unless $kv->{Purpose};
    }
}

# Components talk to components and external systems, by name ("booking service, notification service").
for my $t (@talks) {
    my ($from, $cell) = @$t;
    for my $name (map { lc plain($_) } split /\s*,\s*/, $cell // '') {
        next if $name eq '' || $name eq '—';
        (my $base = $name) =~ s/\s*\(.*\)$//;
        my $to = $by_title{$base};
        ($to) = map { $by_title{$_} } grep { index($base, $_) == 0 } sort keys %by_title unless $to;
        $to ? add_link($atlas, $from, $to, 'talks to')
            : skip($atlas, 'component', 'technical/architecture.md', "'$name' in Talks to is not a known component or system");
    }
}

# --- requirements (domain/requirements.md, FR/NFR tables) --------------------------------------------------------
my $req = note('domain/requirements.md');
if (shown($req, drafts_ok => 1)) {
    for my $t (grep { $_->{header}[0] eq 'ID' } @{ tables($req) }) {
        for my $r (@{ table_rows($t) }) {
            my $id = add_item($atlas, $req, kind => 'requirement', id => 'requirement/' . slug($r->{ID}),
                              title => "$r->{ID} " . plain($r->{Requirement}), anchor => $t->{anchor},
                              fields => { Requirement => $r->{Requirement}, Source => $r->{Source},
                                          Type => $r->{ID} =~ /^NFR/ ? 'non-functional' : 'functional' });
            for my $l (@{ cell_links($req, $r->{Requirement}) }) {
                my $to = item_for_path($atlas, $l->{path}, $l->{anchor});
                add_link($atlas, $id, $to, 'relies on') if $to && $to =~ m{^integration/};
            }
        }
    }
}
# An integration row that names a requirement ("reminders (FR-3)") means the requirement relies on it.
for my $m (@mentions) {
    my ($int_id, $text) = @$m;
    add_link($atlas, 'requirement/' . slug($_), $int_id, 'relies on') for $text =~ /\b((?:N?FR)-\d+)\b/g;
}

# --- people and organizations (people/*.md: organizations are tagged "organization") -------------------------------
for my $p (grep { m{^people/} } kb_notes($kb)) {
    my $n = note($p);
    next unless shown($n);
    my $is_org = grep { $_ eq 'organization' } @{ $n->{fm}{tags} || [] };
    my $kv = kv_table($n);
    my ($first) = grep { length && !/^\|/ && !/^#/ } split /\n/, $n->{body};
    my $id = add_item($atlas, $n, kind => $is_org ? 'organization' : 'person', id => file_id($is_org ? q(organization) : q(person), $p),
                      title => $n->{title}, summary => $is_org ? ($first // '') : '',
                      fields => $is_org ? {} : { Role => $kv->{Role} });    # work facts only; no contacts in the atlas
    next if $is_org;
    my ($org) = @{ cell_links($n, $kv->{Organization} // '') };
    $org ? add_link($atlas, $id, file_id(q(organization), $org->{path}), q(works for))
         : skip($atlas, 'person', $p, 'no Organization row');
}

# --- meetings and decisions ---------------------------------------------------------------------------------------
for my $p (grep { m{^meetings/\d{4}-\d\d-\d\d-} } kb_notes($kb)) {
    my $n = note($p);
    next unless shown($n);
    my ($date) = $p =~ m{(\d{4}-\d\d-\d\d)};
    my $att = (grep { $_->{header}[0] eq 'Attendee' } @{ tables($n) })[0];
    my $id = add_item($atlas, $n, kind => q(meeting), id => file_id(q(meeting), $p), title => $n->{title}, date => $date,
                      summary => plain((split /\n\n/, section($n, 'Goal') // '')[1] // ''),
                      fields => { Attendees => join(', ', map { plain($_->[0]) } @{ $att ? $att->{rows} : [] }) });
    for my $r (@{ $att ? $att->{rows} : [] }) {
        my ($who) = @{ cell_links($n, $r->[0]) };
        $who ? add_link($atlas, file_id(q(person), $who->{path}), $id, q(attended))
             : skip($atlas, q(meeting), $p, "attendee " . plain($r->[0]) . " has no person note");
    }
}
for my $p (grep { m{^decisions/\d{4}-} } kb_notes($kb)) {
    my $n = note($p);
    next unless shown($n);
    my $kv = kv_table($n);
    my ($date) = ($kv->{Date} // '') =~ /(\d{4}-\d\d-\d\d)/;
    my $id = add_item($atlas, $n, kind => q(decision), id => file_id(q(decision), $p), title => $n->{title}, date => $date,
                      summary => plain(section($n, 'Decision') // ''),
                      fields => { 'Decided by' => $kv->{'Decided by'}, Status => $kv->{Status} });
    skip($atlas, 'decision', $p, 'no Date row') unless $date;
    for my $l (@{ cell_links($n, $kv->{Date} // '') }) {
        my $to = item_for_path($atlas, $l->{path});
        add_link($atlas, $id, $to, 'decided at') if $to;
    }
}

# --- open questions (internal edition only) ------------------------------------------------------------------------
unless ($client) {
    my $q = note('open-questions.md');
    for my $t (grep { $_->{header}[0] eq '#' } @{ tables($q) }) {
        for my $r (@{ table_rows($t) }) {
            my $id = add_item($atlas, $q, kind => 'question', id => 'question/' . slug($r->{'#'}),
                              title => "$r->{'#'} " . plain($r->{Question}), status => '',
                              summary => $r->{'Context / source'},
                              fields => { Status => $r->{Status}, Raised => $r->{Raised}, Owner => $r->{Owner} });
            for my $l (@{ cell_links($q, $r->{'Context / source'}) }) {
                my $to = item_for_path($atlas, $l->{path}, $l->{anchor});
                add_link($atlas, $id, $to, 'about') if $to;
            }
        }
    }
}

# --- glossary --------------------------------------------------------------------------------------------------------
my $g = note('overview/glossary.md');
if (shown($g, drafts_ok => 1)) {
    for my $t (grep { $_->{header}[0] eq 'Term' } @{ tables($g) }) {
        for my $r (@{ table_rows($t) }) {
            my $id = add_item($atlas, $g, kind => 'term', title => $r->{Term}, anchor => $t->{anchor},
                              summary => $r->{Meaning}, fields => { Meaning => $r->{Meaning}, Original => $r->{Original} });
            for my $l (@{ cell_links($g, $r->{Source}) }) {
                my $to = item_for_path($atlas, $l->{path}, $l->{anchor});
                add_link($atlas, $id, $to, 'defined in') if $to;
            }
        }
    }
}

write_atlas($atlas, '-');
