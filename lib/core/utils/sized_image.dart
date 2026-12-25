import 'package:flutter/widgets.dart';

/// [image] decoded no bigger than a box of [side] × [side] logical pixels
/// needs when it is shown with [BoxFit.cover], instead of at the full size
/// of the photo.
///
/// A cover fit needs the photo's shorter side to fill the box, and which
/// side that is depends on the photo. So the photo is decoded to fit within
/// three times the box (in device pixels): its shorter side then still
/// covers the box for any photo up to 3:1, which is every phone photo,
/// while a 1600 px picture shown in a 44 pt circle decodes at about 400 px.
/// Never upscales.
ImageProvider coverSized(
  BuildContext context,
  ImageProvider image,
  double side,
) {
  final px = (side * MediaQuery.devicePixelRatioOf(context) * 3).round();
  return ResizeImage(
    image,
    width: px,
    height: px,
    policy: ResizeImagePolicy.fit,
    allowUpscaling: false,
  );
}
