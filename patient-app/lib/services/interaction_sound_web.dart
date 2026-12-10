import 'dart:html' as html;
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:convert';

Future<void> playInteractionSound() async {
  try {
    const sampleRate = 22050;
    const count = 2205;
    final bytes = ByteData(44 + count * 2);
    void text(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        bytes.setUint8(offset + i, value.codeUnitAt(i));
      }
    }
    text(0, 'RIFF');
    bytes.setUint32(4, 36 + count * 2, Endian.little);
    text(8, 'WAVE'); text(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little);
    bytes.setUint16(22, 1, Endian.little);
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    text(36, 'data'); bytes.setUint32(40, count * 2, Endian.little);
    for (var i = 0; i < count; i++) {
      final fade = math.min(1.0, (count - i) / 650);
      final sample = (math.sin(2 * math.pi * 880 * i / sampleRate) * 9000 * fade).round();
      bytes.setInt16(44 + i * 2, sample, Endian.little);
    }
    final player = html.AudioElement()
      ..src = 'data:audio/wav;base64,${base64Encode(bytes.buffer.asUint8List())}'
      ..volume = 0.65;
    await player.play();
  } catch (_) {
    // The browser may mute audio until the user interacts with the page.
  }
}
