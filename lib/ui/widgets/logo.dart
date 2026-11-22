import 'package:flutter/widgets.dart';

class Logo extends StatelessWidget {
  final double size;

  const Logo({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.asset('assets/images/logo.jpeg', width: size, height: size),
    );
  }
}
