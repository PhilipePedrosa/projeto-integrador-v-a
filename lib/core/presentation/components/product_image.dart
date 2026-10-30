import 'package:flutter/cupertino.dart';

class ProductImage extends StatelessWidget {
  const ProductImage(this.url, {this.size = 48, super.key});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => SizedBox.square(
          dimension: size,
          child: ColoredBox(
            color: CupertinoColors.systemGrey5.resolveFrom(context),
            child: const Icon(CupertinoIcons.photo),
          ),
        ),
      ),
    );
  }
}
