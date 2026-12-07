/// Spacing scale on a 4-unit grid. Prefer the named steps (xs … xl5); the numeric ones are the
/// older fine-grained values kept for existing components.
abstract final class MeltSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xl2 = 24;
  static const double xl3 = 32;
  static const double xl4 = 40;
  static const double xl5 = 48;

  /// Horizontal padding of every screen.
  static const double screen = 20;

  /// Inner padding of cards.
  static const double card = 16;

  /// Gap between sections.
  static const double section = 32;

  static const double s2 = 2;
  static const double s4 = 4;
  static const double s6 = 6;
  static const double s8 = 8;
  static const double s10 = 10;
  static const double s12 = 12;
  static const double s14 = 14;
  static const double s16 = 16;
  static const double s18 = 18;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s28 = 28;
  static const double s32 = 32;
  static const double s40 = 40;

  /// Content column widths used by screens and overlays.
  static const double columnMax = 448;
  static const double dialogMax = 420;
  static const double toastMax = 400;
  static const double signInButtonMax = 480;
  static const double restoreFailedMax = 360;
}
