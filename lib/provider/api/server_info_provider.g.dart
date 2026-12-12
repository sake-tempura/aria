// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'server_info_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(serverInfo)
final serverInfoProvider = ServerInfoFamily._();

final class ServerInfoProvider
    extends
        $FunctionalProvider<
          AsyncValue<ServerInfoResponse>,
          ServerInfoResponse,
          FutureOr<ServerInfoResponse>
        >
    with
        $FutureModifier<ServerInfoResponse>,
        $FutureProvider<ServerInfoResponse> {
  ServerInfoProvider._({
    required ServerInfoFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'serverInfoProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$serverInfoHash();

  @override
  String toString() {
    return r'serverInfoProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ServerInfoResponse> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ServerInfoResponse> create(Ref ref) {
    final argument = this.argument as String;
    return serverInfo(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ServerInfoProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$serverInfoHash() => r'7f3ac7a1b71dc5668e98792a6e5cdf1afbea395f';

final class ServerInfoFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ServerInfoResponse>, String> {
  ServerInfoFamily._()
    : super(
        retry: null,
        name: r'serverInfoProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  ServerInfoProvider call(String host) =>
      ServerInfoProvider._(argument: host, from: this);

  @override
  String toString() => r'serverInfoProvider';
}
