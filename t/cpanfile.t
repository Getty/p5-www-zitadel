#!/usr/bin/env perl

use strict;
use warnings;

use Carp qw( croak );
use File::Spec;
use FindBin;
use Test::More;
use version;

# The cpanfile is what the installer reads. A module the code loads but the
# cpanfile does not name is not missing at build time, it is missing when the
# library is loaded on a machine where the module is not installed yet.
#
# The lists below name the module the code loads and, behind it, the names the
# cpanfile may carry for it. Where module and distribution differ, the
# distribution counts: HTTP::Request comes with HTTP::Message, URI::Escape
# comes with URI and the two Crypt::PK modules come with CryptX.
#
# LWP::Protocol::https belongs to the transport chain: without it LWP::UserAgent
# answers 501 and no request ever reaches the issuer.

my $cpanfile = File::Spec->catfile( $FindBin::Bin, File::Spec->updir, 'cpanfile' );

plan skip_all => 'cpanfile is not part of the distribution' unless -f $cpanfile;

my ( %runtime, %test, %version );
my ( @runtime_order, @test_order );
my $phase = 'runtime';

open my $fh, '<', $cpanfile or croak "cannot read $cpanfile: $!";
while ( my $line = <$fh> ) {
    if ( $line =~ /^\s*on\s+(\w+)\s*=>\s*sub\s*\{/ ) {
        $phase = $1;
        next;
    }
    if ( $phase ne 'runtime' && $line =~ /^\s*\};/ ) {
        $phase = 'runtime';
        next;
    }
    next unless $line =~ /^\s*requires\s+'([^']+)'(?:\s*,\s*'([^']+)')?/;
    my ( $module, $floor ) = ( $1, $2 );
    $version{$module} = $floor if defined $floor;
    if ( $phase eq 'test' ) {
        $test{$module}    = 1;
        push @test_order,   $module;
    }
    else {
        $runtime{$module} = 1;
        push @runtime_order, $module;
    }
}
close $fh;

my @runtime_prereq = (
    [ 'Crypt::JWT'          => qw( Crypt::JWT ) ],
    [ 'HTTP::Request'       => qw( HTTP::Request HTTP::Message ) ],
    [ 'JSON::MaybeXS'       => qw( JSON::MaybeXS ) ],
    [ 'LWP::Protocol::https' => qw( LWP::Protocol::https ) ],
    [ 'LWP::UserAgent'      => qw( LWP::UserAgent ) ],
    [ 'Moo'                 => qw( Moo ) ],
    [ 'URI::Escape'         => qw( URI::Escape URI ) ],
    [ 'namespace::clean'    => qw( namespace::clean ) ],
);

my @test_prereq = (
    [ 'Crypt::JWT'      => qw( Crypt::JWT ) ],
    [ 'Crypt::PK::ECC'  => qw( Crypt::PK::ECC CryptX ) ],
    [ 'Crypt::PK::RSA'  => qw( Crypt::PK::RSA CryptX ) ],
    [ 'HTTP::Request'   => qw( HTTP::Request HTTP::Message ) ],
    [ 'JSON::MaybeXS'   => qw( JSON::MaybeXS ) ],
    [ 'Moo'             => qw( Moo ) ],
    [ 'Test::Exception' => qw( Test::Exception ) ],
    [ 'Test::More'      => qw( Test::More ) ],
);

# a name the cpanfile carries for a module in the given phase
sub declared {
    my ( $phase, @names ) = @_;
    for my $name ( @names ) {
        return 1 if $phase eq 'test' ? $test{$name} : $runtime{$name};
    }
    return 0;
}

# a runtime prerequisite has to stand in the runtime phase: a name in the test
# phase alone is not installed when the distribution is applied
for my $entry ( @runtime_prereq ) {
    my ( $module, @names ) = @$entry;
    ok( declared( 'runtime', @names ), "$module is a declared prerequisite" );
}

# a test prerequisite is fine in the test phase and in the runtime phase, the
# runtime phase is installed either way
for my $entry ( @test_prereq ) {
    my ( $module, @names ) = @$entry;
    ok(
        declared( 'test', @names ) || declared( 'runtime', @names ),
        "$module is a declared prerequisite for the tests"
    );
}

# A floor stands where the code needs more than the first release of a
# module. JSON::MaybeXS::true and ::false came with JSON::MaybeXS 1.004000;
# with an older one the library dies at compile time on a bareword. The
# defined-or operator // in lib and t came with perl 5.10; a 5.8 perl reads
# it as an empty pattern and stops with a syntax error. Every test ends with
# done_testing, which came with Test::More 0.88; perl 5.10.0 ships 0.72.
# verify_token is a security check: Crypt::JWT before 0.024 accepts a token
# that lacks the iss or aud claim even though verify_iss and verify_aud are
# set, and before 0.023 it does not fail on an unknown kid, which is the
# error that makes verify_token fetch the keys again.
my @floor = (
    [ 'Crypt::JWT'    => '0.024',    'verify_iss/verify_aud croak on a missing claim, kid_keys lookup failed' ],
    [ 'JSON::MaybeXS' => '1.004000', 'JSON::MaybeXS::true and ::false' ],
    [ 'perl'          => '5.010',    'the defined-or operator //' ],
    [ 'Test::More'    => '0.88',     'done_testing' ],
);

for my $entry ( @floor ) {
    my ( $module, $min, $why ) = @$entry;
    my $declared = $version{$module};
    ok(
        defined $declared && version->parse($declared) >= version->parse($min),
        "$module is required at $min or later ($why)"
    ) or diag( "cpanfile: " . ( defined $declared ? $declared : 'no version' ) );
}

# the prerequisites of a phase stand in alphabetical order; the perl floor
# is no module and stands on top
for my $phase ( 'runtime', 'test' ) {
    my @order = grep { $_ ne 'perl' } $phase eq 'test' ? @test_order : @runtime_order;
    is_deeply(
        \@order,
        [ sort { lc $a cmp lc $b } @order ],
        "the $phase prereqs stand in alphabetical order"
    );
}

done_testing;
