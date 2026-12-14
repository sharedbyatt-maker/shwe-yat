import 'package:material_ui/material_ui.dart';

/// Decorative mark paired with the existing localized title.
class BrandEmblem extends StatelessWidget {
  const BrandEmblem(this.size, {super.key});

  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/shwe_yat_emblem.png',
        width: size,
        height: size,
        excludeFromSemantics: true,
        filterQuality: FilterQuality.medium,
      );
}
