import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:nfc_manager/nfc_manager.dart';
import 'package:nfc_manager/nfc_manager_android.dart';
import 'package:nfc_card/models/card_info.dart';

class NFCService {
  Future<bool> isNFCAvailable() async {
    try {
      return await NfcManager.instance.checkAvailability() == NfcAvailability.enabled;
    } catch (e) {
      debugPrint('Error checking NFC availability: $e');
      return false;
    }
  }

  Future<CardInfo?> startNFCReading() async {
    final completer = Completer<CardInfo?>();

    try {
      await NfcManager.instance.startSession(
        pollingOptions: {
          NfcPollingOption.iso14443,
          NfcPollingOption.iso15693,
        },
        onDiscovered: (NfcTag tag) async {
          try {
            final cardData = await _parseNFCTag(tag);
            if (cardData != null) {
              if (!completer.isCompleted) {
                completer.complete(cardData);
              }
              await NfcManager.instance.stopSession();
            } else {
              await NfcManager.instance.stopSession();
              if (!completer.isCompleted) {
                 completer.complete(null);
              }
            }
          } catch (e) {
            debugPrint('Error parsing NFC tag: $e');
            await NfcManager.instance.stopSession();
            if (!completer.isCompleted) {
              completer.complete(null);
            }
          }
        },
      );

      return completer.future;
    } catch (e) {
      debugPrint('NFC reading error: $e');
      if (!completer.isCompleted) {
         completer.completeError(e);
      }
      return null;
    }
  }

  void stopNFCReading() {
    try {
      NfcManager.instance.stopSession();
    } catch (e) {
      debugPrint('Error stopping NFC session: $e');
    }
  }

  Future<CardInfo?> _parseNFCTag(NfcTag tag) async {
    try {
      var isoDep = IsoDepAndroid.from(tag);
      if (isoDep == null) {
        debugPrint("IsoDep interface not available");
        return null;
      }

      try {
        await isoDep.setTimeout(3000);
      } catch (e) {
        debugPrint("Could not set timeout: $e");
      }

      final emvData = await _readEmvCard(isoDep);
      
      if (emvData != null) {
        return CardInfo(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          cardNumber: emvData['cardNumber'] ?? '',
          cardHolder: emvData['cardHolder'] ?? 'CARD HOLDER',
          expiryDate: emvData['expiryDate'] ?? '',
          cardType: emvData['type'] ?? 'Bank Card',
          scannedAt: DateTime.now(),
        );
      }

      return null;
    } catch (e) {
      debugPrint('Error parsing NFC tag: $e');
      return null;
    }
  }

  Future<Map<String, String>?> _readEmvCard(IsoDepAndroid isoDep) async {
    final aids = [
      '325041592E5359532E4444463031',
      'A0000000031010',
      'A0000000041010',
      'A0000005241010',
      'A000000333010101',
    ];

    Set<String> candidateAids = {};
    
    try {
      final ppseResp = await _transceive(isoDep, _hexToBytes(aids[0]), isSelect: true);
      if (_isSuccess(ppseResp)) {
        final foundAids = _findAllTags(ppseResp, 0x4F);
        for (var aidBytes in foundAids) {
          candidateAids.add(_bytesToHex(aidBytes));
        }
      }
    } catch (e) {
      debugPrint("PPSE failed: $e");
      if (_isTagLost(e)) return null;
    }

    if (candidateAids.isEmpty) {
      for (var i = 1; i < aids.length; i++) {
        candidateAids.add(aids[i]);
      }
    }

    for (String aid in candidateAids) {
      try {
        final selectResp = await _transceive(isoDep, _hexToBytes(aid), isSelect: true);
        if (_isSuccess(selectResp)) {
          var result = _parseResponseData(selectResp);
          if (result != null) return result;

          for (int sfi = 1; sfi <= 2; sfi++) {
            for (int rec = 1; rec <= 10; rec++) {
              try {
                final cmd = Uint8List.fromList([0x00, 0xB2, rec, (sfi << 3) | 0x04, 0x00]);
                final recResp = await _transceive(isoDep, cmd);
                
                if (_isSuccess(recResp)) {
                  result = _parseResponseData(recResp);
                  if (result != null) return result;
                } else {
                   if (rec == 1) break;
                }
              } catch (e) {
                 if (_isTagLost(e)) return null;
              }
            }
          }
        }
      } catch (e) {
        debugPrint("Error processing AID $aid: $e");
        if (_isTagLost(e)) return null;
      }
    }

    return null;
  }
  
  bool _isTagLost(dynamic e) {
    final str = e.toString().toLowerCase();
    return str.contains('taglost') || str.contains('connection lost') || str.contains('ioexception');
  }

  Future<Uint8List> _transceive(IsoDepAndroid isoDep, Uint8List data, {bool isSelect = false}) async {
    final cmd = isSelect 
        ? Uint8List.fromList([0x00, 0xA4, 0x04, 0x00, data.length, ...data, 0x00])
        : data;
    return await isoDep.transceive(cmd);
  }

  bool _isSuccess(Uint8List response) {
    if (response.length < 2) return false;
    final sw1 = response[response.length - 2];
    final sw2 = response[response.length - 1];
    return sw1 == 0x90 && sw2 == 0x00;
  }

