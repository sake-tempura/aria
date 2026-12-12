// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'community_roles_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(communityRoles)
final communityRolesProvider = CommunityRolesFamily._();

final class CommunityRolesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RolesListResponse>>,
          List<RolesListResponse>,
          FutureOr<List<RolesListResponse>>
        >
    with
        $FutureModifier<List<RolesListResponse>>,
        $FutureProvider<List<RolesListResponse>> {
  CommunityRolesProvider._({
    required CommunityRolesFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'communityRolesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$communityRolesHash();

  @override
  String toString() {
    return r'communityRolesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RolesListResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RolesListResponse>> create(Ref ref) {
    final argument = this.argument as Account;
    return communityRoles(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is CommunityRolesProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$communityRolesHash() => r'2e72690b245f35a40c2cce363e949612d17ba08a';

final class CommunityRolesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<RolesListResponse>>, Account> {
  CommunityRolesFamily._()
    : super(
        retry: null,
        name: r'communityRolesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  CommunityRolesProvider call(Account account) =>
      CommunityRolesProvider._(argument: account, from: this);

  @override
  String toString() => r'communityRolesProvider';
}

@ProviderFor(assignedCommunityRoles)
final assignedCommunityRolesProvider = AssignedCommunityRolesFamily._();

final class AssignedCommunityRolesProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<RolesListResponse>>,
          List<RolesListResponse>,
          FutureOr<List<RolesListResponse>>
        >
    with
        $FutureModifier<List<RolesListResponse>>,
        $FutureProvider<List<RolesListResponse>> {
  AssignedCommunityRolesProvider._({
    required AssignedCommunityRolesFamily super.from,
    required Account super.argument,
  }) : super(
         retry: null,
         name: r'assignedCommunityRolesProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$assignedCommunityRolesHash();

  @override
  String toString() {
    return r'assignedCommunityRolesProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<List<RolesListResponse>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<RolesListResponse>> create(Ref ref) {
    final argument = this.argument as Account;
    return assignedCommunityRoles(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is AssignedCommunityRolesProvider &&
        other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$assignedCommunityRolesHash() =>
    r'26bfb77bac608054e111ea9892a334783380dbd1';

final class AssignedCommunityRolesFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<List<RolesListResponse>>, Account> {
  AssignedCommunityRolesFamily._()
    : super(
        retry: null,
        name: r'assignedCommunityRolesProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  AssignedCommunityRolesProvider call(Account account) =>
      AssignedCommunityRolesProvider._(argument: account, from: this);

  @override
  String toString() => r'assignedCommunityRolesProvider';
}
