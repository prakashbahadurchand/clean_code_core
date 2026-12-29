import 'dart:io';

/// Whether [error] is a `dart:io` connectivity error.
bool isSocketError(Object error) =>
    error is SocketException || error is TlsException || error is HttpException;
