import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nfc_card/models/card_info.dart';

class CardService {
  static const String _storageKey = 'scanned_cards';

  Future<List<CardInfo>> getScannedCards() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cardsJson = prefs.getString(_storageKey);

      if (cardsJson == null || cardsJson.isEmpty) {
        return [];
      }

      final List<dynamic> decoded = jsonDecode(cardsJson);
      return decoded
          .map((json) {
        try {
          return CardInfo.fromJson(json as Map<String, dynamic>);
        } catch (e) {
          debugPrint('Failed to decode card: $e');
          return null;
        }
      })
          .whereType<CardInfo>()
          .toList();
    } catch (e) {
      debugPrint('Failed to load cards: $e');
      return [];
    }
  }

  Future<void> saveCard(CardInfo card) async {
    try {
      final cards = await getScannedCards();
      cards.insert(0, card);

      final prefs = await SharedPreferences.getInstance();
      final String cardsJson = jsonEncode(cards.map((c) => c.toJson()).toList());
      await prefs.setString(_storageKey, cardsJson);
    } catch (e) {
      debugPrint('Failed to save card: $e');
      rethrow;
    }
  }

  Future<void> deleteCard(String cardId) async {
    try {
      final cards = await getScannedCards();
      cards.removeWhere((c) => c.id == cardId);

      final prefs = await SharedPreferences.getInstance();
      final String cardsJson = jsonEncode(cards.map((c) => c.toJson()).toList());
      await prefs.setString(_storageKey, cardsJson);
    } catch (e) {
      debugPrint('Failed to delete card: $e');
      rethrow;
    }
  }

  Future<void> clearAllCards() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey);
    } catch (e) {
      debugPrint('Failed to clear cards: $e');
      rethrow;
    }
  }
}
