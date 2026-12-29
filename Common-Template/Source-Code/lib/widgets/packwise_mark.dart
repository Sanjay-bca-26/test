import 'package:material_ui/material_ui.dart';

class PackWiseMark extends StatelessWidget {
  const PackWiseMark({super.key, this.size = 88});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Icon(
          Icons.luggage_outlined,
          color: colors.onPrimaryContainer,
          size: size * 0.5,
        ),
      ),
    );
  }
}
