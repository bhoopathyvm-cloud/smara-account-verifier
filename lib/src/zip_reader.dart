import 'dart:io' show ZLibDecoder;
import 'dart:typed_data';

import 'ledger_export.dart';

/// Reads the members of a ZIP archive into memory. Supports the two
/// methods ZIP tools use for these exports: stored (0) and deflate (8).
/// ZIP64 and encrypted archives are refused as unreadable. Nothing is
/// written to disk.
Map<String, Uint8List> readZip(Uint8List bytes) {
  final data = ByteData.sublistView(bytes);
  final eocd = _findEndOfCentralDirectory(bytes);
  if (eocd < 0) {
    throw const UnreadableInput('The ZIP file is damaged (no directory).');
  }
  final count = data.getUint16(eocd + 10, Endian.little);
  final directorySize = data.getUint32(eocd + 12, Endian.little);
  var offset = data.getUint32(eocd + 16, Endian.little);
  if (count == 0xffff || offset == 0xffffffff || directorySize == 0xffffffff) {
    throw const UnreadableInput('ZIP64 archives are not supported.');
  }
  final members = <String, Uint8List>{};
  for (var i = 0; i < count; i++) {
    _need(bytes, offset, 46);
    if (data.getUint32(offset, Endian.little) != 0x02014b50) {
      throw const UnreadableInput('The ZIP file is damaged (directory).');
    }
    final flags = data.getUint16(offset + 8, Endian.little);
    final method = data.getUint16(offset + 10, Endian.little);
    final compressedSize = data.getUint32(offset + 20, Endian.little);
    final nameLength = data.getUint16(offset + 28, Endian.little);
    final extraLength = data.getUint16(offset + 30, Endian.little);
    final commentLength = data.getUint16(offset + 32, Endian.little);
    final localOffset = data.getUint32(offset + 42, Endian.little);
    _need(bytes, offset + 46, nameLength);
    final name = String.fromCharCodes(
      bytes.sublist(offset + 46, offset + 46 + nameLength),
    );
    offset += 46 + nameLength + extraLength + commentLength;
    if (flags & 1 != 0) {
      throw const UnreadableInput('Encrypted ZIP files are not supported.');
    }
    if (name.endsWith('/')) continue;

    _need(bytes, localOffset, 30);
    if (data.getUint32(localOffset, Endian.little) != 0x04034b50) {
      throw const UnreadableInput('The ZIP file is damaged (member header).');
    }
    final localName = data.getUint16(localOffset + 26, Endian.little);
    final localExtra = data.getUint16(localOffset + 28, Endian.little);
    final start = localOffset + 30 + localName + localExtra;
    _need(bytes, start, compressedSize);
    final raw = bytes.sublist(start, start + compressedSize);
    final Uint8List content;
    switch (method) {
      case 0:
        content = raw;
      case 8:
        try {
          content = Uint8List.fromList(ZLibDecoder(raw: true).convert(raw));
        } on Object {
          throw UnreadableInput('The ZIP member "$name" is damaged.');
        }
      default:
        throw UnreadableInput(
          'The ZIP member "$name" uses compression method $method, which '
          'this tool does not read.',
        );
    }
    if (members.containsKey(name)) {
      throw UnreadableInput('The ZIP file lists "$name" twice.');
    }
    members[name] = content;
  }
  return members;
}

/// Whether [bytes] starts like a ZIP archive.
bool looksLikeZip(Uint8List bytes) =>
    bytes.length >= 4 &&
    bytes[0] == 0x50 &&
    bytes[1] == 0x4b &&
    (bytes[2] == 3 || bytes[2] == 5) &&
    (bytes[3] == 4 || bytes[3] == 6);

int _findEndOfCentralDirectory(Uint8List bytes) {
  final earliest = bytes.length - 22 - 0xffff;
  for (var i = bytes.length - 22; i >= 0 && i >= earliest; i--) {
    if (bytes[i] == 0x50 &&
        bytes[i + 1] == 0x4b &&
        bytes[i + 2] == 0x05 &&
        bytes[i + 3] == 0x06) {
      return i;
    }
  }
  return -1;
}

void _need(Uint8List bytes, int start, int length) {
  if (start < 0 || length < 0 || start + length > bytes.length) {
    throw const UnreadableInput('The ZIP file is damaged (truncated).');
  }
}
