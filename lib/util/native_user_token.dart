const nativeUserTokenLength = 16;

bool isNativeUserToken(String? token) {
  return token != null && token.length == nativeUserTokenLength;
}
