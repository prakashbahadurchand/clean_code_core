import 'dart:async';

import 'package:clean_code_core/src/base/base.dart';
import 'package:clean_code_core/src/network/network.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gql_exec/gql_exec.dart' show GraphQLError;

class _Repository extends BaseRemoteRepository {
  const _Repository();
}

class _CustomRepository extends BaseRemoteRepository {
  const _CustomRepository();

  @override
  Failure mapFailure(Object error, StackTrace stackTrace) =>
      error is FormatException
      ? const CacheFailure('custom')
      : super.mapFailure(error, stackTrace);
}

class _ReportingRepository extends BaseRemoteRepository {
  _ReportingRepository();
  final reports = <(Object, Failure)>[];

  @override
  Map<String, FailureBuilder> get failureCodes => const {
    'EMAIL_TAKEN': ValidationFailure.new,
  };

  @override
  void onError(Object error, StackTrace stackTrace, Failure failure) {
    reports.add((error, failure));
    if (error is StateError) throw Exception('reporting is broken');
  }
}

class _ParseMapper extends Mapper<String, int> {
  const _ParseMapper();

  @override
  int toEntity(String model) => int.parse(model);
}

void main() {
  const repo = _Repository();
  const mapper = _ParseMapper();
  const offline = NetworkException();

  test('safeCall wraps success and failure', () async {
    expect(await repo.safeCall(() async => 1), const Result.success(1));
    expect(
      await repo.safeCall<int>(() async => throw offline),
      const Result<int>.error(NetworkFailure()),
    );
    expect(
      (await repo.safeCall<int>(() => throw offline)).failureOrNull,
      const NetworkFailure(),
    );
  });

  test('safeMappedCall maps, and catches call and mapper errors', () async {
    expect(
      await repo.safeMappedCall(() async => '7', mapper),
      const Result.success(7),
    );
    expect(
      (await repo.safeMappedCall(
        () async => throw offline,
        mapper,
      )).failureOrNull,
      const NetworkFailure(),
    );
    expect(
      (await repo.safeMappedCall(() async => 'x', mapper)).failureOrNull,
      isA<UnexpectedFailure>(),
    );
  });

  test('safeMappedListCall maps every item', () async {
    expect(
      (await repo.safeMappedListCall(
        () async => ['1', '2'],
        mapper,
      )).dataOrNull,
      [1, 2],
    );
    expect(
      (await repo.safeMappedListCall(
        () async => throw offline,
        mapper,
      )).failureOrNull,
      const NetworkFailure(),
    );
  });

  group('safeMappedStream', () {
    test('turns errors into results and keeps going', () async {
      final controller = StreamController<String>();
      final results = repo
          .safeMappedStream(() => controller.stream, mapper)
          .toList();
      controller
        ..add('1')
        ..addError(offline)
        ..add('x')
        ..add('2');
      await controller.close();

      expect((await results).map((r) => r.dataOrNull), [1, null, null, 2]);
      expect((await results)[1].failureOrNull, const NetworkFailure());
      expect((await results)[2].failureOrNull, isA<UnexpectedFailure>());
    });

    test('catches a synchronous throw', () {
      expect(
        repo.safeMappedStream(() => throw offline, mapper),
        emitsInOrder([const Result<int>.error(NetworkFailure()), emitsDone]),
      );
    });

    test('supports lists through mapper.list', () async {
      final result = await repo
          .safeMappedStream(() => Stream.value(['1', '2']), mapper.list)
          .single;
      expect(result.dataOrNull, [1, 2]);
    });
  });

  test('onError sees each failure once, and codes are mapped', () async {
    final reporting = _ReportingRepository();
    const taken = GraphQLRemoteException([
      GraphQLError(message: 'Taken', extensions: {'code': 'EMAIL_TAKEN'}),
    ]);
    await reporting.safeCall<int>(() async => throw taken);
    await reporting
        .safeMappedStream(() => Stream<String>.error(offline), mapper)
        .last;
    await reporting.safeCall(() async => 1);
    expect(reporting.reports, [
      (taken, const ValidationFailure('Taken')),
      (offline, const NetworkFailure()),
    ]);
  });

  test('a broken onError does not break the call', () async {
    final uncaught = <Object>[];
    final result = await runZonedGuarded(
      () => _ReportingRepository().safeCall<int>(() => throw StateError('x')),
      (error, _) => uncaught.add(error),
    );
    expect(result!.failureOrNull, isA<UnexpectedFailure>());
    expect(uncaught, hasLength(1));
  });

  test('mapFailure override applies to calls and streams', () async {
    const custom = _CustomRepository();
    const failure = CacheFailure('custom');
    expect(
      (await custom.safeMappedCall(() async => 'x', mapper)).failureOrNull,
      failure,
    );
    expect(
      (await custom.safeMappedStream(() => Stream.value('x'), mapper).single)
          .failureOrNull,
      failure,
    );
    expect(
      (await custom.safeCall<int>(() => throw offline)).failureOrNull,
      const NetworkFailure(),
    );
  });
}
