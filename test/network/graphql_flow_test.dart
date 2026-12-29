import 'package:clean_code_core/clean_code_core.dart' hide test;
import 'package:flutter_test/flutter_test.dart';
import 'package:gql/language.dart';
import 'package:gql_exec/gql_exec.dart';
import 'package:gql_link/gql_link.dart' show Link;

typedef _UserModel = Map<String, dynamic>;
typedef _User = ({String id, String name});

class _UserMapper extends Mapper<_UserModel, _User> {
  const _UserMapper();

  @override
  _User toEntity(_UserModel model) =>
      (id: model['id'] as String, name: model['name'] as String);
}

class _UserRemoteSource extends BaseGraphQLRemoteSource {
  const _UserRemoteSource(this._link);
  final Link _link;

  static final _getUser = Operation(
    document: parseString(r'query GetUser($id: ID!) { user(id: $id) { id } }'),
    operationName: 'GetUser',
  );

  Future<_UserModel> getUser(String id) => execute(
    _link.request(Request(operation: _getUser, variables: {'id': id})).payloads,
    (data) => data['user'] as _UserModel?,
  );
}

class _UserRepository extends BaseRemoteRepository {
  const _UserRepository(this._source);
  final _UserRemoteSource _source;

  ResultFuture<_User> getUser(String id) =>
      safeMappedCall(() => _source.getUser(id), const _UserMapper());
}

class _GetUser extends UseCase<_User, String> {
  const _GetUser(this._repository);
  final _UserRepository _repository;

  @override
  ResultFuture<_User> call(String params) => _repository.getUser(params);
}

class _UserCubit extends BaseUiCubit<_User> {
  _UserCubit(this._getUser);
  final _GetUser _getUser;

  Future<void> load(String id) => executeResult(call: () => _getUser(id));
}

void main() {
  _UserCubit cubitFor(Response response) {
    final link = Link.from([
      GraphQLLoggerLink(output: (_) {}),
      Link.function((_, [_]) => Stream.value(response)),
    ]);
    final cubit = _UserCubit(
      _GetUser(_UserRepository(_UserRemoteSource(link))),
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('a response travels from the link to the UI state', () async {
    final cubit = cubitFor(
      const Response(
        response: {},
        data: {
          'user': {'id': '1', 'name': 'Ada'},
        },
      ),
    );
    await cubit.load('1');
    expect(cubit.state.dataOrNull, (id: '1', name: 'Ada'));
  });

  test('a GraphQL error becomes a UI failure', () async {
    final cubit = cubitFor(
      const Response(
        response: {},
        errors: [GraphQLError(message: 'User not found')],
      ),
    );
    await cubit.load('1');
    expect(cubit.state.errorMessage, 'User not found');
  });
}
