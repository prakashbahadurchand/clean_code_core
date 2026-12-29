/// Converts a data-layer model [M] into a domain entity [E].
///
/// ```dart
/// class UserMapper extends Mapper<UserModel, User> {
///   const UserMapper();
///
///   @override
///   User toEntity(UserModel model) => User(id: model.id, name: model.name);
/// }
/// ```
abstract class Mapper<M, E> {
  /// Creates a [Mapper].
  const Mapper();

  /// Converts a single [model] into its entity.
  E toEntity(M model);

  /// This mapper lifted to collections, e.g. for a stream of lists.
  Mapper<Iterable<M>, List<E>> get list => _ListMapper(this);
}

class _ListMapper<M, E> extends Mapper<Iterable<M>, List<E>> {
  const _ListMapper(this._mapper);

  final Mapper<M, E> _mapper;

  @override
  List<E> toEntity(Iterable<M> model) =>
      model.map(_mapper.toEntity).toList(growable: false);
}
