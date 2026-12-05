
import 'package:flutter/material.dart';
import '../theme/nalar_colors.dart';

class NalarLogo extends StatelessWidget {
  final double size;
  final bool showTagline;
  final Color? textColor;

  const NalarLogo({
    super.key,
    this.size = 22,
    this.showTagline = false,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/nalar_logo.png',
              width: size * 2,
              height: size * 2,
              fit: BoxFit.contain,
            ),
            SizedBox(width: size * 0.35),
            Text(
              'NALAR',
              style: TextStyle(
                fontSize: size,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                color: textColor ?? NalarColors.primaryCoral,
              ),
            ),
          ],
        ),
        if (showTagline) ...[
          const SizedBox(height: 2),
          Text(
            'Explore Technology. Connect Your Future.',
            style: TextStyle(
              fontSize: size * 0.45,
              fontWeight: FontWeight.w500,
              color: NalarColors.secondaryText,
            ),
          ),
        ],
      ],
    );
  }
}