  Map<String, String>? _parseResponseData(Uint8List data) {
    String cardHolder = '';
    
    final nameBytes = _findTag(data, 0x5F20);
    if (nameBytes != null) {
      try {
        final rawName = String.fromCharCodes(nameBytes).trim();
        if (RegExp(r'^[a-zA-Z0-9\s\.\-/\\]+$').hasMatch(rawName)) {
            cardHolder = rawName;
        }
      } catch (e){
        debugPrint('Error parsing name: $e');
      }
    }

    final track2 = _findTag(data, 0x57);
    if (track2 != null) {
      final result = _parseTrack2(track2);
      if (result != null) {
        if (cardHolder.isNotEmpty) result['cardHolder'] = cardHolder;
        return result;
      }
    }

    final pan = _findTag(data, 0x5A);
    if (pan != null) {
      final panStr = _bytesToHex(pan).replaceAll(RegExp(r'F+$'), '');
      
      String expiry = '';
      final expiryBytes = _findTag(data, 0x5F24);
      if (expiryBytes != null) {
        final expHex = _bytesToHex(expiryBytes);
        if (expHex.length >= 4) {
          expiry = '${expHex.substring(2, 4)}/${expHex.substring(0, 2)}';
        }
      }

      if (panStr.length > 12) {
         return {
          'cardNumber': panStr,
          'expiryDate': expiry,
          'type': _detectType(panStr),
          if (cardHolder.isNotEmpty) 'cardHolder': cardHolder,
        };
      }
    }

    return null;
  }

  Map<String, String>? _parseTrack2(Uint8List track2Bytes) {
    final hex = _bytesToHex(track2Bytes);
    final separatorIdx = hex.indexOf('D');
    if (separatorIdx != -1) {
      final pan = hex.substring(0, separatorIdx).replaceAll(RegExp(r'F+$'), '');
      
      if (separatorIdx + 5 <= hex.length) {
        final expiryRaw = hex.substring(separatorIdx + 1, separatorIdx + 5);
        final expiryFormatted = '${expiryRaw.substring(2, 4)}/${expiryRaw.substring(0, 2)}';
        
        return {
          'cardNumber': pan,
          'expiryDate': expiryFormatted,
          'type': _detectType(pan),
        };
      }
      
      return {
          'cardNumber': pan,
          'expiryDate': '',
          'type': _detectType(pan),
      };
    }
    return null;
  }

  Uint8List? _findTag(Uint8List data, int targetTag) {
    int i = 0;
    while (i < data.length - 2) {
      int tag = data[i++];
      if (tag == 0x00 || tag == 0xFF) continue;

      if ((tag & 0x1F) == 0x1F) {
         while (i < data.length && (data[i] & 0x80) == 0x80) {
            tag = (tag << 8) | data[i++];
         }
         if (i < data.length) tag = (tag << 8) | data[i++];
      }

      if (i >= data.length) break;
      int len = data[i++];
      if ((len & 0x80) == 0x80) {
        int nBytes = len & 0x7F;
        len = 0;
        for (int k = 0; k < nBytes; k++) {
          if (i >= data.length) break;
          len = (len << 8) | data[i++];
        }
      }

      if (i + len > data.length) break;

      if (tag == targetTag) {
        return data.sublist(i, i + len);
      }

      if (tag == 0x6F || tag == 0x61 || tag == 0x70 || tag == 0x77 || tag == 0xA5 || tag == 0xBF0C) {
        final found = _findTag(data.sublist(i, i + len), targetTag);
        if (found != null) return found;
      }

      i += len;
    }
    return null;
  }

  List<Uint8List> _findAllTags(Uint8List data, int targetTag) {
    List<Uint8List> results = [];
    int i = 0;
    while (i < data.length - 2) {
      int tag = data[i++];
      if (tag == 0x00 || tag == 0xFF) continue;
      if ((tag & 0x1F) == 0x1F) {
         while (i < data.length && (data[i] & 0x80) == 0x80) { tag = (tag << 8) | data[i++]; }
         if (i < data.length) tag = (tag << 8) | data[i++];
      }
      if (i >= data.length) break;
      int len = data[i++];
      if ((len & 0x80) == 0x80) {
        int nBytes = len & 0x7F; len = 0;
        for (int k = 0; k < nBytes; k++) { if (i >= data.length) break; len = (len << 8) | data[i++]; }
      }
      if (i + len > data.length) break;

      if (tag == targetTag) {
        results.add(data.sublist(i, i + len));
      }
      if (tag == 0x6F || tag == 0x61 || tag == 0x70 || tag == 0x77 || tag == 0xA5 || tag == 0xBF0C) {
        results.addAll(_findAllTags(data.sublist(i, i + len), targetTag));
      }
      i += len;
    }
    return results;
  }

  String _detectType(String pan) {
    if (pan.startsWith('4')) return 'Visa';
    if (pan.startsWith('5')) return 'Mastercard';
    if (pan.startsWith('2')) return 'Mastercard';
    if (pan.startsWith('8600')) return 'UzCard';
    if (pan.startsWith('9860')) return 'Humo';
    if (pan.startsWith('62')) return 'UnionPay';
    return 'Bank Card';
  }

  Uint8List _hexToBytes(String hex) {
    final bytes = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      bytes.add(int.parse(hex.substring(i, i + 2), radix: 16));
    }
    return Uint8List.fromList(bytes);
  }

  String _bytesToHex(Uint8List bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();
  }
}
