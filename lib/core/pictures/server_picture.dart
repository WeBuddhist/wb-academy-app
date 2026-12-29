import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'picture_store.dart';

/// A picture at [address], from the phone if it is there.
@immutable
class ServerPicture extends ImageProvider<ServerPicture> {
  const ServerPicture(this.address, this._store);

  /// Staff upload pictures of any size. More than this no phone shows.
  static const _widest = 1600;

  final Uri address;
  final PictureStore _store;

  @override
  Future<ServerPicture> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    ServerPicture key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(
    codec: _load(decode),
    scale: 1,
    debugLabel: '$address',
  );

  Future<Codec> _load(ImageDecoderCallback decode) async {
    try {
      final picture = await _store.load(address);
      try {
        return await decode(
          await ImmutableBuffer.fromUint8List(picture),
          getTargetSize: (width, _) =>
              TargetImageSize(width: width > _widest ? _widest : null),
        );
      } on Exception {
        // Not a picture, such as the sign-in page of a hotel's Wi-Fi.
        await _store.delete(address);
        rethrow;
      }
    } on Exception {
      // Otherwise Flutter never tries it again.
      PaintingBinding.instance.imageCache.evict(this);
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ServerPicture && other.address == address;

  @override
  int get hashCode => address.hashCode;
}
