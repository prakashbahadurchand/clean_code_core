/// Web fallback: `dart:io` connectivity errors do not exist there.
bool isSocketError(Object error) => false;
