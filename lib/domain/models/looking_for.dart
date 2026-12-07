/// What someone is on the app for. Picked once in setup, shown as a badge on the profile and
/// usable as a discovery filter.
enum LookingFor {
  longTerm('Long-term partner'),
  casual('Something casual'),
  friends('New friends'),
  notSure('Not sure yet'),
  exploring('Open to exploring');

  const LookingFor(this.label);
  final String label;
}
