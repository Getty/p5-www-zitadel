requires 'perl', '5.010';   # the defined-or operator //

requires 'Crypt::JWT', '0.024';   # verify_iss and verify_aud fail on a missing claim
requires 'HTTP::Request';
requires 'JSON::MaybeXS', '1.004000';   # JSON::MaybeXS::true and ::false
requires 'LWP::Protocol::https';
requires 'LWP::UserAgent';
requires 'MIME::Base64';
requires 'Moo';
requires 'namespace::clean';
requires 'URI::Escape';

on test => sub {
    requires 'Crypt::PK::ECC';
    requires 'Crypt::PK::RSA';
    requires 'Test::Exception';
    requires 'Test::More', '0.88';   # done_testing
};
