/// The "Toy Box Toon" look (M13, docs/design/look-and-sound.md): the palettes
/// and the Look setting, the fonts and their type, the theme, the shader and
/// the Canvas fallback that draw every game object the same way, and the
/// widgets every menu is built from.
///
/// The whole look lives here (L1): a later change of look touches this
/// package only, and rules code never imports it.
library;

export 'src/clay/clay_ellipsoid.dart';
export 'src/clay/clay_ink.dart';
export 'src/clay/clay_prism.dart';
export 'src/clay/clay_shades.dart';
export 'src/clay/clay_view.dart';
export 'src/look_choice.dart';
export 'src/page_transitions.dart';
export 'src/route_observer.dart';
export 'src/sticker_shadow.dart';
export 'src/toy_accessory.dart';
export 'src/toy_background.dart';
export 'src/toy_badge.dart';
export 'src/toy_board_time.dart';
export 'src/toy_button.dart';
export 'src/toy_card.dart';
export 'src/toy_character.dart';
export 'src/toy_city_palette.dart';
export 'src/toy_colors.dart';
export 'src/toy_dash.dart';
export 'src/toy_face.dart';
export 'src/toy_focus_ring.dart';
export 'src/toy_font_licenses.dart';
export 'src/toy_glow_field.dart';
export 'src/toy_light.dart';
export 'src/toy_look.dart';
export 'src/toy_look_scope.dart';
export 'src/toy_motion.dart';
export 'src/toy_pill.dart';
export 'src/toy_shaders.dart';
export 'src/toy_shape.dart';
export 'src/toy_sizes.dart';
export 'src/toy_sky.dart';
export 'src/toy_still_sky.dart';
export 'src/toy_theme.dart';
export 'src/toy_type.dart';
export 'src/toy_wipe_route.dart';
