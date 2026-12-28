package Dist::Conformance::Check::FileTemplate;

# ABSTRACT: A file is its template, with the variables filled in

use 5.040;
use warnings FATAL => 'all';
use re '/aasx';
use Mojo::Base 'Dist::Conformance::Check', -signatures;

use Dist::Conformance::Schema();

=head1 IN A FLAVOR

    checks:
      ClaudeImport:
        module: FileTemplate
        file: CLAUDE.md
        template: templates/CLAUDE.md

=head1 DESCRIPTION

A file that the standard owns whole, such as a F<CLAUDE.md> that only imports
F<AGENTS.md>.  The check passes when the file is its template, byte for byte,
with the variables of F<.conformance.yml> filled in.  It fails when the file is
missing, when it differs, and when a placeholder of the template has no
variable.

The update writes a missing file from its template.  It does not replace a file
that differs, unless C<replace> is true.  A file that differs can hold text
that the repository needs, such as the instructions of an old F<CLAUDE.md>, so
the update tells a person to move that text first.

=head1 CONFIGURATION

=over

=item file

Required.  The path of the file.

=item template

Required.  The path of the template in the standards.

=item replace

Whether an update overwrites a file that differs.  Default false.

=back

=cut

sub config_schema ($) {
    return {
        required   => [qw{file template}],
        properties => {
            file     => $Dist::Conformance::Schema::PATH,
            template => $Dist::Conformance::Schema::PATH,
            replace  => { type => 'boolean', default => 0 },
        },
    };
}

sub check ( $self, $snapshot ) {
    my ( $file, $template ) = @{ $self->config }{qw{file template}};
    my ( $text, @unfilled ) = $self->template($template);
    return ( 'fail', "$template needs the variables " . join( ', ', @unfilled ) . ' in .conformance.yml' ) if @unfilled;
    my $have = $snapshot->content($file) // return ( 'fail', "$file is missing" );
    return ( 'fail', "$file differs from $template" ) if $have ne $text;
    return ( 'pass', "$file is $template" );
}

sub update ( $self, $update ) {
    my ( $file, $template, $replace ) = @{ $self->config }{qw{file template replace}};
    my $have = $update->snapshot->content($file);
    return $self->write_template( $update, $file, $template ) if !defined $have || $replace;

    my ($text) = $self->template($template);
    return if $have eq $text;
    $update->by_hand("$file differs from $template: move what it says that the template lacks to where it belongs, then replace it with the template");
    return;
}

=head1 SEE ALSO

L<Dist::Conformance::Check>

L<Dist::Conformance::Check::ToolConfiguration>

=cut
