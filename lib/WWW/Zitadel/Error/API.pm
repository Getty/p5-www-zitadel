package WWW::Zitadel::Error::API;

# ABSTRACT: Raised when the ZITADEL API returns a non-successful HTTP response

our $VERSION = '0.002';

use Moo;
extends 'WWW::Zitadel::Error';
use namespace::clean;

=attr http_status

The HTTP status line returned by the server, e.g. C<"400 Bad Request">.

=attr api_message

The reason the server gave, if any: the C<message> field of the JSON error
body of the Management API, the OAuth C<error_description> or C<error> of an
OIDC endpoint, or the start of the body when it is not JSON.

=cut

has http_status => ( is => 'ro' );
has api_message => ( is => 'ro' );

1;

__END__

=head1 DESCRIPTION

Subclass of L<WWW::Zitadel::Error>. Thrown when a request reached the server
and the answer was not successful: the OIDC endpoints C<token>, C<introspect>
and C<userinfo> as well as the Management API. In addition to the inherited
C<message> attribute and stringification overload, it carries C<http_status>
(the status line string) and C<api_message> (the reason the server gave, if
any).

=head1 SEE ALSO

L<WWW::Zitadel::Error>

=cut
