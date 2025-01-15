extension ImmutableListExt<T> on List<T> {
  List<T> toImmutable() => List.unmodifiable(this);
}
