package SOMI::Web::Plugin::OHIFViewer;

# плагин обеспечивающий запуск окна с OHIF Viewer

use Mojo::Base 'Mojolicious::Plugin', -signatures;

use SOMI::Model::Session;

sub register ( $self, $app, $conf ) {

    # Получаем базовый маршрут (или используем переданный в конфиге)
    my $r = $conf->{route} // $app->routes;

    # путь до файлов папки где расположены файлы OHIF
    my $somi_assets_path = $app->config('somi_assets_path');

    # Проверка сессии для всех запросов в /ohif-viewer
    my $auth_r = $r->under(
        '/ohif-viewer' => sub ($c) {

            # Загружаем сессию и пользователя
            my $session = SOMI::Model::Session->new($c);
            my $user    = $session->user;

            return 1 if defined($user);

            $c->render( text => 'Unauthorized', status => 401 );
            return undef;
        }
    );

    # Добавляем обработку GET /ohif-viewer/viewer
    $auth_r->get('/viewer')->to(
        cb => sub ($c) {
            $c->res->headers->cache_control('no-store, no-cache, must-revalidate');
            $c->reply->file("$somi_assets_path/ohif-viewer/index.html");
        }
    );
}

1;

__END__

=pod

Copyright 2026 Evgeny Sabelskiy E<lt>evgeny.sabelskiy@yandex.ruE<gt>

SPDX-License-Identifier: AGPL-3.0-or-later

=cut
