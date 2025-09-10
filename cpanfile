requires 'perl', '5.020001';

# Core Mojolicious dependencies
requires 'Mojolicious', '>= 9.0';
requires 'Mojo::JSON';
requires 'Mojo::Util';

# Additional utilities
requires 'Digest::MD5';
requires 'Path::Tiny';
requires 'File::Slurper';

# Development dependencies
on 'develop' => sub {
    requires 'Carton';
    requires 'Test::More';
    requires 'Test::Mojo';
    requires 'Test::Deep';
    requires 'Perl::Critic';
    requires 'Perl::Tidy';
};

# Test dependencies
on 'test' => sub {
    requires 'Test::More', '>= 0.98';
    requires 'Test::Mojo';
    requires 'Test::Deep';
    requires 'JSON::PP';
};