/// What happened when a reading was deleted.
///
/// The account is asked first: a reading the person deleted should not come
/// back on the next load, so the server answers before the device forgets it.
enum VitalsDeleteOutcome {
  /// Gone from the account and the device.
  deleted,

  /// The account does not have this reading (it is already gone, or it was
  /// never sent). The device forgets it too.
  notFound,

  /// The account could not be reached or refused. Nothing was removed.
  failed,
}
