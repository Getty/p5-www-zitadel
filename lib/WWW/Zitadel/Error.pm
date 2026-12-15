package WWW::Zitadel::Error;

# ABSTRACT: Structured exception base class for WWW::Zitadel

use Moo;

# namespace::clean must NOT be used here: it would strip the overload
# operator stub that is installed by 'use overload' below.
use overload '""' => sub { $_[0]->message }, fallback => 1;

our $VERSION = '0.002';

=attr message

Human-readable error description. The object stringifies to this value,
so existing C<eval>/C<$@> patterns that match on the error string continue
to work unchanged.

=cut

has message => (
    is       => 'ro',
    required => 1,
);

# Concrete subclasses live one-per-file (Error/Validation.pm, Error/Network.pm,
# Error/API.pm). Load them here so `use WWW::Zitadel::Error` still pulls in the
# whole family — every caller only ever `use`s this module, then references
# ::Validation / ::Network / ::API. Required at runtime, after the base class is
# defined, so each subclass's `extends 'WWW::Zitadel::Error'` resolves cleanly.
require WWW::Zitadel::Error::Validation;
require WWW::Zitadel::Error::Network;
require WWW::Zitadel::Error::API;

1;

__END__

=head1 SYNOPSIS

    use WWW::Zitadel::Management;
    use WWW::Zitadel::Error;

    eval { $mgmt->get_user($id) };
    if (my $err = $@) {
        if (ref $err && $err->isa('WWW::Zitadel::Error::API')) {
            warn "API error (HTTP " . $err->http_status . "): " . $err->message;
        }
        elsif (ref $err && $err->isa('WWW::Zitadel::Error::Validation')) {
            warn "Bad call: " . $err->message;
        }
        else {
            die $err;
        }
    }

=head1 DESCRIPTION

C<WWW::Zitadel::Error> is the exception base class. Loading it also loads its
three concrete subclasses, each of which C<extends> this class and inherits the
stringification overload:

=over 4

=item L<WWW::Zitadel::Error::Validation>

Thrown when a required argument is missing or invalid (empty issuer, missing
user_id, etc.).

=item L<WWW::Zitadel::Error::Network>

Thrown when a request never reached a server: the connection was refused, the
name did not resolve, the TLS handshake failed, the request timed out, or the
HTTP library answered with an internal response. A discovery document or a
JWKS that cannot be fetched is reported this way as well.

=item L<WWW::Zitadel::Error::API>

Thrown when a server answered, but the answer was not successful: the OIDC
endpoints C<token>, C<introspect> and C<userinfo> as well as the Management
API. Carries C<http_status> (the status line string) and C<api_message> (the
reason the server gave: the C<message> of a Management error body, the OAuth
C<error_description> or C<error> of an OIDC endpoint).

=back

All classes overload stringification to return C<message>, so existing code
that inspects C<$@> as a plain string continues to work without modification.

=head1 SEE ALSO

L<WWW::Zitadel>, L<WWW::Zitadel::OIDC>, L<WWW::Zitadel::Management>

=cut
